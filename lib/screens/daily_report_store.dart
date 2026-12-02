import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 하루치 점수 스냅샷 (심장 건강 점수/에너지/수면).
/// 측정·조회가 끝날 때마다 해당 날짜 레코드에 병합 저장된다.
class DailyReport {
  final double? hcsA;        // HCS-A 인구집단 대비 점수 (0–100)
  final double? hcsBIndex;   // HCS-B 편차 지수 (0–100, 높을수록 평소와 비슷)
  final String? hcsBLevel;   // HCS-B 이상 수준: normal / caution / alert / insufficientData
  final double? energy;      // 삼성 에너지 점수
  final int? sleep;          // 삼성 수면 점수

  /// 데이터 수집용 세부 측정값(raw value). 예:
  /// { "spo2": {"avg":.., "min":.., "max":.., "values":[..]},
  ///   "hr": {...}, "skinTemp": {...}, "hcsConfigVersion": "..",
  ///   "totalSleepMinutes": .., "deepSleepMinutes": .., "sleepHR": .. }
  final Map<String, dynamic>? details;

  const DailyReport({
    this.hcsA,
    this.hcsBIndex,
    this.hcsBLevel,
    this.energy,
    this.sleep,
    this.details,
  });

  bool get isEmpty =>
      hcsA == null &&
      hcsBIndex == null &&
      hcsBLevel == null &&
      energy == null &&
      sleep == null &&
      (details == null || details!.isEmpty);

  /// 비어있지 않은 필드만 덮어쓰며 병합한다(증분 업데이트용).
  /// details는 key 단위로 병합(같은 key는 새 값으로 덮어씀).
  DailyReport merge(DailyReport o) {
    final Map<String, dynamic>? mergedDetails =
        (details == null && o.details == null)
            ? null
            : {...?details, ...?o.details};
    return DailyReport(
      hcsA: o.hcsA ?? hcsA,
      hcsBIndex: o.hcsBIndex ?? hcsBIndex,
      hcsBLevel: o.hcsBLevel ?? hcsBLevel,
      energy: o.energy ?? energy,
      sleep: o.sleep ?? sleep,
      details: mergedDetails,
    );
  }

  Map<String, dynamic> toJson() => {
        if (hcsA != null) 'hcsA': hcsA,
        if (hcsBIndex != null) 'hcsBIndex': hcsBIndex,
        if (hcsBLevel != null) 'hcsBLevel': hcsBLevel,
        if (energy != null) 'energy': energy,
        if (sleep != null) 'sleep': sleep,
        if (details != null && details!.isNotEmpty) 'details': details,
      };

  factory DailyReport.fromJson(Map<String, dynamic> j) => DailyReport(
        hcsA: (j['hcsA'] as num?)?.toDouble(),
        hcsBIndex: (j['hcsBIndex'] as num?)?.toDouble(),
        hcsBLevel: j['hcsBLevel'] as String?,
        energy: (j['energy'] as num?)?.toDouble(),
        sleep: (j['sleep'] as num?)?.toInt(),
        details: (j['details'] as Map?)?.cast<String, dynamic>(),
      );
}

String dailyKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

class DailyReportStore extends ChangeNotifier {
  static const _prefsKey = 'daily_reports';

  final Map<String, DailyReport> _reports = {};
  Map<String, DailyReport> get reports => _reports;

  DailyReport? forDay(DateTime day) => _reports[dailyKey(day)];

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null) return;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      _reports.clear();
      decoded.forEach((k, v) {
        _reports[k] = DailyReport.fromJson(v as Map<String, dynamic>);
      });
      notifyListeners();
    } catch (_) {
      // 손상된 데이터는 무시
    }
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    final map = _reports.map((k, v) => MapEntry(k, v.toJson()));
    await prefs.setString(_prefsKey, jsonEncode(map));
  }

  /// 오늘 날짜 레코드에 점수를 증분 병합한다.
  /// 심장 건강 점수는 HcsService, 바이탈 세부값은 VitalSignsService,
  /// 에너지/수면은 SamsungHealthService에서 호출.
  Future<void> mergeToday({
    double? hcsA,
    double? hcsBIndex,
    String? hcsBLevel,
    double? energy,
    int? sleep,
    Map<String, dynamic>? details,
  }) async {
    final incoming = DailyReport(
      hcsA: hcsA,
      hcsBIndex: hcsBIndex,
      hcsBLevel: hcsBLevel,
      energy: energy,
      sleep: sleep,
      details: details,
    );
    if (incoming.isEmpty) return;

    final key = dailyKey(DateTime.now());
    _reports[key] = (_reports[key] ?? const DailyReport()).merge(incoming);
    notifyListeners();
    await _persist();
  }
}
