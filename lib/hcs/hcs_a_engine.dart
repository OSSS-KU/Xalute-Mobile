import 'dart:math';

import 'hcs_config.dart';
import 'hcs_models.dart';

/// HCS-A: 같은 성별·나이대 대비 심장 건강 점수 (HCS 명세 4장). 순수 계산.
class HcsAEngine {
  final HcsAConfig cfg;
  final HcsBConfig bCfg; // Temperature ΔT용 개인 baseline 기간
  final String configVersion;

  const HcsAEngine(this.cfg, this.bCfg, this.configVersion);

  HcsAResult evaluate({
    required HcsInputs inputs,
    required List<NightlyRecord> nights,
    DateTime? now,
    DateTime? fallbackBirthDate,
  }) {
    final today = dateOnly(now ?? DateTime.now());
    final birth = inputs.birthDate ?? fallbackBirthDate;
    final sex = inputs.sex;

    HcsAResult unavailable(HcsAUnavailableReason reason) => HcsAResult(
          score: null,
          maxScore: cfg.maxScore,
          provisional: false,
          available: 0,
          total: hcsAItems.length,
          minItems: cfg.minItems,
          group: null,
          reason: reason,
          items: const [],
          configVersion: configVersion,
        );

    // 앱 프로필에는 성별 입력이 없으므로 HealthKit 값이 없으면 계산하지 않는다
    if (birth == null || (sex != 'male' && sex != 'female')) {
      return unavailable(HcsAUnavailableReason.noProfile);
    }
    final age = _age(birth, today);
    if (age < 18) return unavailable(HcsAUnavailableReason.underage);

    final group = '${age < 40 ? 'young' : age < 65 ? 'middle' : 'old'}_${sex == 'male' ? 'm' : 'f'}';
    final groupCfg = cfg.groups[group] ?? const {};

    final values = _inputValues(inputs, nights, today);
    final items = <HcsAItem>[];
    for (final key in hcsAItems) {
      final x = values[key];
      // HRV는 ln(SDNN)로 계산하고 화면에는 SDNN(ms)로 보여준다
      final display = key == 'hrv' && x != null ? exp(x) : x;

      if (key == 'temp') {
        if (cfg.tempThresholds.isEmpty) {
          items.add(HcsAItem(key: key, value: display, status: HcsAItemStatus.pending));
        } else if (x == null) {
          items.add(HcsAItem(key: key, status: HcsAItemStatus.noData));
        } else {
          items.add(HcsAItem(key: key, value: display, score: _tempScore(x), status: HcsAItemStatus.ok));
        }
        continue;
      }

      final itemCfg = groupCfg[key];
      if (itemCfg == null || (itemCfg.rcs == null && itemCfg.provisional == null)) {
        items.add(HcsAItem(key: key, value: display, status: HcsAItemStatus.pending));
      } else if (x == null) {
        items.add(HcsAItem(key: key, status: HcsAItemStatus.noData));
      } else if (itemCfg.rcs != null) {
        items.add(HcsAItem(key: key, value: display, score: _rcsScore(itemCfg, x), status: HcsAItemStatus.ok));
      } else {
        // 임시 규칙은 화면 표시 단위(HRV는 SDNN ms)로 평가한다
        final s = itemCfg.provisional!.score(display!, itemCfg.opt);
        items.add(s == null
            ? HcsAItem(key: key, value: display, status: HcsAItemStatus.pending)
            : HcsAItem(key: key, value: display, score: s, status: HcsAItemStatus.ok, provisional: true));
      }
    }

    // 가중 평균: HCS-A = maxScore × Σ(wᵢ·sᵢ) / (10 × Σwᵢ), 가용 항목끼리 가중치 재정규화
    double weightOf(String k) => cfg.weights[k] ?? 1.0;
    final scored = items.where((i) => i.score != null).toList();
    final n = scored.length;
    final wSum = scored.fold(0.0, (s, i) => s + weightOf(i.key));
    final weighted = scored.fold(0.0, (s, i) => s + weightOf(i.key) * i.score!);
    final withWeights = [
      for (final i in items) i.score != null && wSum > 0 ? i.withWeight(weightOf(i.key) / wSum) : i,
    ];
    return HcsAResult(
      score: n >= cfg.minItems && wSum > 0 ? cfg.maxScore * weighted / (10 * wSum) : null,
      maxScore: cfg.maxScore,
      provisional: scored.any((i) => i.provisional),
      available: n,
      total: hcsAItems.length,
      minItems: cfg.minItems,
      group: group,
      reason: null,
      items: withWeights,
      configVersion: configVersion,
    );
  }

  /// 항목별 입력값 규칙 (HCS 명세 4.5).
  /// 최근 7일 값이 없으면 가져온 기간 안의 가장 최근 하루 값으로 대신한다.
  Map<String, double?> _inputValues(HcsInputs inp, List<NightlyRecord> nights, DateTime today) {
    final weekAgo = DateTime(today.year, today.month, today.day - 6);
    final valid = nights.where((n) => n.qualityOK).toList()
      ..sort((a, b) => a.nightDate.compareTo(b.nightDate));
    double? nightlyMedian(double? Function(NightlyRecord) f) {
      final withValue = valid.where((n) => f(n) != null).toList();
      if (withValue.isEmpty) return null;
      final recent = withValue.where((n) => !n.nightDate.isBefore(weekAgo)).map(f).whereType<double>();
      return recent.isNotEmpty ? median(recent.toList()) : f(withValue.last);
    }

    final restingAll = List<HealthSample>.from(inp.restingHeartRate)..sort((a, b) => a.t.compareTo(b.t));
    final resting = restingAll.where((s) => !s.t.isBefore(weekAgo)).map((s) => s.v).toList();

    final vo2 = List<HealthSample>.from(inp.vo2max)..sort((a, b) => b.t.compareTo(a.t));

    double? bmi;
    final h = inp.heightM?.v, m = inp.bodyMassKg?.v;
    if (h != null && m != null && h > 0) {
      bmi = m / (h * h);
    } else {
      bmi = inp.bmi?.v;
    }

    return {
      'pulse': resting.isNotEmpty ? median(resting) : restingAll.lastOrNull?.v,
      'spo2': nightlyMedian((n) => n.spo2),
      'hrv': nightlyMedian((n) => n.lnHRV),
      'rr': nightlyMedian((n) => n.rr),
      'vo2max': vo2.isEmpty ? null : vo2.first.v,
      'bmi': bmi,
      'temp': _tempDelta(valid, today),
    };
  }

  /// Temperature: 개인 baseline(HCS-B와 같은 기간) 대비 |ΔT| 의 최근 7일 중앙값.
  /// 최근 7일 온도가 없으면 가장 최근 온도가 있는 밤을 기준일로 삼는다.
  double? _tempDelta(List<NightlyRecord> valid, DateTime today) {
    final withTemp = valid.where((n) => n.temp != null).toList();
    if (withTemp.isEmpty) return null;
    final weekAgo = DateTime(today.year, today.month, today.day - 6);
    var recent = withTemp.where((n) => !n.nightDate.isBefore(weekAgo)).toList();
    var anchor = today;
    if (recent.isEmpty) {
      recent = [withTemp.last];
      anchor = withTemp.last.nightDate;
    }
    final from = DateTime(anchor.year, anchor.month,
        anchor.day - bCfg.baselineGapDays - bCfg.baselineWindowDays);
    final to = DateTime(anchor.year, anchor.month, anchor.day - bCfg.baselineGapDays);
    final baseTemps = withTemp
        .where((n) => !n.nightDate.isBefore(from) && n.nightDate.isBefore(to))
        .map((n) => n.temp!)
        .toList();
    if (baseTemps.length < (cfg.tempMinBaselineNights ?? bCfg.minBaselineNights)) return null;
    final mu = median(baseTemps);
    return median(recent.map((n) => (n.temp! - mu).abs()).toList());
  }

  /// s = 10 × clamp(1 − Δ / Δcap, 0, 1),  Δ = f(x) − f(opt) ≥ 0
  double _rcsScore(HcsAItemConfig c, double x) {
    final rcs = c.rcs!;
    final range = c.clampRange ?? [rcs.knots.first, rcs.knots.last];
    final xc = x.clamp(range[0], range[1]).toDouble();
    final delta = max(0.0, rcs.f(xc) - rcs.f(c.opt ?? xc));
    final cap = c.deltaCap ?? cfg.deltaCapDefault;
    return 10 * (1 - delta / cap).clamp(0.0, 1.0);
  }

  double _tempScore(double absDelta) {
    for (var i = 0; i < cfg.tempThresholds.length; i++) {
      if (absDelta <= cfg.tempThresholds[i]) return cfg.tempScores[i];
    }
    return cfg.tempScores.last;
  }

  int _age(DateTime birth, DateTime today) {
    var age = today.year - birth.year;
    if (today.month < birth.month || (today.month == birth.month && today.day < birth.day)) age--;
    return age;
  }
}
