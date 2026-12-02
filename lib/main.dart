import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'l10n/app_localizations.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'screens/ecg_data_service.dart';
import 'screens/ecg_page.dart';
import 'screens/api_client.dart';
import 'screens/login_page.dart';
import 'screens/setting_page.dart';
import 'screens/ecg_detail_page.dart';
import 'screens/vital_signs_service.dart';
import 'screens/samsung_health_service.dart';
import 'screens/daily_report_store.dart';
import 'hcs/hcs_service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'screens/main_tab_page.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();


  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  ApiClient().setupTokenListener();



  final ecgService = EcgDataService();
  await ecgService.loadInitialData();

  final vitalSignsService = VitalSignsService();
  final samsungHealthService = SamsungHealthService();

  final dailyReportStore = DailyReportStore();
  await dailyReportStore.load();
  vitalSignsService.dailyStore = dailyReportStore;
  samsungHealthService.dailyStore = dailyReportStore;

  final hcsService = HcsService()
    ..dailyStore = dailyReportStore
    ..profileBirthDate = () => ecgService.birthDate;
  await hcsService.loadDemoSetting();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: ecgService),
        ChangeNotifierProvider.value(value: vitalSignsService),
        ChangeNotifierProvider.value(value: samsungHealthService),
        ChangeNotifierProvider.value(value: dailyReportStore),
        ChangeNotifierProvider.value(value: hcsService),
      ],
      child: const HealthApp(),
    ),
  );

  WidgetsBinding.instance.addPostFrameCallback((_) async {
    if (Platform.isAndroid) {
      debugPrint("🟢 Android 환경 - setupWatchListener 실행");
      setupWatchListener();
      hcsService.refresh();

      final context = navigatorKey.currentContext!;
      final ecgService = Provider.of<EcgDataService>(context, listen: false);
      await preloadSavedEcgFiles(ecgService);
      ecgService.fetchFromServer()
          .catchError((e) => debugPrint('⚠️ ECG 서버 조회 실패: $e'));
    } else {
      debugPrint("🍎 iOS 환경 - HealthKit 바이탈 사인 초기화");
      setupIosVitalSigns();
      hcsService.refresh();

      final context = navigatorKey.currentContext!;
      final ecgService = Provider.of<EcgDataService>(context, listen: false);
      ecgService.fetchFromServer()
          .catchError((e) => debugPrint('⚠️ ECG 서버 조회 실패: $e'));
    }
  });
}

void setupWatchListener() {
  const MethodChannel platform = MethodChannel('com.example.xalute/watch');

  platform.setMethodCallHandler((call) async {
    debugPrint("👂 MethodChannel received call: ${call.method}");

    if (call.method == 'getFirebaseToken') {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        debugPrint("❌ Firebase 토큰 요청 실패: 로그인되지 않음");
        return null;
      }
      final token = await user.getIdToken(true); // true = 강제 갱신
      debugPrint("✅ Firebase 토큰 반환 완료");
      return token;
    }

    if (call.method == 'onEcgFileReceived') {
      final Map<String, dynamic> data = jsonDecode(call.arguments);

      final String fileContent = data['fileContent'];
      final String result = data['result'];
      final int timestamp = data['timestamp'];
      final Map<String, dynamic> resultJson = jsonDecode(data['result_json']);

      await saveReceivedEcg(fileContent, result, timestamp, resultJson);

      // 서버 저장 (fire-and-forget)
      try {
        final ctx = navigatorKey.currentContext!;
        final ecgSvc = Provider.of<EcgDataService>(ctx, listen: false);
        final resultKey = result.toLowerCase() == 'normal' ? 'normal'
            : result.toLowerCase() == 'abnormal' ? 'abnormal'
            : 'unknown';
        ecgSvc.saveToServer(fileContent, resultKey, timestamp)
            .catchError((e) => debugPrint('⚠️ ECG 서버 저장 실패: $e'));
      } catch (e) {
        debugPrint('⚠️ ECG 서버 저장 초기화 실패: $e');
      }

      debugPrint("📈 R-peaks: ${resultJson['result']['r_peaks']}");
      debugPrint("📉 distance_from_median: ${resultJson['result']['distance_from_median']}");

      // 바이탈 사인 데이터 파싱 및 저장
      try {
        final List<dynamic> spo2Raw = jsonDecode(data['spo2_data'] ?? '[]');
        final List<dynamic> hrRaw = jsonDecode(data['heart_rate_data'] ?? '[]');
        final List<dynamic> tempRaw = jsonDecode(data['skin_temp_data'] ?? '[]');

        final context = navigatorKey.currentContext!;
        final vitalService = Provider.of<VitalSignsService>(context, listen: false);
        vitalService.updateData(
          spo2: spo2Raw.map((e) => (e as num).toInt()).toList(),
          heartRate: hrRaw.map((e) => (e as num).toInt()).toList(),
          skinTemp: tempRaw.map((e) => (e as num).toDouble()).toList(),
          timestamp: DateTime.fromMillisecondsSinceEpoch(timestamp).toLocal(),
        );
        debugPrint("✅ 바이탈 데이터 업데이트 완료 - SpO2: ${spo2Raw.length}개, HR: ${hrRaw.length}개, Temp: ${tempRaw.length}개");
      } catch (e) {
        debugPrint("⚠️ 바이탈 데이터 파싱 실패: $e");
      }
    }
  });
}

// ── iOS HealthKit vital signs ──────────────────────────────────────────

void setupIosVitalSigns() {
  const MethodChannel platform = MethodChannel('com.example.xalute/watch');

  // Receive observer-pushed updates from native
  platform.setMethodCallHandler((call) async {
    if (call.method == 'onVitalSignsReceived') {
      final data = Map<String, dynamic>.from(call.arguments as Map);
      _applyIosVitalSigns(data);
    }
  });

  // Initial fetch on app start
  platform.invokeMethod('fetchVitalSigns').then((result) {
    if (result is Map) {
      _applyIosVitalSigns(Map<String, dynamic>.from(result));
    }
  }).catchError((Object e) {
    debugPrint('⚠️ HealthKit 바이탈 사인 초기화 실패: $e');
  });
}

void _applyIosVitalSigns(Map<String, dynamic> data) {
  final context = navigatorKey.currentContext;
  if (context == null) return;

  final spo2 = (data['spo2_data'] as List? ?? [])
      .map((e) => (e as num).toInt())
      .toList();
  final hr = (data['heart_rate_data'] as List? ?? [])
      .map((e) => (e as num).toInt())
      .toList();
  final temp = (data['skin_temp_data'] as List? ?? [])
      .map((e) => (e as num).toDouble())
      .toList();
  final ts = (data['timestamp'] as num?)?.toInt() ??
      DateTime.now().millisecondsSinceEpoch;

  final vitalService = Provider.of<VitalSignsService>(context, listen: false);
  vitalService.updateData(
    spo2: spo2,
    heartRate: hr,
    skinTemp: temp,
    timestamp: DateTime.fromMillisecondsSinceEpoch(ts).toLocal(),
  );
  debugPrint(
      "✅ iOS HealthKit 바이탈 업데이트 - SpO2: ${spo2.length}개, HR: ${hr.length}개, Temp: ${temp.length}개");
}

// ─────────────────────────────────────────────────────────────────────

Future<void> saveReceivedEcg(
    String content,
    String result,
    int timestamp,
    Map<String, dynamic> resultJson,
    ) async {
  final dir = await getApplicationDocumentsDirectory();

  final timestampStr = DateFormat('yyyyMMddHHmmss').format(
    DateTime.fromMillisecondsSinceEpoch(timestamp).toLocal(),
  );

  final resultKey = result.toLowerCase() == 'normal' ? 'normal'
      : result.toLowerCase() == 'abnormal' ? 'abnormal'
      : 'unknown';

  final fileName = 'ecg_${timestampStr}_$resultKey.txt';
  final file = File('${dir.path}/$fileName');
  await file.writeAsString(content);
  debugPrint("✅ ECG 텍스트 저장 완료: ${file.path}");

  final jsonFileName = 'ecg_${timestampStr}_$resultKey.json';
  final jsonFile = File('${dir.path}/$jsonFileName');
  await jsonFile.writeAsString(jsonEncode(resultJson));
  debugPrint("✅ 분석 결과 JSON 저장 완료: ${jsonFile.path}");

  final dateTime = DateTime.fromMillisecondsSinceEpoch(timestamp).toLocal();
  final mappedResult = resultKey == 'normal' ? EcgResult.normal
      : resultKey == 'abnormal' ? EcgResult.abnormal
      : EcgResult.analyzing;

  final context = navigatorKey.currentContext!;
  final ecgService = Provider.of<EcgDataService>(context, listen: false);

  ecgService.addEntry(EcgEntry(
    dateTime: dateTime,
    result: mappedResult,
    color: mappedResult == EcgResult.normal ? Colors.green : const Color(0xFFFB755B),
    content: content,
    txtPath: file.path,
    jsonPath: jsonFile.path,
    deviceType: Platform.isIOS ? 'iOS' : 'Android',
  ));

  debugPrint("📂 저장된 파일 이름(txt): $fileName");
  debugPrint("📂 저장된 파일 이름(json): $jsonFileName");

}

Future<void> preloadSavedEcgFiles(EcgDataService service) async {
  final dir = await getApplicationDocumentsDirectory();
  final files = dir.listSync();

  int loadedCount = 0;

  for (var file in files) {
    if (file is! File) continue;

    final fileName = file.uri.pathSegments.last;

    if (!RegExp(r'^ecg_\d{14}_(normal|abnormal|unknown)\.txt$').hasMatch(fileName)) {
      debugPrint("⚠️ 무시된 파일: $fileName");
      continue;
    }

    try {
      final fileNameWithoutExt = fileName.substring(0, fileName.length - 4);
      final parts = fileNameWithoutExt.split('_');

      final timestampStr = parts[1];
      if (timestampStr.length != 14) {
        debugPrint("⚠️ 잘못된 timestamp 길이: $fileName");
        continue;
      }

      final year = int.parse(timestampStr.substring(0, 4));
      final month = int.parse(timestampStr.substring(4, 6));
      final day = int.parse(timestampStr.substring(6, 8));
      final hour = int.parse(timestampStr.substring(8, 10));
      final minute = int.parse(timestampStr.substring(10, 12));
      final second = int.parse(timestampStr.substring(12, 14));
      final dateTime = DateTime(year, month, day, hour, minute, second);

      final resultCode = parts[2];
      debugPrint("⚠️ resultCode: $resultCode");
      final result = resultCode == 'normal' ? EcgResult.normal
          : resultCode == 'abnormal' ? EcgResult.abnormal
          : EcgResult.analyzing;
      final color = resultCode == 'normal' ? Colors.green
          : resultCode == 'abnormal' ? const Color(0xFFFB755B)
          : Colors.grey;
      final content = await file.readAsString();

      final isDuplicate = service.entries.any((entry) =>
      entry.dateTime == dateTime && entry.content == content);
      if (isDuplicate) {
        debugPrint("🔁 중복 생략: $fileName");
        continue;
      }

      final jsonFilePath = '${dir.path}/ecg_${timestampStr}_$resultCode.json';

      service.addEntry(EcgEntry(
        dateTime: dateTime,
        result: result,
        color: color,
        content: content,
        txtPath: file.path,
        jsonPath: File(jsonFilePath).existsSync() ? jsonFilePath : '',
        deviceType: Platform.isIOS ? 'iOS' : 'Android',
      ));

      loadedCount++;
    } catch (e) {
      debugPrint("❌ 파일 처리 실패: $fileName / $e");
    }
  }

  debugPrint("✅ 로딩 완료: $loadedCount개 ECG 파일 불러옴");
}

class HealthApp extends StatelessWidget {
  const HealthApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'Xalute',
      theme: ThemeData(
        fontFamily: "Pretendard",
        scaffoldBackgroundColor: const Color(0xFFF8F9FA),
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: _AuthCheckScreen(),
      routes: {
        '/ecg': (context) => const EcgPage(),
        '/login': (context) => const LoginPage(),
        '/settings': (context) => const SettingPage(),
      },
      onGenerateRoute: (settings) {
        if (settings.name == '/ecgDetail') {
          final entry = settings.arguments as EcgEntry;
          return MaterialPageRoute(
            builder: (context) => EcgDetailPage(
              txtPath: entry.txtPath,
              jsonPath: entry.jsonPath,
              timestamp: entry.dateTime,
              result: entry.result,
              deviceType: entry.deviceType,
              ),
          );
        }

        return null;
      },
      debugShowCheckedModeBanner: false,
      // DateFormat 등 intl 포맷이 현재 앱 언어를 따르도록 기본 로케일을 맞춘다
      builder: (context, child) {
        Intl.defaultLocale = Localizations.localeOf(context).toLanguageTag();
        return child!;
      },
      // 앱 언어는 시스템(iOS 설정 > Xalute > 언어) 로케일을 따름
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
    );
  }
}


class _AuthCheckScreen extends StatelessWidget {
  Future<bool> _checkSession() async {
    final user = FirebaseAuth.instance.currentUser;
    return user != null;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _checkSession(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        final bool hasSession = snapshot.data ?? false;

        if (!hasSession) {
          return const LoginPage();
        }


        return const MainTabPage();
      },
    );
  }
}
