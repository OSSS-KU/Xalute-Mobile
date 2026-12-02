import 'dart:math';

import 'hcs_config.dart';
import 'hcs_models.dart';

/// HCS-B: 개인 baseline 대비 이상 탐지 (HCS 명세 5장). HealthKit·Flutter 의존성 없는 순수 계산.
class HcsBEngine {
  final HcsBConfig cfg;
  final String configVersion;

  const HcsBEngine(this.cfg, this.configVersion);

  /// 야간 레코드를 시간순으로 평가해 가장 최근 밤(오늘 아침 기준)의 결과를 반환한다.
  /// 경고가 난 밤은 이후 baseline에서 제외하고, 연속 경고 판정을 위해 앞선 밤도 모두 평가한다.
  HcsBResult evaluateLatest(List<NightlyRecord> nights, {DateTime? now}) {
    final today = dateOnly(now ?? DateTime.now());
    final sorted = List<NightlyRecord>.from(nights)
      ..sort((a, b) => a.nightDate.compareTo(b.nightDate));
    for (final n in sorted) {
      n.excludedFromBaseline = false;
    }

    final exceeded = <DateTime>{};
    HcsBResult? last;
    for (var i = 0; i < sorted.length; i++) {
      final r = evaluate(sorted[i], sorted.sublist(0, i), exceeded);
      if (r.level == HcsBLevel.alert) sorted[i].excludedFromBaseline = true;
      last = r;
    }

    if (last == null || last.nightDate != today) {
      return HcsBResult(
        nightDate: today,
        level: HcsBLevel.insufficientData,
        reason: HcsBInsufficientReason.noLastNight,
        baselineNights: _baseline(today, sorted).length,
        requiredBaselineNights: cfg.minBaselineNights,
        configVersion: configVersion,
      );
    }
    return last;
  }

  /// 한 밤을 평가한다. [prior]는 이 밤보다 앞선 레코드, [exceeded]는 P99를 넘은 밤 집합(갱신됨).
  HcsBResult evaluate(NightlyRecord night, List<NightlyRecord> prior, Set<DateTime> exceeded) {
    final base = _baseline(night.nightDate, prior);
    HcsBResult insufficient(HcsBInsufficientReason reason) => HcsBResult(
          nightDate: night.nightDate,
          level: HcsBLevel.insufficientData,
          reason: reason,
          baselineNights: base.length,
          requiredBaselineNights: cfg.minBaselineNights,
          configVersion: configVersion,
        );

    if (!night.qualityOK) return insufficient(HcsBInsufficientReason.noLastNight);

    final stats = <String, _Stat>{};
    for (final v in hcsBVars) {
      final xs = base.map((n) => n[v]).whereType<double>().toList();
      if (night[v] != null && xs.length >= cfg.minBaselineNights) stats[v] = _stat(v, xs);
    }
    final avail = hcsBVars.where(stats.containsKey).toList();
    if (avail.length < cfg.minVarsB) {
      return insufficient(base.length < cfg.minBaselineNights
          ? HcsBInsufficientReason.learningBaseline
          : HcsBInsufficientReason.tooFewVariables);
    }

    final r = _correlation(avail, base, stats);
    final tonight = {for (final v in avail) v: night[v]!};
    final res = _d2(tonight, stats, avail, r);
    if (res == null) return insufficient(HcsBInsufficientReason.tooFewVariables);

    // 임계값: baseline 각 밤을 leave-one-out으로 같은 방식으로 평가한 d² 분포의 분위수.
    // (상관행렬 R은 전체 baseline에서 구한 것을 재사용한다.)
    final looD2 = <double>[];
    for (final b in base) {
      final vars = avail.where((v) => b[v] != null).toList();
      if (vars.length < cfg.minVarsB) continue;
      final rest = base.where((n) => !identical(n, b)).toList();
      final looStats = <String, _Stat>{};
      for (final v in vars) {
        final xs = rest.map((n) => n[v]).whereType<double>().toList();
        if (xs.length >= 2) looStats[v] = _stat(v, xs);
      }
      final used = vars.where(looStats.containsKey).toList();
      if (used.length < cfg.minVarsB) continue;
      final sub = _subMatrix(r, avail, used);
      final d = _d2({for (final v in used) v: b[v]!}, looStats, used, sub);
      if (d != null) looD2.add(d.d2);
    }

    final usePercentile = looD2.length >= cfg.minNightsForPercentile;
    final pNormal = usePercentile ? percentile(looD2, cfg.percentileNormal) : cfg.fallbackCaution;
    final pAlert = usePercentile ? percentile(looD2, cfg.percentileAlert) : cfg.fallbackAlert;

    final d2 = res.d2;
    final exceed = d2 > pAlert;
    if (exceed) exceeded.add(night.nightDate);

    HcsBLevel level;
    if (d2 <= pNormal) {
      level = HcsBLevel.normal;
    } else if (!exceed) {
      level = HcsBLevel.caution;
    } else {
      final d = night.nightDate;
      final consecutive = List.generate(
        cfg.consecutiveNightsForAlert - 1,
        (k) => exceeded.contains(DateTime(d.year, d.month, d.day - k - 1)),
      ).every((e) => e);
      level = consecutive ? HcsBLevel.alert : HcsBLevel.caution;
    }

    final scale = pAlert * cfg.indexScaleK;
    final index = scale > 0 ? 100 * (1 - (d2 / scale).clamp(0.0, 1.0)) : null;

    return HcsBResult(
      nightDate: night.nightDate,
      level: level,
      d2: d2,
      index: index,
      contributions: res.contributions,
      availableVars: avail,
      tonight: tonight,
      baselineMedian: {for (final v in avail) v: stats[v]!.mu},
      baselineNights: base.length,
      requiredBaselineNights: cfg.minBaselineNights,
      configVersion: configVersion,
    );
  }

  /// 평가일 T에 대해 [T - gap - window, T - gap) 안의 유효한 밤.
  List<NightlyRecord> _baseline(DateTime t, List<NightlyRecord> prior) {
    final from = DateTime(t.year, t.month, t.day - cfg.baselineGapDays - cfg.baselineWindowDays);
    final to = DateTime(t.year, t.month, t.day - cfg.baselineGapDays);
    return prior
        .where((n) => !n.nightDate.isBefore(from) && n.nightDate.isBefore(to))
        .where((n) => n.qualityOK && !n.excludedFromBaseline)
        .toList();
  }

  _Stat _stat(String v, List<double> xs) =>
      _Stat(median(xs), max(1.4826 * mad(xs), cfg.sigmaFloor[v] ?? 1e-6));

  /// R = (1-λ) R_personal + λ R0. 개인 상관은 baseline z로 계산한다.
  List<List<double>> _correlation(
      List<String> vars, List<NightlyRecord> base, Map<String, _Stat> stats) {
    final r0 = _r0(vars);
    final lambda = cfg.shrinkageLambda;
    return List.generate(vars.length, (i) {
      return List.generate(vars.length, (j) {
        if (i == j) return 1.0;
        final a = <double>[], b = <double>[];
        for (final n in base) {
          final x = n[vars[i]], y = n[vars[j]];
          if (x == null || y == null) continue;
          a.add(stats[vars[i]]!.z(x));
          b.add(stats[vars[j]]!.z(y));
        }
        final personal = pearson(a, b) ?? 0.0;
        return (1 - lambda) * personal + lambda * r0[i][j];
      });
    });
  }

  List<List<double>> _r0(List<String> vars) {
    final full = cfg.r0;
    return List.generate(vars.length, (i) => List.generate(vars.length, (j) {
          if (full == null) return i == j ? 1.0 : 0.0;
          return full[hcsBVars.indexOf(vars[i])][hcsBVars.indexOf(vars[j])];
        }));
  }

  List<List<double>> _subMatrix(List<List<double>> r, List<String> all, List<String> used) {
    final idx = used.map(all.indexOf).toList();
    return [
      for (final i in idx) [for (final j in idx) r[i][j]]
    ];
  }

  _D2? _d2(Map<String, double> x, Map<String, _Stat> stats, List<String> vars,
      List<List<double>> r) {
    final wRaw = vars.map((v) => cfg.weights[v] ?? 0.0).toList();
    final wSum = wRaw.fold(0.0, (s, w) => s + w);
    if (wSum <= 0) return null;
    final u = <double>[];
    for (var i = 0; i < vars.length; i++) {
      final z = stats[vars[i]]!.z(x[vars[i]]!);
      final zt = cfg.directional ? max(0.0, (cfg.direction[vars[i]] ?? 1) * z) : z;
      u.add(sqrt(wRaw[i] / wSum) * zt);
    }
    // Cholesky 실패(양정치 아님) 시 R = R0로 다시 계산
    final v = choleskySolve(r, u) ?? choleskySolve(_r0(vars), u);
    if (v == null) return null;
    final contrib = <String, double>{};
    var d2 = 0.0;
    for (var i = 0; i < vars.length; i++) {
      contrib[vars[i]] = u[i] * v[i];
      d2 += u[i] * v[i];
    }
    return _D2(d2, contrib);
  }
}

class _Stat {
  final double mu;
  final double sigma;
  const _Stat(this.mu, this.sigma);
  double z(double x) => (x - mu) / sigma;
}

class _D2 {
  final double d2;
  final Map<String, double> contributions;
  const _D2(this.d2, this.contributions);
}

/// 대칭 양정치 행렬 A에 대해 A x = b를 푼다. 실패 시 null.
List<double>? choleskySolve(List<List<double>> a, List<double> b) {
  final n = b.length;
  final l = List.generate(n, (_) => List.filled(n, 0.0));
  for (var i = 0; i < n; i++) {
    for (var j = 0; j <= i; j++) {
      var s = a[i][j];
      for (var k = 0; k < j; k++) {
        s -= l[i][k] * l[j][k];
      }
      if (i == j) {
        if (s <= 1e-10) return null;
        l[i][i] = sqrt(s);
      } else {
        l[i][j] = s / l[j][j];
      }
    }
  }
  final y = List<double>.from(b); // L y = b
  for (var i = 0; i < n; i++) {
    for (var k = 0; k < i; k++) {
      y[i] -= l[i][k] * y[k];
    }
    y[i] /= l[i][i];
  }
  final x = List<double>.from(y); // Lᵀ x = y
  for (var i = n - 1; i >= 0; i--) {
    for (var k = i + 1; k < n; k++) {
      x[i] -= l[k][i] * x[k];
    }
    x[i] /= l[i][i];
  }
  return x;
}
