import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import 'rcs.dart';

/// HCS-B 변수 순서. 명세상 항상 [lnHRV, pulse, rr, spo2, temp]로 고정한다.
const hcsBVars = ['lnHRV', 'pulse', 'rr', 'spo2', 'temp'];

/// HCS-A 항목.
const hcsAItems = ['pulse', 'spo2', 'hrv', 'rr', 'vo2max', 'bmi', 'temp'];

/// HCS 계산 파라미터.
/// 연구 단계에서 바뀌는 값은 코드에 두지 않고 JSON으로 주입한다(HCS 명세 6장).
/// 현재는 번들 기본값(assets/hcs/hcs_config.json)만 사용한다. Remote Config 연동은 TODO.
class HcsConfig {
  static const assetPath = 'assets/hcs/hcs_config.json';

  final String version;
  final HcsAConfig a;
  final HcsBConfig b;

  const HcsConfig({required this.version, required this.a, required this.b});

  static Future<HcsConfig> loadBundled() async =>
      HcsConfig.fromJson(jsonDecode(await rootBundle.loadString(assetPath)) as Map<String, dynamic>);

  factory HcsConfig.fromJson(Map<String, dynamic> j) => HcsConfig(
        version: j['configVersion'] as String,
        a: HcsAConfig.fromJson(j['hcsA'] as Map<String, dynamic>),
        b: HcsBConfig.fromJson(j['hcsB'] as Map<String, dynamic>),
      );
}

class HcsAItemConfig {
  final double? opt;
  final RcsModel? rcs;
  final double? deltaCap;
  final List<double>? clampRange;

  /// RCS 계수가 확정되기 전까지 쓰는 임시 선형 점수 규칙. rcs가 있으면 무시한다.
  final ProvisionalRule? provisional;

  const HcsAItemConfig({this.opt, this.rcs, this.deltaCap, this.clampRange, this.provisional});

  factory HcsAItemConfig.fromJson(Map<String, dynamic> j) => HcsAItemConfig(
        opt: (j['opt'] as num?)?.toDouble(),
        rcs: j['rcs'] == null ? null : RcsModel.fromJson(j['rcs'] as Map<String, dynamic>),
        deltaCap: (j['deltaCap'] as num?)?.toDouble(),
        clampRange: (j['clampRange'] as List?)?.map((e) => (e as num).toDouble()).toList(),
        provisional: j['provisional'] == null
            ? null
            : ProvisionalRule.fromJson(j['provisional'] as Map<String, dynamic>),
      );
}

/// 임시 선형 점수 (0–10).
/// - twoSided: center(없으면 opt)에서 tolerance만큼 벗어나면 0점
/// - oneSided: good에서 10점, bad에서 0점, 그 사이 선형 (방향은 good/bad 크기로 결정)
class ProvisionalRule {
  final bool twoSided;
  final double? center;
  final double? tolerance;
  final double? good;
  final double? bad;

  const ProvisionalRule.twoSided({this.center, required double this.tolerance})
      : twoSided = true,
        good = null,
        bad = null;

  const ProvisionalRule.oneSided({required double this.good, required double this.bad})
      : twoSided = false,
        center = null,
        tolerance = null;

  factory ProvisionalRule.fromJson(Map<String, dynamic> j) => j['type'] == 'twoSided'
      ? ProvisionalRule.twoSided(
          center: (j['center'] as num?)?.toDouble(),
          tolerance: (j['tolerance'] as num).toDouble(),
        )
      : ProvisionalRule.oneSided(
          good: (j['good'] as num).toDouble(),
          bad: (j['bad'] as num).toDouble(),
        );

  double? score(double x, double? opt) {
    if (twoSided) {
      final c = center ?? opt;
      if (c == null) return null;
      return 10 * (1 - (x - c).abs() / tolerance!).clamp(0.0, 1.0);
    }
    return 10 * ((x - bad!) / (good! - bad!)).clamp(0.0, 1.0);
  }
}

class HcsAConfig {
  final double maxScore;
  final int minItems;
  final double deltaCapDefault;

  /// 항목 가중치. 가용 항목끼리 합이 1이 되도록 재정규화해서 쓴다. 없는 항목은 1.
  final Map<String, double> weights;

  /// 그룹 키(young_m 등) → 항목 키 → 설정. null이면 "준비 중" 항목.
  final Map<String, Map<String, HcsAItemConfig?>> groups;

  /// Temperature 단순 규칙: |ΔT| 중앙값이 thresholds[i] 이하이면 scores[i],
  /// 모든 임계값을 넘으면 scores.last.
  final List<double> tempThresholds;
  final List<double> tempScores;

  /// ΔT 계산에 필요한 개인 baseline 온도 밤 수. null이면 HCS-B의 minBaselineNights.
  final int? tempMinBaselineNights;

  const HcsAConfig({
    this.maxScore = 100,
    required this.minItems,
    required this.deltaCapDefault,
    this.weights = const {},
    required this.groups,
    required this.tempThresholds,
    required this.tempScores,
    this.tempMinBaselineNights,
  });

  factory HcsAConfig.fromJson(Map<String, dynamic> j) {
    final temp = j['temperature'] as Map<String, dynamic>?;
    return HcsAConfig(
      maxScore: (j['maxScore'] as num?)?.toDouble() ?? 100,
      minItems: (j['minItems'] as num).toInt(),
      deltaCapDefault: (j['deltaCapDefault'] as num).toDouble(),
      weights: j['weights'] == null ? const {} : _doubleMap(j['weights']),
      groups: (j['groups'] as Map<String, dynamic>).map((g, items) => MapEntry(
            g,
            (items as Map<String, dynamic>).map((k, v) => MapEntry(
                k, v == null ? null : HcsAItemConfig.fromJson(v as Map<String, dynamic>))),
          )),
      tempThresholds: _doubles(temp?['thresholds']),
      tempScores: _doubles(temp?['scores']),
      tempMinBaselineNights: (temp?['minBaselineNights'] as num?)?.toInt(),
    );
  }
}

class HcsBConfig {
  final int baselineWindowDays;
  final int baselineGapDays;
  final int minBaselineNights;
  final int minVarsB;
  final double minSleepHours;
  final bool directional;
  final Map<String, int> direction;
  final Map<String, double> weights;
  final double shrinkageLambda;

  /// 집단 상관행렬(hcsBVars 순서). null이면 단위행렬.
  final List<List<double>>? r0;
  final Map<String, double> sigmaFloor;
  final double percentileNormal;
  final double percentileAlert;
  final int consecutiveNightsForAlert;

  /// baseline 기간 d² 표본이 이 수 미만이면 분위수 대신 fallbackThresholds를 쓴다.
  final int minNightsForPercentile;
  final double fallbackCaution;
  final double fallbackAlert;
  final double indexScaleK;

  const HcsBConfig({
    required this.baselineWindowDays,
    required this.baselineGapDays,
    required this.minBaselineNights,
    required this.minVarsB,
    required this.minSleepHours,
    required this.directional,
    required this.direction,
    required this.weights,
    required this.shrinkageLambda,
    required this.r0,
    required this.sigmaFloor,
    required this.percentileNormal,
    required this.percentileAlert,
    required this.consecutiveNightsForAlert,
    required this.minNightsForPercentile,
    required this.fallbackCaution,
    required this.fallbackAlert,
    required this.indexScaleK,
  });

  factory HcsBConfig.fromJson(Map<String, dynamic> j) {
    final fallback = j['fallbackThresholds'] as Map<String, dynamic>;
    return HcsBConfig(
      baselineWindowDays: (j['baselineWindowDays'] as num).toInt(),
      baselineGapDays: (j['baselineGapDays'] as num).toInt(),
      minBaselineNights: (j['minBaselineNights'] as num).toInt(),
      minVarsB: (j['minVarsB'] as num).toInt(),
      minSleepHours: (j['minSleepHours'] as num).toDouble(),
      directional: j['directional'] as bool,
      direction: (j['direction'] as Map<String, dynamic>).map((k, v) => MapEntry(k, (v as num).toInt())),
      weights: _doubleMap(j['weights']),
      shrinkageLambda: (j['shrinkageLambda'] as num).toDouble(),
      r0: (j['R0'] as List?)?.map((row) => _doubles(row)).toList(),
      sigmaFloor: _doubleMap(j['sigmaFloor']),
      percentileNormal: (j['percentileNormal'] as num).toDouble(),
      percentileAlert: (j['percentileAlert'] as num).toDouble(),
      consecutiveNightsForAlert: (j['consecutiveNightsForAlert'] as num).toInt(),
      minNightsForPercentile: (j['minNightsForPercentile'] as num?)?.toInt() ?? 20,
      fallbackCaution: (fallback['caution'] as num).toDouble(),
      fallbackAlert: (fallback['alert'] as num).toDouble(),
      indexScaleK: (j['indexScaleK'] as num).toDouble(),
    );
  }
}

List<double> _doubles(Object? v) =>
    (v as List? ?? const []).map((e) => (e as num).toDouble()).toList();

Map<String, double> _doubleMap(Object? v) =>
    (v as Map<String, dynamic>).map((k, e) => MapEntry(k, (e as num).toDouble()));
