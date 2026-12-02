import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:xalute/hcs/hcs_a_engine.dart';
import 'package:xalute/hcs/hcs_b_engine.dart';
import 'package:xalute/hcs/hcs_config.dart';
import 'package:xalute/hcs/hcs_demo_data.dart';
import 'package:xalute/hcs/hcs_models.dart';
import 'package:xalute/hcs/nightly_aggregator.dart';
import 'package:xalute/hcs/rcs.dart';

HcsConfig loadConfig() => HcsConfig.fromJson(
    jsonDecode(File('assets/hcs/hcs_config.json').readAsStringSync()) as Map<String, dynamic>);

final today = DateTime(2026, 10, 23);

/// 평상시 값 주변에서 결정적으로 흔들리는 야간 레코드 (오늘 포함 [days]일).
List<NightlyRecord> stableNights(int days, {bool withTemp = true, bool withSpo2 = true}) {
  final rnd = Random(42);
  double jitter(double s) => (rnd.nextDouble() - 0.5) * 2 * s;
  return [
    for (var i = days - 1; i >= 0; i--)
      NightlyRecord(
        nightDate: DateTime(today.year, today.month, today.day - i),
        pulse: 58 + jitter(2),
        lnHRV: log(45) + jitter(0.1),
        rr: 14 + jitter(0.5),
        spo2: withSpo2 ? 96 + jitter(1) : null,
        temp: withTemp ? 34.0 + jitter(0.15) : null,
        sleepHours: 7,
        qualityOK: true,
      ),
  ];
}

NightlyRecord shifted(NightlyRecord n, {double dPulse = 0, double dLnHrv = 0, double dRr = 0}) =>
    NightlyRecord(
      nightDate: n.nightDate,
      pulse: n.pulse! + dPulse,
      lnHRV: n.lnHRV! + dLnHrv,
      rr: n.rr! + dRr,
      spo2: n.spo2,
      temp: n.temp,
      sleepHours: n.sleepHours,
      qualityOK: n.qualityOK,
    );

void main() {
  final config = loadConfig();
  final bEngine = HcsBEngine(config.b, config.version);

  group('choleskySolve', () {
    test('solves a symmetric positive definite system', () {
      final x = choleskySolve([
        [4.0, 2.0],
        [2.0, 3.0],
      ], [2.0, 1.0])!;
      expect(4 * x[0] + 2 * x[1], closeTo(2.0, 1e-12));
      expect(2 * x[0] + 3 * x[1], closeTo(1.0, 1e-12));
    });

    test('returns null for a non positive definite matrix', () {
      expect(
          choleskySolve([
            [1.0, 2.0],
            [2.0, 1.0],
          ], [1.0, 1.0]),
          isNull);
    });
  });

  group('RcsModel', () {
    const knots = [40.0, 55.0, 65.0, 75.0, 90.0];
    test('is linear below the first knot', () {
      const m = RcsModel(knots: knots, betas: [1, 0.5, 3, -2, 1], normalize: true);
      expect(m.f(30), closeTo(1 + 0.5 * 30, 1e-12));
    });

    test('is linear beyond the last knot (restricted)', () {
      const m = RcsModel(knots: knots, betas: [0, 0.1, 0.4, -0.3, 0.2], normalize: true);
      final slope1 = m.f(101) - m.f(100);
      final slope2 = m.f(121) - m.f(120);
      expect(slope1, closeTo(slope2, 1e-9));
    });
  });

  group('HCS-B', () {
    test('stable nights are normal', () {
      final r = bEngine.evaluateLatest(stableNights(40), now: today);
      expect(r.level, HcsBLevel.normal);
      expect(r.availableVars, hcsBVars);
      expect(r.index, isNotNull);
    });

    test('one unusual night is caution, two in a row is alert', () {
      final nights = stableNights(40);
      nights[nights.length - 1] = shifted(nights.last, dPulse: 15, dLnHrv: -0.6, dRr: 3);
      expect(bEngine.evaluateLatest(nights, now: today).level, HcsBLevel.caution);

      nights[nights.length - 2] = shifted(nights[nights.length - 2], dPulse: 15, dLnHrv: -0.6, dRr: 3);
      final r = bEngine.evaluateLatest(nights, now: today);
      expect(r.level, HcsBLevel.alert);
      expect(r.mainContributors.first, anyOf('lnHRV', 'pulse', 'rr'));
      expect(r.contributions.values.reduce((a, b) => a + b), closeTo(r.d2!, 1e-9));
    });

    test('directional: higher HRV than usual is not flagged', () {
      final nights = stableNights(40);
      nights[nights.length - 1] = shifted(nights.last, dLnHrv: 1.0);
      expect(bEngine.evaluateLatest(nights, now: today).level, HcsBLevel.normal);
    });

    test('missing SpO2/temp renormalises weights over remaining variables', () {
      final r = bEngine.evaluateLatest(stableNights(40, withTemp: false, withSpo2: false), now: today);
      expect(r.availableVars, ['lnHRV', 'pulse', 'rr']);
      expect(r.level, isNot(HcsBLevel.insufficientData));
    });

    test('a single available variable is enough for HCS-B', () {
      final nights = [
        for (final n in stableNights(40))
          NightlyRecord(nightDate: n.nightDate, pulse: n.pulse, sleepHours: 7, qualityOK: true),
      ];
      final r = bEngine.evaluateLatest(nights, now: today);
      expect(r.availableVars, ['pulse']);
      expect(r.level, isNot(HcsBLevel.insufficientData));
      expect(r.index, isNotNull);
    });

    test('baseline gap excludes the 2 nights before the evaluation night', () {
      final r = bEngine.evaluateLatest(stableNights(40), now: today);
      // 창: [T-30, T-2) → 28개 밤
      expect(r.baselineNights, 28);
    });

    test('cold start: nights inside the baseline gap are not enough', () {
      final r = bEngine.evaluateLatest(stableNights(2), now: today);
      expect(r.level, HcsBLevel.insufficientData);
      expect(r.reason, HcsBInsufficientReason.learningBaseline);
      expect(r.requiredBaselineNights, 1);
    });

    test('one baseline night is enough for HCS-B', () {
      final r = bEngine.evaluateLatest(stableNights(4), now: today);
      expect(r.baselineNights, 1);
      expect(r.level, isNot(HcsBLevel.insufficientData));
      expect(r.index, isNotNull);
    });

    test('no record for last night', () {
      final nights = stableNights(40)..removeLast();
      final r = bEngine.evaluateLatest(nights, now: today);
      expect(r.reason, HcsBInsufficientReason.noLastNight);
    });

    test('alert nights are excluded from later baselines', () {
      final nights = stableNights(40);
      final a = nights.length - 5, b = nights.length - 4;
      nights[a] = shifted(nights[a], dPulse: 20, dLnHrv: -0.8, dRr: 4);
      nights[b] = shifted(nights[b], dPulse: 20, dLnHrv: -0.8, dRr: 4);
      bEngine.evaluateLatest(nights, now: today);
      expect(nights[b].excludedFromBaseline, isTrue);
    });
  });

  group('HCS-A', () {
    final aEngine = HcsAEngine(config.a, config.b, config.version);

    test('bundled config: provisional rules produce a 0–100 score', () {
      final r = aEngine.evaluate(
        inputs: HcsInputs(
          sex: 'male',
          birthDate: DateTime(1995, 5, 1),
          restingHeartRate: [HealthSample(today, 55)],
        ),
        nights: stableNights(40),
        now: today,
      );
      expect(r.group, 'young_m');
      expect(r.maxScore, 100);
      final pulse = r.items.firstWhere((i) => i.key == 'pulse');
      expect(pulse.status, HcsAItemStatus.ok);
      expect(pulse.provisional, isTrue);
      expect(pulse.value, 55);
      // twoSided: |55 − 48| / 25 → 10 × (1 − 0.28)
      expect(pulse.score, closeTo(7.2, 1e-9));
      expect(r.items.firstWhere((i) => i.key == 'vo2max').status, HcsAItemStatus.noData);
      expect(r.available, 5); // pulse, spo2, hrv, rr, temp
      expect(r.provisional, isTrue);
      expect(r.score, inInclusiveRange(0, 100));
      // 가용 항목 가중치는 합이 1이 되도록 재정규화된다
      expect(r.items.fold(0.0, (s, i) => s + i.weight), closeTo(1.0, 1e-9));
    });

    test('weighted average uses renormalised weights', () {
      final cfg = HcsAConfig(
        minItems: 2,
        deltaCapDefault: log(2),
        weights: const {'pulse': 0.75, 'bmi': 0.25},
        groups: {
          'young_m': {
            'pulse': const HcsAItemConfig(opt: 50, provisional: ProvisionalRule.twoSided(tolerance: 10)),
            'bmi': const HcsAItemConfig(opt: 20, provisional: ProvisionalRule.twoSided(tolerance: 10)),
          },
        },
        tempThresholds: const [],
        tempScores: const [],
      );
      final r = HcsAEngine(cfg, config.b, 'test').evaluate(
        inputs: HcsInputs(
          sex: 'male',
          birthDate: DateTime(1995, 5, 1),
          restingHeartRate: [HealthSample(today, 50)], // 10점
          bmi: HealthSample(today, 30), // 0점
        ),
        nights: const [],
        now: today,
      );
      expect(r.score, closeTo(75, 1e-9));
    });

    test('scores items with RCS curves on a 100-point scale', () {
      const rcs = RcsModel(knots: [40, 50, 60, 70, 80], betas: [0, 0.05, 0, 0, 0], normalize: true);
      final cfg = HcsAConfig(
        minItems: 3,
        deltaCapDefault: log(2),
        groups: {
          'young_m': {
            'pulse': const HcsAItemConfig(opt: 48, rcs: rcs),
            'spo2': const HcsAItemConfig(opt: 100, rcs: rcs, clampRange: [0, 200]),
            'bmi': const HcsAItemConfig(opt: 23.5, rcs: rcs, clampRange: [0, 100]),
          },
        },
        tempThresholds: const [],
        tempScores: const [],
      );
      final r = HcsAEngine(cfg, config.b, 'test').evaluate(
        inputs: HcsInputs(
          sex: 'male',
          birthDate: DateTime(1995, 5, 1),
          restingHeartRate: [HealthSample(today, 48)],
          bmi: HealthSample(today, 23.5),
        ),
        nights: stableNights(40),
        now: today,
      );
      // pulse·bmi는 최적값이라 10점, SpO2는 단조 증가 곡선에서 최적값(100)보다 낮으므로 10점
      expect(r.available, 3);
      expect(r.score, closeTo(100, 1e-9));
      expect(r.provisional, isFalse);
    });

    test('a single measured item is enough for HCS-A', () {
      final r = aEngine.evaluate(
        inputs: HcsInputs(
          sex: 'male',
          birthDate: DateTime(1995, 5, 1),
          restingHeartRate: [HealthSample(today, 48)],
        ),
        nights: const [],
        now: today,
      );
      expect(r.available, 1);
      expect(r.score, closeTo(100, 1e-9));
    });

    test('a single old day is used when the last 7 days are empty', () {
      final day = DateTime(today.year, today.month, today.day - 20);
      final r = aEngine.evaluate(
        inputs: HcsInputs(
          sex: 'male',
          birthDate: DateTime(1995, 5, 1),
          restingHeartRate: [HealthSample(day, 55)],
        ),
        nights: [
          NightlyRecord(nightDate: day, spo2: 97, lnHRV: log(45), rr: 14, sleepHours: 7, qualityOK: true),
        ],
        now: today,
      );
      Map<String, HcsAItem> byKey = {for (final i in r.items) i.key: i};
      expect(byKey['pulse']!.value, 55);
      expect(byKey['spo2']!.value, 97);
      expect(byKey['hrv']!.value, closeTo(45, 1e-9));
      expect(byKey['rr']!.value, 14);
      expect(r.available, 4);
      expect(r.score, isNotNull);
    });

    test('wrist temperature needs only one earlier baseline night', () {
      NightlyRecord night(int daysAgo, double temp) => NightlyRecord(
          nightDate: DateTime(today.year, today.month, today.day - daysAgo),
          temp: temp,
          sleepHours: 7,
          qualityOK: true);
      final r = aEngine.evaluate(
        inputs: HcsInputs(sex: 'male', birthDate: DateTime(1995, 5, 1)),
        nights: [night(10, 34.0), night(0, 34.5)],
        now: today,
      );
      final temp = r.items.firstWhere((i) => i.key == 'temp');
      expect(temp.value, closeTo(0.5, 1e-9));
      expect(temp.score, 6.67);

      final onlyToday = aEngine.evaluate(
        inputs: HcsInputs(sex: 'male', birthDate: DateTime(1995, 5, 1)),
        nights: [night(0, 34.5)],
        now: today,
      );
      expect(onlyToday.items.firstWhere((i) => i.key == 'temp').status, HcsAItemStatus.noData);
    });

    test('requires sex and date of birth', () {
      final r = aEngine.evaluate(inputs: const HcsInputs(), nights: const [], now: today);
      expect(r.reason, HcsAUnavailableReason.noProfile);
    });

    test('under 18 is not scored', () {
      final r = aEngine.evaluate(
        inputs: HcsInputs(sex: 'female', birthDate: DateTime(2010, 1, 1)),
        nights: const [],
        now: today,
      );
      expect(r.reason, HcsAUnavailableReason.underage);
    });
  });

  group('aggregateNights', () {
    test('groups an overnight session by its end date and takes sleep-time medians', () {
      final start = DateTime(2026, 10, 22, 23);
      final end = DateTime(2026, 10, 23, 6, 30);
      final hr = [
        for (var i = 0; i < 12; i++) HealthSample(start.add(Duration(minutes: 30 * i)), 50.0 + i, watch: true),
        HealthSample(DateTime(2026, 10, 22, 20), 120, watch: true), // 수면 밖 → 제외
      ];
      final nights = aggregateNights(
        HcsInputs(
          sleep: [SleepInterval(start, end, watch: true)],
          heartRate: hr,
          sdnn: [HealthSample(start.add(const Duration(hours: 2)), 40, watch: true)],
          spo2: [HealthSample(start.add(const Duration(hours: 3)), 97)],
        ),
        config.b,
      );
      expect(nights, hasLength(1));
      final n = nights.single;
      expect(n.nightDate, DateTime(2026, 10, 23));
      expect(n.sleepHours, closeTo(7.5, 1e-9));
      expect(n.pulse, closeTo(55.5, 1e-9));
      expect(n.lnHRV, closeTo(log(40), 1e-12));
      expect(n.spo2, 97);
      expect(n.qualityOK, isTrue);
    });

    test('short sleep is marked as low quality', () {
      final start = DateTime(2026, 10, 23, 1);
      final nights = aggregateNights(
        HcsInputs(sleep: [SleepInterval(start, start.add(const Duration(hours: 2)))]),
        config.b,
      );
      expect(nights.single.qualityOK, isFalse);
    });
  });

  group('demo scenarios', () {
    final aEngine = HcsAEngine(config.a, config.b, config.version);
    final now = DateTime(2026, 10, 23, 9);

    HcsBResult evalB(HcsDemoScenario s) =>
        bEngine.evaluateLatest(aggregateNights(demoInputs(s, now: now), config.b), now: now);

    test('produce the intended HCS-B levels', () {
      expect(evalB(HcsDemoScenario.normal).level, HcsBLevel.normal);
      expect(evalB(HcsDemoScenario.caution).level, HcsBLevel.caution);
      expect(evalB(HcsDemoScenario.alert).level, HcsBLevel.alert);
      final learning = evalB(HcsDemoScenario.learning);
      expect(learning.reason, HcsBInsufficientReason.learningBaseline);
    });

    test('HCS-A is scored for every scenario', () {
      for (final s in HcsDemoScenario.values) {
        final inputs = demoInputs(s, now: now);
        final r = aEngine.evaluate(
            inputs: inputs, nights: aggregateNights(inputs, config.b), now: now);
        expect(r.score, isNotNull, reason: s.name);
      }
    });
  });
}
