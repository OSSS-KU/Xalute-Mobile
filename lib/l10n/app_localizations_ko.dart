// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get settingsLanguage => '언어';

  @override
  String get settingsLanguageCurrent => '한국어';

  @override
  String get settingsLanguageHint => 'iOS 설정에서 앱 언어를 변경할 수 있습니다';

  @override
  String get commonOk => '확인';

  @override
  String get commonCancel => '취소';

  @override
  String get watchCheckConnection => '워치 연결 상태를 확인해 주세요.';

  @override
  String get watchMeasureEcgConfirm => '워치에서 심전도를 측정하시겠습니까?';

  @override
  String get watchAppLaunched => '워치 앱을 실행했습니다';

  @override
  String watchAppLaunchFailed(String error) {
    return '워치 앱 실행에 실패했습니다: $error';
  }

  @override
  String dataFetchFailed(String error) {
    return '데이터를 불러오지 못했습니다: $error';
  }

  @override
  String get dailyReportTitle => '데일리 리포트';

  @override
  String get settingsTitle => '설정';

  @override
  String get scoreHelpTitle => '점수 안내';

  @override
  String get dailyReportUpdating => '데일리 리포트를 업데이트하고 있습니다\n잠시만 기다려 주세요';

  @override
  String get vitalsEmptyTitle => '아직 측정된 바이탈 데이터가 없습니다';

  @override
  String get vitalsEmptyBody => '워치로 심전도를 측정하면\n산소포화도, 심박수, 피부 온도를 확인할 수 있습니다';

  @override
  String get ecgFetch => '심전도 불러오기';

  @override
  String get ecgMeasure => '심전도 측정';

  @override
  String get ecgHelpTitle => '심전도 측정 안내';

  @override
  String lastMeasured(String time) {
    return '마지막 측정: $time';
  }

  @override
  String get ecgAnalysisAndRecords => '심전도 분석 및 지난 기록';

  @override
  String get heartRate => '심박수';

  @override
  String get helpWhatItMeans => '의미';

  @override
  String get energyScore => '에너지 점수';

  @override
  String get energyHelpMeaning =>
      '오늘 활용할 수 있는 에너지를 Samsung Health가 추정한 0–100점의 점수입니다. 점수가 높을수록 회복이 잘 되어 활동할 준비가 된 상태입니다.';

  @override
  String get activity => '활동';

  @override
  String get energyHelpActivity => '전날의 활동량과 소모 칼로리를 바탕으로 합니다.';

  @override
  String get sleep => '수면';

  @override
  String get energyHelpSleep => '지난밤의 총 수면 시간과 수면의 질이 점수에 반영됩니다.';

  @override
  String get sleepHr => '수면 중 심박수';

  @override
  String get energyHelpSleepHr =>
      '수면 중 평균 심박수입니다. 안정 시 심박수가 낮을수록 대체로 회복이 잘 된 상태입니다.';

  @override
  String get sleepHrv => '수면 중 HRV';

  @override
  String get energyHelpSleepHrv =>
      '수면 중 심박 변이도로, 자율신경계 회복을 나타내는 지표입니다. 기기에서 제공하지 않으면 “--”로 표시됩니다.';

  @override
  String get today => '오늘';

  @override
  String get yesterday => '어제';

  @override
  String get sleepScore => '수면 점수';

  @override
  String sleepHelpMeaning(String source) {
    return '$source에서 제공하는 지난밤 수면의 질 점수(0–100점)입니다. 수면 시간과 수면의 질을 함께 반영합니다.';
  }

  @override
  String get totalSleepTime => '총 수면 시간';

  @override
  String get sleepHelpTotal =>
      '7–9시간일 때 점수가 가장 높습니다. 너무 적게 자거나 너무 많이 자면 점수가 낮아집니다.';

  @override
  String get sleepCycles => '수면 주기';

  @override
  String get sleepHelpCycles =>
      '렘수면에 들어간 횟수입니다. 완전한 주기가 많을수록(4–5회 정도) 회복에 도움이 되는 수면입니다.';

  @override
  String get awakeRestless => '깸 / 뒤척임';

  @override
  String get sleepHelpAwake => '밤사이 깨어 있거나 뒤척인 시간입니다. 적을수록 좋습니다.';

  @override
  String get physicalRecoveryDeep => '신체 회복 (깊은 수면)';

  @override
  String get sleepHelpDeep => '몸을 회복시키는 깊은 수면의 비율입니다. 총 수면의 약 20%가 이상적입니다.';

  @override
  String get mentalRecoveryRem => '정신 회복 (렘수면)';

  @override
  String get sleepHelpRem => '기억력과 기분에 도움이 되는 렘수면의 비율입니다. 총 수면의 약 25%가 이상적입니다.';

  @override
  String get lastNight => '지난밤';

  @override
  String totalSleepValue(String duration) {
    return '총 수면  $duration';
  }

  @override
  String sleepStageSummary(String deep, String rem, int cycles) {
    return '깊은 수면 $deep%  ·  렘수면 $rem%  ·  주기 $cycles회';
  }

  @override
  String minutesValue(int minutes) {
    return '$minutes분';
  }

  @override
  String hoursMinutes(int hours, int minutes) {
    return '$hours시간 $minutes분';
  }

  @override
  String get ecgHelpWhatTitle => '측정 내용';

  @override
  String get ecgHelpWhat =>
      '워치로 심전도를 측정하면 심장의 전기 신호를 기록해 심방세동 같은 불규칙한 리듬을 선별합니다.';

  @override
  String get ecgHelpVitalsTitle => '함께 측정되는 바이탈';

  @override
  String get ecgHelpVitals => '측정할 때마다 산소포화도, 심박수, 피부 온도도 함께 수집됩니다.';

  @override
  String get ecgHelpReportTitle => '데일리 리포트 반영';

  @override
  String get ecgHelpReport => '측정값은 데일리 리포트에 자동으로 반영됩니다.';

  @override
  String get ecgHelpRecordsTitle => '기록 저장';

  @override
  String get ecgHelpRecords =>
      '모든 측정 결과는 기록 달력에 저장되어 심장 건강 변화를 꾸준히 확인할 수 있습니다.';

  @override
  String get scoreHelpTipTitle => '팁';

  @override
  String get scoreHelpTip => '점수 카드를 누르면 세부 지표와 안내를 볼 수 있습니다.';

  @override
  String get scoreHelpButtonTooltip => '점수 설명';

  @override
  String get rangeOptimal => '적정';

  @override
  String get rangeCheck => '확인 필요';

  @override
  String rangeOptimalValue(String range) {
    return '적정 $range';
  }

  @override
  String get sleepStageDeep => '깊은 수면';

  @override
  String get sleepStageRem => '렘수면';

  @override
  String get sleepStageLight => '얕은 수면';

  @override
  String get sleepStageAwake => '깨어 있음';

  @override
  String get viewCalendarAndRecords => '달력 및 기록 보기';

  @override
  String get refresh => '새로고침';

  @override
  String get totalMeasurements => '총 측정 횟수';

  @override
  String get abnormalFindings => '이상 의심 횟수';

  @override
  String get ecgAbnormal => '이상 의심';

  @override
  String get ecgNormal => '정상';

  @override
  String get recordsCalendar => '기록 달력';

  @override
  String get ecgAnalysis => '심전도 분석';

  @override
  String get ecgAnalysisHelpTooltip => '심전도 분석 안내';

  @override
  String get pastRecords => '지난 기록';

  @override
  String get ecgAnalysisHelpHowTitle => '분석 방식';

  @override
  String get ecgAnalysisHelpHow =>
      '워치로 측정한 단일 유도 심전도를 AI가 분석해 심방세동 같은 불규칙한 심장 리듬을 선별합니다.';

  @override
  String get ecgAnalysisHelpAiTitle => 'AI가 확인하는 항목';

  @override
  String get ecgAnalysisHelpAi =>
      '심근경색의 유형인 AMI, IMI, LMI와 관련된 패턴의 확률이 70%를 넘으면 모델이 이를 표시합니다.';

  @override
  String get ecgAnalysisHelpViewTitle => '결과 확인';

  @override
  String get ecgAnalysisHelpView =>
      '아래 기록을 누르면 전체 파형, 유도 선택, 분석 결과 상세를 볼 수 있습니다.';

  @override
  String get ecgAnalysisHelpDisclaimerTitle => '주의 사항';

  @override
  String get ecgAnalysisHelpDisclaimer =>
      '이 기능은 선별 검사용 도구이며, 병원 심전도 검사나 의학적 진단을 대신하지 않습니다. 걱정되는 점이 있으면 의사와 상담하세요.';

  @override
  String get ecgEmptyTitle => '아직 측정된 심전도가 없습니다';

  @override
  String get ecgEmptyBody => '심전도를 측정하면 상세 분석을 볼 수 있습니다';

  @override
  String hoursMinutesShort(int hours, int minutes) {
    return '$hours시간 $minutes분';
  }

  @override
  String minutesShort(int minutes) {
    return '$minutes분';
  }

  @override
  String get monthlyReport => '월간 리포트';

  @override
  String get monthlyReportSubtitle => '월 평균 · 지난달 대비';

  @override
  String get ecgMeasurementHelpTooltip => '심전도 측정 안내';

  @override
  String get scores => '점수';

  @override
  String get energy => '에너지';

  @override
  String get totalSleep => '총 수면';

  @override
  String get deepSleep => '깊은 수면';

  @override
  String get remSleep => '렘수면';

  @override
  String get vitals => '바이탈';

  @override
  String get ecgMeasurements => '심전도 측정 횟수';

  @override
  String get thisMonthVsLastMonth => '이번 달 vs 지난달';

  @override
  String get noDataLastMonth => '지난달 데이터 없음';

  @override
  String get thisMonth => '이번 달';

  @override
  String get lastMonth => '지난달';

  @override
  String get ecgHelpSavedHereTitle => '기록 저장';

  @override
  String get ecgHelpSavedHere =>
      '모든 측정 결과가 이 달력에 저장되어 심장 건강 변화를 꾸준히 확인할 수 있습니다.';

  @override
  String get noScoreRecordForDay => '이 날짜의 점수 기록이 없습니다';

  @override
  String scoreSummaryForDay(String date) {
    return '$date · 점수 요약';
  }

  @override
  String get noWaveformData => '파형 데이터가 없습니다';

  @override
  String get abnormalFindingSuspected => '이상 소견 의심';

  @override
  String get noneDetected => '특이 소견 없음';

  @override
  String get todaysEcg => '오늘의 심전도';

  @override
  String get findings => '소견';

  @override
  String get analysing => '분석 중…';

  @override
  String get selectLead => '유도 선택';

  @override
  String get noDataForLead => '이 유도의 데이터가 없습니다.';

  @override
  String leadLabel(String lead) {
    return '$lead 유도';
  }

  @override
  String get pinchToZoom => '두 손가락으로 확대/축소';

  @override
  String get normalRhythm => '정상 리듬';

  @override
  String get aiDetectedIrregularity => 'AI가 불규칙한 리듬 가능성을 감지했습니다';

  @override
  String get aiNoIrregularity => 'AI가 불규칙한 리듬을 감지하지 않았습니다';

  @override
  String get date => '날짜';

  @override
  String get device => '기기';

  @override
  String get profileSaved => '프로필이 저장되었습니다.';

  @override
  String saveFailed(String error) {
    return '저장에 실패했습니다: $error';
  }

  @override
  String get changeProfilePhoto => '프로필 사진 변경';

  @override
  String get takePhoto => '사진 촬영';

  @override
  String get chooseFromGallery => '앨범에서 선택';

  @override
  String get useDefaultPhoto => '기본 사진 사용';

  @override
  String get changePhoto => '사진 변경';

  @override
  String get personalInfo => '개인 정보';

  @override
  String get name => '이름';

  @override
  String get enterName => '이름을 입력하세요';

  @override
  String get phone => '전화번호';

  @override
  String get enterPhone => '전화번호를 입력하세요';

  @override
  String get dateOfBirth => '생년월일';

  @override
  String get selectDate => '날짜 선택';

  @override
  String get address => '주소';

  @override
  String get streetAddress => '도로명 주소';

  @override
  String get searchAddress => '주소 검색';

  @override
  String get detailedAddress => '상세 주소';

  @override
  String get enterDetailedAddress => '상세 주소를 입력하세요';

  @override
  String get save => '저장';

  @override
  String get logout => '로그아웃';

  @override
  String get logoutConfirm => '로그아웃하시겠습니까?';

  @override
  String googleLoginFailed(String error) {
    return 'Google 로그인 중 오류가 발생했습니다: $error';
  }

  @override
  String appleLoginFailed(String error) {
    return 'Apple 로그인 중 오류가 발생했습니다: $error';
  }

  @override
  String get signInWithGoogle => 'Google로 로그인';

  @override
  String get signInWithApple => 'Apple로 로그인';

  @override
  String get heartCentricScore => 'Heart Centric Score';

  @override
  String get hcsBNormal => '정상';

  @override
  String get hcsBCaution => '주의';

  @override
  String get hcsBAlert => '경고';

  @override
  String get hcsBInsufficient => '데이터 부족';

  @override
  String get hcsRestingHeartRate => '안정시 심박수';

  @override
  String get hcsNightSpo2 => '야간 산소포화도';

  @override
  String get hcsNightHrv => '야간 HRV (SDNN)';

  @override
  String get hcsNightRespiratoryRate => '야간 호흡수';

  @override
  String get hcsWristTempChange => '손목 온도 변화';

  @override
  String get hcsNightHeartRate => '야간 심박수';

  @override
  String get hcsWristTemp => '야간 손목 온도';

  @override
  String hcsPerMinute(String value) {
    return '분당 $value회';
  }

  @override
  String get sexMale => '남성';

  @override
  String get sexFemale => '여성';

  @override
  String hcsAGroup(String sex, String age) {
    return '$sex · $age';
  }

  @override
  String get hcsASubtitle => '같은 성별·나이대와 비교';

  @override
  String get hcsAHelpMeaning =>
      '같은 성별·나이대 사람들과 비교한 심장 건강 점수(0–100점)입니다. 지표마다 0–10점을 매긴 뒤 가중 평균합니다.';

  @override
  String get hcsAHelpItemsTitle => '지표';

  @override
  String get hcsAHelpItems =>
      '안정시 심박수, 야간 산소포화도·HRV·호흡수, VO2 max, BMI, 손목 온도 변화를 사용합니다. 데이터가 없는 지표는 “데이터 없음”으로 표시하고 점수에서 제외합니다.';

  @override
  String get hcsAHelpCoverageTitle => '계산에 쓰인 지표';

  @override
  String get hcsAHelpCoverage =>
      '일부 지표만 있을 때는 남은 지표의 가중치 합이 100%가 되도록 다시 맞춥니다. 지표가 하나만 있어도 점수를 계산합니다.';

  @override
  String get hcsNotCalculated => '아직 계산되지 않았습니다.';

  @override
  String get hcsAUnderage => 'HCS-A는 만 18세 이상부터 제공됩니다.';

  @override
  String get hcsANoProfile => 'HCS-A를 계산하려면 건강 앱에서 성별과 생년월일을 설정해 주세요.';

  @override
  String get hcsANoProfileAndroid =>
      'HCS-A를 계산하려면 Samsung Health > 프로필에서 성별과 생년월일을 설정해 주세요.';

  @override
  String hcsACoverage(int available, int total) {
    return '$total개 중 $available개 지표로 계산됨';
  }

  @override
  String hcsANeedMoreItems(int count) {
    return '점수를 계산하려면 지표가 $count개 이상 필요합니다.';
  }

  @override
  String get hcsNoData => '데이터 없음';

  @override
  String get hcsAHelpConditionsTitle => '측정 가이드';

  @override
  String get hcsAHelpConditions =>
      '아래를 해 두면 각 지표가 자동으로 기록됩니다.\n• 안정시 심박수: 낮 동안 워치를 착용해 주세요.\n• 야간 산소포화도: 워치 설정 > 혈중 산소에서 백그라운드 측정을 켜고, 워치를 찬 채 주무세요.\n• 야간 HRV·호흡수: 건강 앱 > 수면에서 수면 일정과 수면 추적을 켜고, 워치를 찬 채 3시간 이상 주무세요.\n• VO2 max: 워치 운동 앱으로 실외 걷기·달리기·하이킹을 기록해 주세요.\n• BMI: 건강 앱에 키와 체중을 입력해 주세요.\n• 손목 온도 변화: 수면 추적을 켜고 워치를 찬 채 주무세요. 이틀 이상 간격을 둔 밤 기록이 2일 이상 쌓이면 계산됩니다.\n최근 7일 기록이 없으면 가장 최근 하루의 기록으로 계산합니다.';

  @override
  String get hcsAHelpConditionsAndroid =>
      '아래를 해 두면 각 지표가 자동으로 기록됩니다.\n• 심박수(안정시 대체): Samsung Health에서 심박수 측정을 \'항상 측정\'으로 두고, 워치를 찬 채 3시간 이상 주무세요. 수면 중 심박수로 계산합니다.\n• 야간 산소포화도: 워치 설정 > 혈중 산소에서 수면 중 측정을 켜고, 워치를 찬 채 주무세요.\n• VO2 max: 워치로 실외 달리기를 기록해 주세요.\n• BMI: Samsung Health에 키와 체중을 입력해 주세요.\n• 피부 온도 변화: 수면 중 피부 온도 측정을 지원하는 워치를 찬 채 주무세요. 이틀 이상 간격을 둔 밤 기록이 2일 이상 쌓이면 계산됩니다.\n• HRV·호흡수는 Samsung Health에서 제공하지 않아 계산에서 제외됩니다.\n최근 7일 기록이 없으면 가장 최근 하루의 기록으로 계산합니다.';

  @override
  String get hcsBSubtitle => '어젯밤을 평소 상태와 비교';

  @override
  String get hcsBNormalDescription => '평소와 비슷해요.';

  @override
  String get hcsBCautionDescription => '평소와 조금 달라요.';

  @override
  String get hcsBAlertDescription => '평소와 많이 달라요. 컨디션을 확인하세요.';

  @override
  String hcsBLearning(int nights, int required) {
    return '기준값 학습 중 ($nights/$required일)';
  }

  @override
  String get hcsBTooFewVariables => '어젯밤 측정된 지표가 부족합니다.';

  @override
  String get hcsBNoLastNight => '어젯밤 데이터가 없습니다.';

  @override
  String get hcsBHelpMeaning =>
      '어젯밤 수면 중 바이탈(HRV, 심박수, 호흡수, 산소포화도, 손목 온도)을 최근 본인의 기준값과 비교해 평소와 다른 변화를 찾습니다.';

  @override
  String get hcsBHelpBaselineTitle => '기준값';

  @override
  String get hcsBHelpBaseline =>
      '최근 2일을 제외한 그 전 28일 밤의 데이터로 기준값을 만듭니다. 지표마다 유효한 밤이 1일 이상 있으면 계산하며, 기록이 쌓일수록 정확해집니다.';

  @override
  String get hcsBHelpLevelsTitle => '단계';

  @override
  String get hcsBHelpLevels =>
      '어젯밤이 본인의 지난 밤들과 비교해 얼마나 달랐는지에 따라 정상, 주의, 경고로 나뉩니다. 경고는 2일 연속으로 크게 달랐을 때만 표시됩니다.';

  @override
  String get hcsBHelpIndexTitle => '편차 지수';

  @override
  String get hcsBHelpIndex =>
      '0–100점이며 높을수록 평소와 비슷합니다. 개인 기준이므로 다른 사람과 비교하는 용도가 아닙니다.';

  @override
  String get hcsBHelpGuideTitle => '측정 가이드';

  @override
  String get hcsBHelpGuide =>
      'HCS-B는 매일 밤 수면 중 기록을 평소와 비교합니다. 아래를 해 두면 자동으로 기록됩니다.\n• 건강 앱 > 수면에서 수면 일정과 수면 추적을 켜고, 워치를 찬 채 3시간 이상 주무세요. (야간 심박수·HRV·호흡수·손목 온도)\n• 워치 설정 > 혈중 산소에서 백그라운드 측정을 켜 주세요. (야간 산소포화도)\n• 어젯밤 기록과, 그보다 이틀 이상 앞선 밤의 기록이 있으면 계산됩니다. 매일 밤 착용할수록 결과가 정확해집니다.';

  @override
  String get hcsBHelpGuideAndroid =>
      'HCS-B는 매일 밤 수면 중 기록을 평소와 비교합니다. 아래를 해 두면 자동으로 기록됩니다.\n• 워치를 찬 채 3시간 이상 주무세요. (야간 심박수·피부 온도)\n• 워치 설정 > 혈중 산소에서 수면 중 측정을 켜 주세요. (야간 산소포화도)\n• HRV·호흡수는 Samsung Health에서 제공하지 않아 나머지 지표로 비교합니다.\n• 어젯밤 기록과, 그보다 이틀 이상 앞선 밤의 기록이 있으면 계산됩니다. 매일 밤 착용할수록 결과가 정확해집니다.';

  @override
  String get hcsBIndexLabel => '편차 지수';

  @override
  String hcsBMainFactors(String factors) {
    return '주요 요인: $factors';
  }

  @override
  String hcsBUsual(String value) {
    return '(평소 $value)';
  }

  @override
  String get hcsDisclaimerNotMedical => 'HCS는 의료기기가 아니며 질병을 진단하지 않습니다.';

  @override
  String get hcsDisclaimerHcsB =>
      'HCS-B 경고는 \"평소와 다르다\"는 의미이며, 원인은 수면 부족·음주·운동·스트레스 등 다양할 수 있습니다.';

  @override
  String get hcsDisclaimerSymptoms =>
      '가슴 통증, 호흡 곤란 등 증상이 있으면 점수와 관계없이 의료기관에 문의하세요.';

  @override
  String get scoreHelpHcsA => '같은 성별·나이대 사람들과 비교한 심장 건강 점수입니다 (0–100점).';

  @override
  String get scoreHelpHcsB => '본인의 28일 기준값과 비교해 어젯밤이 평소와 달랐는지 알려줍니다.';

  @override
  String get scoreHelpDisclaimerTitle => '참고';

  @override
  String get hcsBIndexMonthly => 'HCS-B 편차 지수';

  @override
  String get hcsLoadFailed => 'Heart Centric Score를 불러오지 못했습니다';

  @override
  String get hcsLoadFailedShort => '불러오기 실패';

  @override
  String get retry => '다시 시도';

  @override
  String get skinTemperature => '피부 온도';

  @override
  String ageRange(int from, int to) {
    return '$from–$to세';
  }

  @override
  String ageOrOlder(int age) {
    return '$age세 이상';
  }

  @override
  String get ecgHelpWhatIos =>
      'Apple Watch의 심전도 앱으로 측정한 뒤 “심전도 불러오기”를 누르면 건강 앱에서 기록을 가져옵니다. 심장의 전기 신호를 기록해 심방세동 같은 불규칙한 리듬을 선별합니다.';

  @override
  String get ecgHelpVitalsTitleIos => '건강 앱의 바이탈';

  @override
  String get ecgHelpVitalsIos =>
      '산소포화도, 심박수, 손목 온도는 심전도 기록과 별개로 건강 앱(Apple Watch)에서 가져옵니다.';

  @override
  String get ecgEmptyBodyIos => 'Apple Watch로 심전도를 측정하고 불러오면 상세 분석을 볼 수 있습니다';

  @override
  String get developerOptions => '개발자 옵션';

  @override
  String get hcsDemoData => 'Heart Centric Score 데모';

  @override
  String get hcsDemoHint =>
      '건강 앱 데이터 대신 생성한 예시 데이터로 Heart Centric Score 화면을 보여줍니다.';

  @override
  String get hcsDemoOff => '끄기 (실제 데이터)';

  @override
  String get hcsDemoNormal => '정상';

  @override
  String get hcsDemoCaution => '주의 (하루 밤 이상)';

  @override
  String get hcsDemoAlert => '경고 (2일 연속 이상)';

  @override
  String get hcsDemoLearning => '기준값 학습 중';

  @override
  String get hcsDemoBadge => '데모';

  @override
  String get hcsDemoBanner => '데모 데이터로 표시 중입니다. 실제 측정값이 아닙니다.';
}
