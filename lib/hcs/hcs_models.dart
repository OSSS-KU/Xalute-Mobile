import 'dart:math';

/// HealthKit 정량 샘플 하나 (네이티브 fetchHcsInputs 결과).
class HealthSample {
  final DateTime t;
  final double v;
  final bool watch; // Apple Watch 소스 여부

  const HealthSample(this.t, this.v, {this.watch = false});

  static List<HealthSample> listFrom(Object? raw) => (raw as List? ?? const [])
      .map((e) => Map<String, dynamic>.from(e as Map))
      .map((m) => HealthSample(
            DateTime.fromMillisecondsSinceEpoch((m['t'] as num).toInt()),
            (m['v'] as num).toDouble(),
            watch: m['watch'] as bool? ?? false,
          ))
      .toList();

  static HealthSample? singleFrom(Object? raw) {
    if (raw == null) return null;
    final m = Map<String, dynamic>.from(raw as Map);
    return HealthSample(
      DateTime.fromMillisecondsSinceEpoch((m['t'] as num).toInt()),
      (m['v'] as num).toDouble(),
    );
  }
}

class SleepInterval {
  final DateTime start;
  final DateTime end;
  final bool watch;

  const SleepInterval(this.start, this.end, {this.watch = false});

  Duration get duration => end.difference(start);
}

/// 네이티브에서 받은 HCS 원본 입력.
class HcsInputs {
  final List<SleepInterval> sleep;
  final List<HealthSample> heartRate;
  final List<HealthSample> sdnn;
  final List<HealthSample> respiratoryRate;
  final List<HealthSample> spo2; // %
  final List<HealthSample> wristTemp;
  final List<HealthSample> restingHeartRate;
  final List<HealthSample> vo2max;
  final HealthSample? bmi;
  final HealthSample? heightM;
  final HealthSample? bodyMassKg;
  final String? sex; // male / female / other / notSet
  final DateTime? birthDate;

  const HcsInputs({
    this.sleep = const [],
    this.heartRate = const [],
    this.sdnn = const [],
    this.respiratoryRate = const [],
    this.spo2 = const [],
    this.wristTemp = const [],
    this.restingHeartRate = const [],
    this.vo2max = const [],
    this.bmi,
    this.heightM,
    this.bodyMassKg,
    this.sex,
    this.birthDate,
  });

  factory HcsInputs.fromPlatform(Map<String, dynamic> m) => HcsInputs(
        sleep: (m['sleep'] as List? ?? const [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .map((s) => SleepInterval(
                  DateTime.fromMillisecondsSinceEpoch((s['start'] as num).toInt()),
                  DateTime.fromMillisecondsSinceEpoch((s['end'] as num).toInt()),
                  watch: s['watch'] as bool? ?? false,
                ))
            .toList(),
        heartRate: HealthSample.listFrom(m['heartRate']),
        sdnn: HealthSample.listFrom(m['sdnn']),
        respiratoryRate: HealthSample.listFrom(m['respiratoryRate']),
        spo2: HealthSample.listFrom(m['spo2']),
        wristTemp: HealthSample.listFrom(m['wristTemp']),
        restingHeartRate: HealthSample.listFrom(m['restingHeartRate']),
        vo2max: HealthSample.listFrom(m['vo2max']),
        bmi: HealthSample.singleFrom(m['bmi']),
        heightM: HealthSample.singleFrom(m['heightM']),
        bodyMassKg: HealthSample.singleFrom(m['bodyMassKg']),
        sex: m['sex'] as String?,
        birthDate: m['birthDate'] == null ? null : DateTime.tryParse(m['birthDate'] as String),
      );
}

/// 하루 한 개의 야간 레코드 (HCS 명세 3.4).
class NightlyRecord {
  final DateTime nightDate; // 수면 세션 종료일 (local, 자정)
  final double? pulse; // bpm
  final double? lnHRV; // ln(SDNN ms)
  final double? rr; // breaths/min
  final double? spo2; // %
  final double? temp; // °C 원값
  final double sleepHours;
  final bool qualityOK;
  bool excludedFromBaseline;

  NightlyRecord({
    required this.nightDate,
    this.pulse,
    this.lnHRV,
    this.rr,
    this.spo2,
    this.temp,
    required this.sleepHours,
    required this.qualityOK,
    this.excludedFromBaseline = false,
  });

  double? operator [](String key) {
    switch (key) {
      case 'lnHRV':
        return lnHRV;
      case 'pulse':
        return pulse;
      case 'rr':
        return rr;
      case 'spo2':
        return spo2;
      case 'temp':
        return temp;
    }
    return null;
  }
}

// ─── 결과 ────────────────────────────────────────────────────────────

enum HcsAItemStatus { ok, pending, noData }

class HcsAItem {
  final String key;
  final double? value; // 입력값 (원 단위, HRV는 SDNN ms로 표시)
  final double? score; // 0–10
  final HcsAItemStatus status;
  final bool provisional; // 임시 선형 규칙으로 계산됨
  final double weight; // 가용 항목 기준으로 재정규화한 가중치 (점수 없는 항목은 0)

  const HcsAItem({
    required this.key,
    this.value,
    this.score,
    required this.status,
    this.provisional = false,
    this.weight = 0,
  });

  HcsAItem withWeight(double w) => HcsAItem(
      key: key, value: value, score: score, status: status, provisional: provisional, weight: w);
}

enum HcsAUnavailableReason { underage, noProfile }

class HcsAResult {
  final double? score; // 0–maxScore (가용 항목 가중 평균 환산). 항목 부족이면 null
  final double maxScore;
  final bool provisional; // 임시 규칙으로 계산된 항목 포함
  final int available;
  final int total;
  final int minItems;
  final String? group;
  final HcsAUnavailableReason? reason;
  final List<HcsAItem> items;
  final String configVersion;

  const HcsAResult({
    required this.score,
    required this.maxScore,
    required this.provisional,
    required this.available,
    required this.total,
    required this.minItems,
    required this.group,
    required this.reason,
    required this.items,
    required this.configVersion,
  });
}

enum HcsBLevel { normal, caution, alert, insufficientData }

enum HcsBInsufficientReason { noLastNight, learningBaseline, tooFewVariables }

class HcsBResult {
  final DateTime nightDate;
  final HcsBLevel level;
  final HcsBInsufficientReason? reason;
  final double? d2;
  final double? index; // 0–100, 높을수록 평소와 비슷
  final Map<String, double> contributions; // c_i (합 = d²)
  final List<String> availableVars;
  final Map<String, double> tonight; // 원값 (lnHRV는 ln 값)
  final Map<String, double> baselineMedian;
  final int baselineNights; // baseline 기간의 유효한 밤 수
  final int requiredBaselineNights;
  final String configVersion;

  const HcsBResult({
    required this.nightDate,
    required this.level,
    this.reason,
    this.d2,
    this.index,
    this.contributions = const {},
    this.availableVars = const [],
    this.tonight = const {},
    this.baselineMedian = const {},
    required this.baselineNights,
    required this.requiredBaselineNights,
    required this.configVersion,
  });

  /// 양의 기여도를 큰 순서로 정렬한 주요 원인 변수.
  List<String> get mainContributors {
    final positive = contributions.entries.where((e) => e.value > 1e-9).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return positive.map((e) => e.key).toList();
  }
}

// ─── 통계 유틸 ───────────────────────────────────────────────────────

double median(List<double> xs) {
  final s = List<double>.from(xs)..sort();
  final n = s.length;
  return n.isOdd ? s[n ~/ 2] : (s[n ~/ 2 - 1] + s[n ~/ 2]) / 2;
}

/// 선형 보간 분위수 (p: 0–100).
double percentile(List<double> xs, double p) {
  final s = List<double>.from(xs)..sort();
  if (s.length == 1) return s.first;
  final idx = p / 100 * (s.length - 1);
  final lo = idx.floor(), hi = idx.ceil();
  return s[lo] + (s[hi] - s[lo]) * (idx - lo);
}

double mad(List<double> xs) {
  final m = median(xs);
  return median(xs.map((x) => (x - m).abs()).toList());
}

double? pearson(List<double> a, List<double> b) {
  final n = a.length;
  if (n < 3) return null;
  final ma = a.reduce((x, y) => x + y) / n;
  final mb = b.reduce((x, y) => x + y) / n;
  var sab = 0.0, saa = 0.0, sbb = 0.0;
  for (var i = 0; i < n; i++) {
    sab += (a[i] - ma) * (b[i] - mb);
    saa += (a[i] - ma) * (a[i] - ma);
    sbb += (b[i] - mb) * (b[i] - mb);
  }
  if (saa <= 0 || sbb <= 0) return null;
  return sab / sqrt(saa * sbb);
}

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
