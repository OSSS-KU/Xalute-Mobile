import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../screens/daily_report_store.dart';
import 'hcs_a_engine.dart';
import 'hcs_b_engine.dart';
import 'hcs_config.dart';
import 'hcs_demo_data.dart';
import 'hcs_models.dart';
import 'nightly_aggregator.dart';

/// 심장 건강 점수(HCS-A / HCS-B) 계산 서비스.
/// 데이터 소스는 iOS HealthKit, Android Samsung Health이며 둘 다 fetchHcsInputs로 같은 형식을 넘긴다.
/// Samsung Health는 HRV·호흡수를 제공하지 않아 Android에서는 해당 지표가 결측으로 계산된다.
/// 데모 시나리오를 켜면 실제 데이터 대신 예시 데이터를 같은 계산 엔진에 넣는다.
class HcsService extends ChangeNotifier {
  static const _channel = MethodChannel('com.example.xalute/watch');
  static const _demoPrefsKey = 'hcsDemoScenario';
  static const _fetchDays = 60;
  static const _timeout = Duration(seconds: 60);

  HcsConfig? _config;
  HcsAResult? hcsA;
  HcsBResult? hcsB;
  bool isLoading = false;

  /// 마지막 계산 실패 사유 (화면에 표시하고 다시 시도할 수 있게 한다)
  String? error;

  /// 날짜별 점수 스냅샷 저장소 (main.dart에서 주입)
  DailyReportStore? dailyStore;

  /// 성별·생년월일을 HealthKit에서 못 받았을 때 쓰는 앱 프로필 생년월일 (yyyy-MM-dd)
  String? Function()? profileBirthDate;

  /// null이면 실제 HealthKit 데이터
  HcsDemoScenario? demoScenario;

  bool get isDemo => demoScenario != null;
  bool get isSupported => Platform.isIOS || Platform.isAndroid || isDemo;
  bool get hasResult => hcsA != null || hcsB != null;

  Future<void> loadDemoSetting() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString(_demoPrefsKey);
    demoScenario = HcsDemoScenario.values.where((s) => s.name == name).firstOrNull;
  }

  Future<void> setDemoScenario(HcsDemoScenario? scenario) async {
    demoScenario = scenario;
    hcsA = null;
    hcsB = null;
    error = null;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    if (scenario == null) {
      await prefs.remove(_demoPrefsKey);
    } else {
      await prefs.setString(_demoPrefsKey, scenario.name);
    }
    await refresh();
  }

  Future<void> refresh() async {
    if (!isSupported || isLoading) return;
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      final config = _config ??= await HcsConfig.loadBundled();
      final demo = demoScenario;
      final HcsInputs inputs;
      if (demo != null) {
        inputs = demoInputs(demo);
      } else {
        final raw = await _channel
            .invokeMethod('fetchHcsInputs', {'days': _fetchDays})
            .timeout(_timeout);
        inputs = HcsInputs.fromPlatform(Map<String, dynamic>.from(raw as Map));
      }
      final nights = aggregateNights(inputs, config.b);

      hcsB = HcsBEngine(config.b, config.version).evaluateLatest(nights);
      final birth = profileBirthDate?.call();
      hcsA = HcsAEngine(config.a, config.b, config.version).evaluate(
        inputs: inputs,
        nights: nights,
        fallbackBirthDate: birth == null ? null : DateTime.tryParse(birth),
      );

      // 데모 결과는 일별 기록에 남기지 않는다
      if (demo != null) return;
      dailyStore?.mergeToday(
        hcsA: hcsA?.score,
        hcsBIndex: hcsB?.index,
        hcsBLevel: hcsB?.level.name,
        details: {'hcsConfigVersion': config.version},
      );
    } on PlatformException catch (e) {
      error = e.message ?? e.code;
      debugPrint('⚠️ HCS 계산 실패: $e');
    } catch (e) {
      error = '$e';
      debugPrint('⚠️ HCS 계산 실패: $e');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
