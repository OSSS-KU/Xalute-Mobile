import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'daily_report_store.dart';

// ─── Service ────────────────────────────────────────────────────────

class VitalSignsService extends ChangeNotifier {
  static const _baseUrl = 'http://35.216.60.242:9101';

  // Current session (per ECG measurement)
  List<int> spo2Data = [];
  List<int> heartRateData = [];
  List<double> skinTempData = [];
  DateTime? lastUpdated;

  // 수면 측정값 (워치 SleepHrvService 회복 창에서 산출)
  double? sleepHrMin;     // 수면 최저심박 (bpm)
  double? hrvRmssd;       // 회복 창 RMSSD (ms)
  List<double> sleepHrSeries = [];
  List<double> sleepRmssdSeries = [];

  // 날짜별 점수 스냅샷 저장소 (main.dart에서 주입)
  DailyReportStore? dailyStore;

  bool get hasData =>
      spo2Data.isNotEmpty || heartRateData.isNotEmpty || skinTempData.isNotEmpty;

  void updateData({
    required List<int> spo2,
    required List<int> heartRate,
    required List<double> skinTemp,
    required DateTime timestamp,
  }) {
    spo2Data = spo2;
    heartRateData = heartRate;
    skinTempData = skinTemp;
    lastUpdated = timestamp;

    _saveDailySnapshot();
    notifyListeners();

    saveToBackend(spo2: spo2, heartRate: heartRate, skinTemp: skinTemp, timestamp: timestamp)
        .catchError((e) => debugPrint('⚠️ 바이탈 서버 저장 실패: $e'));
  }

  Future<void> fetchVitalSigns() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception('로그인이 필요합니다');

    final uid = user.uid;
    final token = await user.getIdToken();

    final uri = Uri.parse('$_baseUrl/query/vitalSigns?uid=${Uri.encodeComponent(uid)}&limit=1');
    final response = await http.get(uri, headers: {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    });

    if (response.statusCode != 200) {
      throw Exception('서버 오류: ${response.statusCode}');
    }

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    final data = body['data'] as List<dynamic>;

    if (data.isEmpty) {
      throw PlatformException(code: 'NO_DATA');
    }

    final latest = data[0] as Map<String, dynamic>;
    final components = latest['component'] as List<dynamic>;
    final effectiveDateTime = DateTime.parse(latest['effectiveDateTime'] as String).toLocal();

    List<int> spo2 = [];
    List<int> heartRate = [];
    List<double> skinTemp = [];
    double? sleepHrMinVal;
    double? hrvRmssdVal;
    List<double> hrSeries = const [];
    List<double> rmssdSeries = const [];

    for (final comp in components) {
      final code = comp['code'] as String;
      final values = comp['values'] as List<dynamic>;
      switch (code) {
        case 'SpO2':
          spo2 = values.map((e) => (e as num).toInt()).toList();
          break;
        case 'HeartRate':
          heartRate = values.map((e) => (e as num).toInt()).toList();
          break;
        case 'SkinTemperature':
          skinTemp = values.map((e) => (e as num).toDouble()).toList();
          break;
        case 'SleepHeartRateMin':
          if (values.isNotEmpty) sleepHrMinVal = (values.first as num).toDouble();
          break;
        case 'SleepHRV_RMSSD':
          if (values.isNotEmpty) hrvRmssdVal = (values.first as num).toDouble();
          break;
        case 'SleepHR_Series':
          hrSeries = values.map((e) => (e as num).toDouble()).toList();
          break;
        case 'SleepHRV_RMSSD_Series':
          rmssdSeries = values.map((e) => (e as num).toDouble()).toList();
          break;
      }
    }

    if (spo2.isNotEmpty || heartRate.isNotEmpty || skinTemp.isNotEmpty) {
      updateData(spo2: spo2, heartRate: heartRate, skinTemp: skinTemp, timestamp: effectiveDateTime);
    }
    if (sleepHrMinVal != null && hrvRmssdVal != null) {
      // 서버에서 읽어온 값이므로 재저장 안 함(persist:false)
      ingestSleepHrv(
        sleepHrMin: sleepHrMinVal, hrvRmssd: hrvRmssdVal, timestamp: effectiveDateTime,
        hrSeries: hrSeries, rmssdSeries: rmssdSeries,
      );
    }
  }

  Future<void> saveToBackend({
    required List<int> spo2,
    required List<int> heartRate,
    required List<double> skinTemp,
    required DateTime timestamp,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final components = <Map<String, dynamic>>[];
    if (spo2.isNotEmpty) components.add({'code': 'SpO2', 'unit': '%', 'values': spo2});
    if (heartRate.isNotEmpty) components.add({'code': 'HeartRate', 'unit': 'bpm', 'values': heartRate});
    if (skinTemp.isNotEmpty) components.add({'code': 'SkinTemperature', 'unit': '°C', 'values': skinTemp});
    if (components.isEmpty) return;

    final token = await user.getIdToken();

    final requestBody = jsonEncode({
      'entry': [
        {
          'resource': {
            'effectiveDateTime': timestamp.toUtc().toIso8601String(),
            'component': components,
          }
        }
      ]
    });

    await http.post(
      Uri.parse('$_baseUrl/mutation/addVitalSigns'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: requestBody,
    );
  }

  // ── 수면 HR / HRV ─────────────────────────────────────────────────

  /// 워치에서 받은 수면 측정값을 반영(+ 선택적으로 서버 저장).
  /// 워치가 이미 서버로 직접 전송한 경우엔 persist:false 로 호출.
  void ingestSleepHrv({
    required double sleepHrMin,
    required double hrvRmssd,
    required DateTime timestamp,
    List<double> hrSeries = const [],
    List<double> rmssdSeries = const [],
    bool persist = false,
  }) {
    this.sleepHrMin = sleepHrMin;
    this.hrvRmssd = hrvRmssd;
    sleepHrSeries = hrSeries;
    sleepRmssdSeries = rmssdSeries;
    lastUpdated = timestamp;

    _saveDailySnapshot();
    notifyListeners();

    if (persist) {
      saveSleepHrvToBackend(
        sleepHrMin: sleepHrMin, hrvRmssd: hrvRmssd, timestamp: timestamp,
        hrSeries: hrSeries, rmssdSeries: rmssdSeries,
      ).catchError((e) => debugPrint('⚠️ 수면 HRV 서버 저장 실패: $e'));
    }
  }

  /// 워치 SleepHrvService 와 동일한 component 코드로 서버에 저장.
  Future<void> saveSleepHrvToBackend({
    required double sleepHrMin,
    required double hrvRmssd,
    required DateTime timestamp,
    List<double> hrSeries = const [],
    List<double> rmssdSeries = const [],
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final components = <Map<String, dynamic>>[
      {'code': 'SleepHeartRateMin', 'unit': 'bpm', 'values': [sleepHrMin]},
      {'code': 'SleepHRV_RMSSD', 'unit': 'ms', 'values': [hrvRmssd]},
    ];
    if (hrSeries.isNotEmpty) {
      components.add({'code': 'SleepHR_Series', 'unit': 'bpm', 'values': hrSeries});
    }
    if (rmssdSeries.isNotEmpty) {
      components.add({'code': 'SleepHRV_RMSSD_Series', 'unit': 'ms', 'values': rmssdSeries});
    }

    final token = await user.getIdToken();

    final requestBody = jsonEncode({
      'entry': [
        {
          'resource': {
            'effectiveDateTime': timestamp.toUtc().toIso8601String(),
            'component': components,
          }
        }
      ]
    });

    await http.post(
      Uri.parse('$_baseUrl/mutation/addVitalSigns'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: requestBody,
    );
  }

  // 오늘 날짜 스냅샷 저장 (달력 누적용 + 데이터 수집용 세부값)
  void _saveDailySnapshot() {
    final details = <String, dynamic>{
      if (spo2Data.isNotEmpty)
        'spo2': {'avg': spo2Avg, 'min': spo2Min, 'max': spo2Max, 'n': spo2Data.length, 'values': spo2Data},
      if (heartRateData.isNotEmpty)
        'hr': {'avg': hrAvg, 'min': hrMin, 'max': hrMax, 'n': heartRateData.length, 'values': heartRateData},
      if (skinTempData.isNotEmpty)
        'skinTemp': {'avg': tempAvg, 'min': tempMin, 'max': tempMax, 'n': skinTempData.length, 'values': skinTempData},
      if (lastUpdated != null) 'measuredAt': lastUpdated!.toIso8601String(),
    };
    if (details.isNotEmpty) dailyStore?.mergeToday(details: details);
  }

  // ── Helpers ───────────────────────────────────────────────────────

  double _avgI(List<int> list) =>
      list.fold(0, (s, v) => s + v) / list.length;
  double _avgD(List<double> list) =>
      list.fold(0.0, (s, v) => s + v) / list.length;

  // ── Public getters (used by VitalSignsPage) ───────────────────────

  int get spo2Last => spo2Data.isEmpty ? 0 : spo2Data.last;
  double get spo2Avg => spo2Data.isEmpty ? 0 : _avgI(spo2Data);
  int get spo2Min => spo2Data.isEmpty ? 0 : spo2Data.reduce((a, b) => a < b ? a : b);
  int get spo2Max => spo2Data.isEmpty ? 0 : spo2Data.reduce((a, b) => a > b ? a : b);

  int get hrLast => heartRateData.isEmpty ? 0 : heartRateData.last;
  double get hrAvg => heartRateData.isEmpty ? 0 : _avgI(heartRateData);
  int get hrMin => heartRateData.isEmpty ? 0 : heartRateData.reduce((a, b) => a < b ? a : b);
  int get hrMax => heartRateData.isEmpty ? 0 : heartRateData.reduce((a, b) => a > b ? a : b);

  double get tempLast => skinTempData.isEmpty ? 0 : skinTempData.last;
  double get tempAvg => skinTempData.isEmpty ? 0 : _avgD(skinTempData);
  double get tempMin => skinTempData.isEmpty ? 0 : skinTempData.reduce((a, b) => a < b ? a : b);
  double get tempMax => skinTempData.isEmpty ? 0 : skinTempData.reduce((a, b) => a > b ? a : b);

  bool get hasSleepData => sleepHrMin != null && hrvRmssd != null;
  double get sleepHrMinValue => sleepHrMin ?? 0;
  double get hrvRmssdValue => hrvRmssd ?? 0;
}
