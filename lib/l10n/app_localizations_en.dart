// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLanguageCurrent => 'English';

  @override
  String get settingsLanguageHint => 'Change the app language in iOS Settings';

  @override
  String get commonOk => 'OK';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get watchCheckConnection => 'Please check your watch connection.';

  @override
  String get watchMeasureEcgConfirm =>
      'Do you want to measure ECG on your watch?';

  @override
  String get watchAppLaunched => 'Watch app launched';

  @override
  String watchAppLaunchFailed(String error) {
    return 'Failed to launch watch app: $error';
  }

  @override
  String dataFetchFailed(String error) {
    return 'Failed to fetch data: $error';
  }

  @override
  String get dailyReportTitle => 'Daily Report';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get scoreHelpTitle => 'About your scores';

  @override
  String get dailyReportUpdating =>
      'Updating your daily report\nPlease wait a moment';

  @override
  String get vitalsEmptyTitle => 'No vital data measured yet';

  @override
  String get vitalsEmptyBody =>
      'Measure an ECG on your watch to see\nSpO2, heart rate, and skin temperature';

  @override
  String get ecgFetch => 'Fetch ECG';

  @override
  String get ecgMeasure => 'Measure ECG';

  @override
  String get ecgHelpTitle => 'Measuring ECG';

  @override
  String lastMeasured(String time) {
    return 'Last measured: $time';
  }

  @override
  String get ecgAnalysisAndRecords => 'ECG Analysis & Past Records';

  @override
  String get heartRate => 'Heart Rate';

  @override
  String get helpWhatItMeans => 'What it means';

  @override
  String get energyScore => 'Energy Score';

  @override
  String get energyHelpMeaning =>
      'A 0–100 score from Samsung Health estimating how much energy you have available today. Higher means you are better recovered and ready for activity.';

  @override
  String get activity => 'Activity';

  @override
  String get energyHelpActivity =>
      'Based on your activity and calories burned the previous day.';

  @override
  String get sleep => 'Sleep';

  @override
  String get energyHelpSleep =>
      'Last night\'s total sleep time and sleep quality feed the score.';

  @override
  String get sleepHr => 'Sleep HR';

  @override
  String get energyHelpSleepHr =>
      'Average heart rate during sleep. A lower resting heart rate usually means better recovery.';

  @override
  String get sleepHrv => 'Sleep HRV';

  @override
  String get energyHelpSleepHrv =>
      'Heart-rate variability during sleep, a marker of nervous-system recovery. Shown as “--” when your device does not provide it.';

  @override
  String get today => 'Today';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get sleepScore => 'Sleep Score';

  @override
  String sleepHelpMeaning(String source) {
    return 'A 0–100 score for last night\'s sleep quality from $source. It combines how long and how well you slept.';
  }

  @override
  String get totalSleepTime => 'Total sleep time';

  @override
  String get sleepHelpTotal =>
      '7–9 hours scores highest. Sleeping too little or too much lowers the score.';

  @override
  String get sleepCycles => 'Sleep cycles';

  @override
  String get sleepHelpCycles =>
      'The number of times you entered REM sleep. More complete cycles (around 4–5) means more restorative sleep.';

  @override
  String get awakeRestless => 'Awake / restless';

  @override
  String get sleepHelpAwake =>
      'Time spent awake or restless during the night. Less is better.';

  @override
  String get physicalRecoveryDeep => 'Physical recovery (Deep)';

  @override
  String get sleepHelpDeep =>
      'Share of deep sleep, which restores your body. About 20% of total sleep is ideal.';

  @override
  String get mentalRecoveryRem => 'Mental recovery (REM)';

  @override
  String get sleepHelpRem =>
      'Share of REM sleep, which supports memory and mood. About 25% of total sleep is ideal.';

  @override
  String get lastNight => 'Last night';

  @override
  String totalSleepValue(String duration) {
    return 'Total sleep  $duration';
  }

  @override
  String sleepStageSummary(String deep, String rem, int cycles) {
    return 'Deep $deep%  ·  REM $rem%  ·  Cycles $cycles';
  }

  @override
  String minutesValue(int minutes) {
    return '$minutes min';
  }

  @override
  String hoursMinutes(int hours, int minutes) {
    return '${hours}h ${minutes}m';
  }

  @override
  String get ecgHelpWhatTitle => 'What it does';

  @override
  String get ecgHelpWhat =>
      'Measuring an ECG on your watch records your heart\'s electrical activity to screen for irregular rhythms such as atrial fibrillation.';

  @override
  String get ecgHelpVitalsTitle => 'Vital signs captured';

  @override
  String get ecgHelpVitals =>
      'Each measurement also collects your SpO2, heart rate and skin temperature at the same time.';

  @override
  String get ecgHelpReportTitle => 'Feeds your daily report';

  @override
  String get ecgHelpReport =>
      'These readings are automatically reflected in your daily report.';

  @override
  String get ecgHelpRecordsTitle => 'Saved to records';

  @override
  String get ecgHelpRecords =>
      'Every measurement is saved to your records calendar, so you can track your heart health over time.';

  @override
  String get scoreHelpTipTitle => 'Tip';

  @override
  String get scoreHelpTip =>
      'Tap the score card to open its detailed metrics and guidance.';

  @override
  String get scoreHelpButtonTooltip => 'About this score';

  @override
  String get rangeOptimal => 'Optimal';

  @override
  String get rangeCheck => 'Check';

  @override
  String rangeOptimalValue(String range) {
    return 'Optimal $range';
  }

  @override
  String get sleepStageDeep => 'Deep';

  @override
  String get sleepStageRem => 'REM';

  @override
  String get sleepStageLight => 'Light';

  @override
  String get sleepStageAwake => 'Awake';

  @override
  String get viewCalendarAndRecords => 'View calendar & records';

  @override
  String get refresh => 'Refresh';

  @override
  String get totalMeasurements => 'Total measurements';

  @override
  String get abnormalFindings => 'Possible abnormalities';

  @override
  String get ecgAbnormal => 'Possibly abnormal';

  @override
  String get ecgNormal => 'Normal';

  @override
  String get recordsCalendar => 'Records Calendar';

  @override
  String get ecgAnalysis => 'ECG Analysis';

  @override
  String get ecgAnalysisHelpTooltip => 'About ECG Analysis';

  @override
  String get pastRecords => 'Past records';

  @override
  String get ecgAnalysisHelpHowTitle => 'How it works';

  @override
  String get ecgAnalysisHelpHow =>
      'Your single-lead watch recording is analysed by AI to screen for irregular heart rhythms such as atrial fibrillation.';

  @override
  String get ecgAnalysisHelpAiTitle => 'What AI looks for';

  @override
  String get ecgAnalysisHelpAi =>
      'The model flags patterns associated with AMI, IMI and LMI — types of myocardial infarction — when probability exceeds 70 %.';

  @override
  String get ecgAnalysisHelpViewTitle => 'Viewing results';

  @override
  String get ecgAnalysisHelpView =>
      'Tap any record below to open the full waveform, lead selector, and detailed findings from the analysis.';

  @override
  String get ecgAnalysisHelpDisclaimerTitle => 'Disclaimer';

  @override
  String get ecgAnalysisHelpDisclaimer =>
      'This is a screening tool only. It does not replace a clinical ECG or medical diagnosis. Consult a doctor if you have concerns.';

  @override
  String get ecgEmptyTitle => 'No ECG recorded yet';

  @override
  String get ecgEmptyBody => 'Measure an ECG to see a detailed analysis';

  @override
  String hoursMinutesShort(int hours, int minutes) {
    return '${hours}h ${minutes}m';
  }

  @override
  String minutesShort(int minutes) {
    return '${minutes}m';
  }

  @override
  String get monthlyReport => 'Monthly Report';

  @override
  String get monthlyReportSubtitle => 'Monthly average · vs last month';

  @override
  String get ecgMeasurementHelpTooltip => 'About ECG measurement';

  @override
  String get scores => 'Scores';

  @override
  String get energy => 'Energy';

  @override
  String get totalSleep => 'Total sleep';

  @override
  String get deepSleep => 'Deep sleep';

  @override
  String get remSleep => 'REM sleep';

  @override
  String get vitals => 'Vitals';

  @override
  String get ecgMeasurements => 'ECG measurements';

  @override
  String get thisMonthVsLastMonth => 'This month vs last month';

  @override
  String get noDataLastMonth => 'No data last month';

  @override
  String get thisMonth => 'This month';

  @override
  String get lastMonth => 'Last month';

  @override
  String get ecgHelpSavedHereTitle => 'Saved here';

  @override
  String get ecgHelpSavedHere =>
      'Every measurement is stored on this calendar, so you can track your heart health over time.';

  @override
  String get noScoreRecordForDay => 'No score record for this day';

  @override
  String scoreSummaryForDay(String date) {
    return '$date · Score summary';
  }

  @override
  String get noWaveformData => 'No waveform data';

  @override
  String get abnormalFindingSuspected => 'Abnormal finding suspected';

  @override
  String get noneDetected => 'None detected';

  @override
  String get todaysEcg => 'Today\'s ECG';

  @override
  String get findings => 'Findings';

  @override
  String get analysing => 'Analysing…';

  @override
  String get selectLead => 'Select Lead';

  @override
  String get noDataForLead => 'No data available for this lead.';

  @override
  String leadLabel(String lead) {
    return 'Lead $lead';
  }

  @override
  String get pinchToZoom => 'Pinch to zoom';

  @override
  String get normalRhythm => 'Normal rhythm';

  @override
  String get aiDetectedIrregularity => 'AI detected possible irregularity';

  @override
  String get aiNoIrregularity => 'No irregularity detected by AI';

  @override
  String get date => 'Date';

  @override
  String get device => 'Device';

  @override
  String get profileSaved => 'Profile saved successfully.';

  @override
  String saveFailed(String error) {
    return 'Failed to save: $error';
  }

  @override
  String get changeProfilePhoto => 'Change profile photo';

  @override
  String get takePhoto => 'Take a photo';

  @override
  String get chooseFromGallery => 'Choose from gallery';

  @override
  String get useDefaultPhoto => 'Use default photo';

  @override
  String get changePhoto => 'Change photo';

  @override
  String get personalInfo => 'Personal Info';

  @override
  String get name => 'Name';

  @override
  String get enterName => 'Enter your name';

  @override
  String get phone => 'Phone';

  @override
  String get enterPhone => 'Enter your phone number';

  @override
  String get dateOfBirth => 'Date of birth';

  @override
  String get selectDate => 'Select date';

  @override
  String get address => 'Address';

  @override
  String get streetAddress => 'Street address';

  @override
  String get searchAddress => 'Search for address';

  @override
  String get detailedAddress => 'Detailed address';

  @override
  String get enterDetailedAddress => 'Enter detailed address';

  @override
  String get save => 'Save';

  @override
  String get logout => 'Log out';

  @override
  String get logoutConfirm => 'Are you sure you want to log out?';

  @override
  String googleLoginFailed(String error) {
    return 'An error occurred while signing in with Google: $error';
  }

  @override
  String appleLoginFailed(String error) {
    return 'An error occurred while signing in with Apple: $error';
  }

  @override
  String get signInWithGoogle => 'Sign in with Google';

  @override
  String get signInWithApple => 'Sign in with Apple';

  @override
  String get heartCentricScore => 'Heart Centric Score';

  @override
  String get hcsBNormal => 'Normal';

  @override
  String get hcsBCaution => 'Caution';

  @override
  String get hcsBAlert => 'Alert';

  @override
  String get hcsBInsufficient => 'Not enough data';

  @override
  String get hcsRestingHeartRate => 'Resting heart rate';

  @override
  String get hcsNightSpo2 => 'SpO2 (overnight)';

  @override
  String get hcsNightHrv => 'HRV (SDNN, overnight)';

  @override
  String get hcsNightRespiratoryRate => 'Respiratory rate (overnight)';

  @override
  String get hcsWristTempChange => 'Wrist temperature change';

  @override
  String get hcsNightHeartRate => 'Heart rate (overnight)';

  @override
  String get hcsWristTemp => 'Wrist temperature (overnight)';

  @override
  String hcsPerMinute(String value) {
    return '$value/min';
  }

  @override
  String get sexMale => 'Male';

  @override
  String get sexFemale => 'Female';

  @override
  String hcsAGroup(String sex, String age) {
    return '$sex · $age';
  }

  @override
  String get hcsASubtitle => 'Compared with people of your sex and age';

  @override
  String get hcsAHelpMeaning =>
      'A 0–100 score of your heart health compared with people of the same sex and age group. Each metric is scored 0–10 and combined as a weighted average.';

  @override
  String get hcsAHelpItemsTitle => 'Metrics';

  @override
  String get hcsAHelpItems =>
      'Resting heart rate, overnight SpO2, HRV and respiratory rate, VO2 max, BMI and wrist temperature change. Metrics without data are shown as “No data” and are not counted.';

  @override
  String get hcsAHelpCoverageTitle => 'Coverage';

  @override
  String get hcsAHelpCoverage =>
      'When only some metrics are available, their weights are rescaled to add up to 100%. A score is calculated as long as at least one metric is available.';

  @override
  String get hcsNotCalculated => 'Not calculated yet.';

  @override
  String get hcsAUnderage => 'HCS-A is available for users aged 18 or older.';

  @override
  String get hcsANoProfile =>
      'Set your sex and date of birth in the Health app to calculate HCS-A.';

  @override
  String get hcsANoProfileAndroid =>
      'Set your sex and date of birth in Samsung Health > Profile to calculate HCS-A.';

  @override
  String hcsACoverage(int available, int total) {
    return 'Calculated from $available of $total metrics';
  }

  @override
  String hcsANeedMoreItems(int count) {
    return 'At least $count metrics are needed to calculate a score.';
  }

  @override
  String get hcsNoData => 'No data';

  @override
  String get hcsAHelpConditionsTitle => 'Measurement guide';

  @override
  String get hcsAHelpConditions =>
      'Set up the following and each metric is recorded automatically.\n• Resting heart rate: wear your watch during the day.\n• Overnight SpO2: turn on background measurements in Watch Settings > Blood Oxygen, and sleep wearing your watch.\n• Overnight HRV and respiratory rate: turn on a sleep schedule and Sleep tracking in Health > Sleep, and sleep at least 3 hours wearing your watch.\n• VO2 max: record an outdoor walk, run or hike with the Workout app on your watch.\n• BMI: enter your height and weight in the Health app.\n• Wrist temperature change: turn on Sleep tracking and sleep wearing your watch. It is calculated once you have nights recorded at least two days apart.\nIf there is nothing in the last 7 days, the most recent single day is used.';

  @override
  String get hcsAHelpConditionsAndroid =>
      'Set up the following and each metric is recorded automatically.\n• Heart rate (in place of resting heart rate): set heart rate measurement to Always in Samsung Health, and sleep at least 3 hours wearing your watch. Your sleeping heart rate is used.\n• Overnight SpO2: turn on measurement during sleep in Watch Settings > Blood Oxygen, and sleep wearing your watch.\n• VO2 max: record an outdoor run with your watch.\n• BMI: enter your height and weight in Samsung Health.\n• Skin temperature change: sleep wearing a watch that measures skin temperature during sleep. It is calculated once you have nights recorded at least two days apart.\n• HRV and respiratory rate are not provided by Samsung Health, so they are left out.\nIf there is nothing in the last 7 days, the most recent single day is used.';

  @override
  String get hcsBSubtitle => 'Last night compared with your usual';

  @override
  String get hcsBNormalDescription => 'Similar to your usual.';

  @override
  String get hcsBCautionDescription => 'A little different from your usual.';

  @override
  String get hcsBAlertDescription =>
      'Very different from your usual. Check how you feel.';

  @override
  String hcsBLearning(int nights, int required) {
    return 'Learning your baseline ($nights/$required nights)';
  }

  @override
  String get hcsBTooFewVariables =>
      'Not enough metrics were measured last night.';

  @override
  String get hcsBNoLastNight => 'No data from last night.';

  @override
  String get hcsBHelpMeaning =>
      'Compares last night’s sleep-time vitals (HRV, heart rate, respiratory rate, SpO2, wrist temperature) with your own recent baseline to spot unusual changes.';

  @override
  String get hcsBHelpBaselineTitle => 'Baseline';

  @override
  String get hcsBHelpBaseline =>
      'Your baseline is built from the 28 nights before the last 2 days. One valid night per metric is enough to start; results get more reliable as more nights are recorded.';

  @override
  String get hcsBHelpLevelsTitle => 'Levels';

  @override
  String get hcsBHelpLevels =>
      'Normal, Caution or Alert, based on how unusual last night was compared with your own past nights. Alert requires 2 unusual nights in a row.';

  @override
  String get hcsBHelpIndexTitle => 'Deviation index';

  @override
  String get hcsBHelpIndex =>
      '0–100. Higher means closer to your usual. It is a personal measure and not meant for comparing with others.';

  @override
  String get hcsBHelpGuideTitle => 'Measurement guide';

  @override
  String get hcsBHelpGuide =>
      'HCS-B compares what is recorded while you sleep with your usual nights. Set up the following and it is recorded automatically.\n• Turn on a sleep schedule and Sleep tracking in Health > Sleep, and sleep at least 3 hours wearing your watch. (overnight heart rate, HRV, respiratory rate, wrist temperature)\n• Turn on background measurements in Watch Settings > Blood Oxygen. (overnight SpO2)\n• It is calculated once you have last night\'s record and one from at least two days earlier. Wearing your watch every night makes the result more reliable.';

  @override
  String get hcsBHelpGuideAndroid =>
      'HCS-B compares what is recorded while you sleep with your usual nights. Set up the following and it is recorded automatically.\n• Sleep at least 3 hours wearing your watch. (overnight heart rate, skin temperature)\n• Turn on measurement during sleep in Watch Settings > Blood Oxygen. (overnight SpO2)\n• HRV and respiratory rate are not provided by Samsung Health, so the remaining metrics are compared.\n• It is calculated once you have last night\'s record and one from at least two days earlier. Wearing your watch every night makes the result more reliable.';

  @override
  String get hcsBIndexLabel => 'Deviation index';

  @override
  String hcsBMainFactors(String factors) {
    return 'Main factors: $factors';
  }

  @override
  String hcsBUsual(String value) {
    return '(usual $value)';
  }

  @override
  String get hcsDisclaimerNotMedical =>
      'HCS is not a medical device and does not diagnose disease.';

  @override
  String get hcsDisclaimerHcsB =>
      'An HCS-B alert means “different from your usual”; causes vary, including lack of sleep, alcohol, exercise or stress.';

  @override
  String get hcsDisclaimerSymptoms =>
      'If you have symptoms such as chest pain or shortness of breath, contact a medical facility regardless of your score.';

  @override
  String get scoreHelpHcsA =>
      'Your heart health compared with people of the same sex and age group (0–100).';

  @override
  String get scoreHelpHcsB =>
      'Whether last night was different from your usual, based on your own 28-day baseline.';

  @override
  String get scoreHelpDisclaimerTitle => 'Note';

  @override
  String get hcsBIndexMonthly => 'HCS-B deviation index';

  @override
  String get hcsLoadFailed => 'Could not load the Heart Centric Score';

  @override
  String get hcsLoadFailedShort => 'Failed to load';

  @override
  String get retry => 'Retry';

  @override
  String get skinTemperature => 'Skin temperature';

  @override
  String ageRange(int from, int to) {
    return '$from–$to';
  }

  @override
  String ageOrOlder(int age) {
    return '$age+';
  }

  @override
  String get ecgHelpWhatIos =>
      'Record an ECG with the ECG app on your Apple Watch, then tap “Fetch ECG” to bring it in from the Health app. It records your heart\'s electrical activity to screen for irregular rhythms such as atrial fibrillation.';

  @override
  String get ecgHelpVitalsTitleIos => 'Vital signs from the Health app';

  @override
  String get ecgHelpVitalsIos =>
      'SpO2, heart rate and wrist temperature are read from the Health app (Apple Watch), separately from ECG recordings.';

  @override
  String get ecgEmptyBodyIos =>
      'Record an ECG on your Apple Watch and fetch it to see a detailed analysis';

  @override
  String get developerOptions => 'Developer options';

  @override
  String get hcsDemoData => 'Heart Centric Score demo';

  @override
  String get hcsDemoHint =>
      'Shows the Heart Centric Score screens with generated sample data instead of your Health app data.';

  @override
  String get hcsDemoOff => 'Off (real data)';

  @override
  String get hcsDemoNormal => 'Normal';

  @override
  String get hcsDemoCaution => 'Caution (1 unusual night)';

  @override
  String get hcsDemoAlert => 'Alert (2 unusual nights in a row)';

  @override
  String get hcsDemoLearning => 'Learning baseline';

  @override
  String get hcsDemoBadge => 'Demo';

  @override
  String get hcsDemoBanner => 'Showing demo data, not your real measurements.';
}
