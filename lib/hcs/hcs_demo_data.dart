import 'dart:math';

import 'hcs_models.dart';

/// 설정 > 개발자 옵션에서 고르는 HCS 데모 시나리오.
enum HcsDemoScenario { normal, caution, alert, learning }

/// 실제 HealthKit 대신 계산 엔진에 넣을 예시 원본 데이터를 만든다.
/// - normal: 45일 밤 모두 평소 범위
/// - caution: 어젯밤만 크게 벗어남 (1일 → 주의)
/// - alert: 최근 2일 밤 연속으로 크게 벗어남 (2일 연속 → 경고)
/// - learning: 기록이 최근 2일 밤뿐 (둘 다 baseline 제외 기간이라 기준값 학습 중)
HcsInputs demoInputs(HcsDemoScenario scenario, {DateTime? now}) {
  final today = dateOnly(now ?? DateTime.now());
  final rnd = Random(7);
  double jitter(double s) => (rnd.nextDouble() - 0.5) * 2 * s;

  final nightsCount = scenario == HcsDemoScenario.learning ? 2 : 45;
  final unusualNights = switch (scenario) {
    HcsDemoScenario.caution => 1,
    HcsDemoScenario.alert => 2,
    _ => 0,
  };

  final sleep = <SleepInterval>[];
  final hr = <HealthSample>[];
  final sdnn = <HealthSample>[];
  final rr = <HealthSample>[];
  final spo2 = <HealthSample>[];
  final temp = <HealthSample>[];
  final resting = <HealthSample>[];

  for (var i = nightsCount - 1; i >= 0; i--) {
    final night = DateTime(today.year, today.month, today.day - i);
    final start = DateTime(night.year, night.month, night.day - 1, 23, 10);
    final end = DateTime(night.year, night.month, night.day, 6, 40);
    final unusual = i < unusualNights;

    sleep.add(SleepInterval(start, end, watch: true));
    final baseHr = (unusual ? 71.0 : 56.0) + jitter(1.5);
    for (var k = 0; k < 14; k++) {
      final t = start.add(Duration(minutes: 30 * k));
      hr.add(HealthSample(t, baseHr + jitter(2), watch: true));
    }
    final mid = start.add(const Duration(hours: 3));
    sdnn.add(HealthSample(mid, (unusual ? 24.0 : 46.0) + jitter(4), watch: true));
    rr.add(HealthSample(mid, (unusual ? 17.5 : 14.2) + jitter(0.4), watch: true));
    spo2.add(HealthSample(mid, (unusual ? 93.5 : 96.5) + jitter(0.8), watch: true));
    temp.add(HealthSample(start, (unusual ? 34.7 : 34.1) + jitter(0.1), watch: true));
    resting.add(HealthSample(DateTime(night.year, night.month, night.day, 9),
        (unusual ? 64.0 : 57.0) + jitter(1.5), watch: true));
  }

  return HcsInputs(
    sleep: sleep,
    heartRate: hr,
    sdnn: sdnn,
    respiratoryRate: rr,
    spo2: spo2,
    wristTemp: temp,
    restingHeartRate: resting,
    vo2max: [HealthSample(DateTime(today.year, today.month, today.day - 5), 42.5, watch: true)],
    heightM: HealthSample(today, 1.74),
    bodyMassKg: HealthSample(today, 69.0),
    sex: 'male',
    birthDate: DateTime(1995, 5, 1),
  );
}
