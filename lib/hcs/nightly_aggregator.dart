import 'dart:math';

import 'hcs_config.dart';
import 'hcs_models.dart';

/// 수면 구간 기준 야간 집계 (HCS 명세 3장).
/// 18:00–익일 14:00 사이에 시작한 asleep 구간을 하나의 세션으로 묶고,
/// 세션 종료일을 nightDate로 쓴다.
List<NightlyRecord> aggregateNights(HcsInputs inp, HcsBConfig cfg) {
  final byNight = <DateTime, List<SleepInterval>>{};
  for (final s in inp.sleep) {
    final key = _nightKey(s.start);
    if (key != null) (byNight[key] ??= []).add(s);
  }

  final nights = <NightlyRecord>[];
  for (final entry in byNight.entries) {
    final night = entry.key;
    // 같은 밤에 Apple Watch 기록이 있으면 Watch 소스만 사용
    final hasWatch = entry.value.any((s) => s.watch);
    final spans = _merge(entry.value.where((s) => !hasWatch || s.watch).toList());
    final sleepHours =
        spans.fold<Duration>(Duration.zero, (sum, s) => sum + s.duration).inSeconds / 3600;

    final winStart = DateTime(night.year, night.month, night.day - 1, 18); // 전날 18:00
    final winEnd = DateTime(night.year, night.month, night.day, 14); // 당일 14:00
    bool inSleep(DateTime t) => spans.any((s) => !t.isBefore(s.start) && t.isBefore(s.end));

    List<double> collect(List<HealthSample> xs, double lo, double hi, {bool sleepOnly = true}) {
      final inWin = xs
          .where((x) => !x.t.isBefore(winStart) && x.t.isBefore(winEnd))
          .where((x) => !sleepOnly || inSleep(x.t))
          .toList();
      final watchOnly = inWin.any((x) => x.watch);
      return inWin
          .where((x) => !watchOnly || x.watch)
          .map((x) => x.v)
          .where((v) => v >= lo && v <= hi)
          .toList();
    }

    final hr = collect(inp.heartRate, 30, 200);
    final sdnn = collect(inp.sdnn, 5, 300);
    final rr = collect(inp.respiratoryRate, 6, 40);
    final spo2 = collect(inp.spo2, 70, 100);
    // 손목온도 샘플은 수면 세션 전체에 걸쳐 기록되므로 윈도우 기준으로만 고른다.
    // 생리적 허용 범위는 실기기 확인 후 확정 [TBD]
    final temp = collect(inp.wristTemp, double.negativeInfinity, double.infinity, sleepOnly: false);

    nights.add(NightlyRecord(
      nightDate: night,
      pulse: hr.length >= 10 ? median(hr) : null,
      lnHRV: sdnn.isEmpty ? null : median(sdnn.map(log).toList()),
      rr: rr.isEmpty ? null : median(rr),
      spo2: spo2.isEmpty ? null : median(spo2),
      temp: temp.isEmpty ? null : median(temp),
      sleepHours: sleepHours,
      qualityOK: sleepHours >= cfg.minSleepHours,
    ));
  }

  nights.sort((a, b) => a.nightDate.compareTo(b.nightDate));
  return nights;
}

/// asleep 구간 시작 시각 → 수면 세션 날짜 키. 14:00–18:00 시작(낮잠)은 제외.
DateTime? _nightKey(DateTime start) {
  final local = start.toLocal();
  if (local.hour >= 18) return DateTime(local.year, local.month, local.day + 1);
  if (local.hour < 14) return dateOnly(local);
  return null;
}

List<SleepInterval> _merge(List<SleepInterval> xs) {
  final sorted = List<SleepInterval>.from(xs)..sort((a, b) => a.start.compareTo(b.start));
  final out = <SleepInterval>[];
  for (final s in sorted) {
    if (out.isNotEmpty && !s.start.isAfter(out.last.end)) {
      final last = out.removeLast();
      out.add(SleepInterval(last.start, s.end.isAfter(last.end) ? s.end : last.end));
    } else {
      out.add(s);
    }
  }
  return out;
}
