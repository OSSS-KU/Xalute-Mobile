import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ko.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ko')
  ];

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsLanguageCurrent.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get settingsLanguageCurrent;

  /// No description provided for @settingsLanguageHint.
  ///
  /// In en, this message translates to:
  /// **'Change the app language in iOS Settings'**
  String get settingsLanguageHint;

  /// No description provided for @commonOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get commonOk;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @watchCheckConnection.
  ///
  /// In en, this message translates to:
  /// **'Please check your watch connection.'**
  String get watchCheckConnection;

  /// No description provided for @watchMeasureEcgConfirm.
  ///
  /// In en, this message translates to:
  /// **'Do you want to measure ECG on your watch?'**
  String get watchMeasureEcgConfirm;

  /// No description provided for @watchAppLaunched.
  ///
  /// In en, this message translates to:
  /// **'Watch app launched'**
  String get watchAppLaunched;

  /// No description provided for @watchAppLaunchFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to launch watch app: {error}'**
  String watchAppLaunchFailed(String error);

  /// No description provided for @dataFetchFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to fetch data: {error}'**
  String dataFetchFailed(String error);

  /// No description provided for @dailyReportTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily Report'**
  String get dailyReportTitle;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @scoreHelpTitle.
  ///
  /// In en, this message translates to:
  /// **'About your scores'**
  String get scoreHelpTitle;

  /// No description provided for @dailyReportUpdating.
  ///
  /// In en, this message translates to:
  /// **'Updating your daily report\nPlease wait a moment'**
  String get dailyReportUpdating;

  /// No description provided for @vitalsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No vital data measured yet'**
  String get vitalsEmptyTitle;

  /// No description provided for @vitalsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Measure an ECG on your watch to see\nSpO2, heart rate, and skin temperature'**
  String get vitalsEmptyBody;

  /// No description provided for @ecgFetch.
  ///
  /// In en, this message translates to:
  /// **'Fetch ECG'**
  String get ecgFetch;

  /// No description provided for @ecgMeasure.
  ///
  /// In en, this message translates to:
  /// **'Measure ECG'**
  String get ecgMeasure;

  /// No description provided for @ecgHelpTitle.
  ///
  /// In en, this message translates to:
  /// **'Measuring ECG'**
  String get ecgHelpTitle;

  /// No description provided for @lastMeasured.
  ///
  /// In en, this message translates to:
  /// **'Last measured: {time}'**
  String lastMeasured(String time);

  /// No description provided for @ecgAnalysisAndRecords.
  ///
  /// In en, this message translates to:
  /// **'ECG Analysis & Past Records'**
  String get ecgAnalysisAndRecords;

  /// No description provided for @heartRate.
  ///
  /// In en, this message translates to:
  /// **'Heart Rate'**
  String get heartRate;

  /// No description provided for @helpWhatItMeans.
  ///
  /// In en, this message translates to:
  /// **'What it means'**
  String get helpWhatItMeans;

  /// No description provided for @energyScore.
  ///
  /// In en, this message translates to:
  /// **'Energy Score'**
  String get energyScore;

  /// No description provided for @energyHelpMeaning.
  ///
  /// In en, this message translates to:
  /// **'A 0–100 score from Samsung Health estimating how much energy you have available today. Higher means you are better recovered and ready for activity.'**
  String get energyHelpMeaning;

  /// No description provided for @activity.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get activity;

  /// No description provided for @energyHelpActivity.
  ///
  /// In en, this message translates to:
  /// **'Based on your activity and calories burned the previous day.'**
  String get energyHelpActivity;

  /// No description provided for @sleep.
  ///
  /// In en, this message translates to:
  /// **'Sleep'**
  String get sleep;

  /// No description provided for @energyHelpSleep.
  ///
  /// In en, this message translates to:
  /// **'Last night\'s total sleep time and sleep quality feed the score.'**
  String get energyHelpSleep;

  /// No description provided for @sleepHr.
  ///
  /// In en, this message translates to:
  /// **'Sleep HR'**
  String get sleepHr;

  /// No description provided for @energyHelpSleepHr.
  ///
  /// In en, this message translates to:
  /// **'Average heart rate during sleep. A lower resting heart rate usually means better recovery.'**
  String get energyHelpSleepHr;

  /// No description provided for @sleepHrv.
  ///
  /// In en, this message translates to:
  /// **'Sleep HRV'**
  String get sleepHrv;

  /// No description provided for @energyHelpSleepHrv.
  ///
  /// In en, this message translates to:
  /// **'Heart-rate variability during sleep, a marker of nervous-system recovery. Shown as “--” when your device does not provide it.'**
  String get energyHelpSleepHrv;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @sleepScore.
  ///
  /// In en, this message translates to:
  /// **'Sleep Score'**
  String get sleepScore;

  /// No description provided for @sleepHelpMeaning.
  ///
  /// In en, this message translates to:
  /// **'A 0–100 score for last night\'s sleep quality from {source}. It combines how long and how well you slept.'**
  String sleepHelpMeaning(String source);

  /// No description provided for @totalSleepTime.
  ///
  /// In en, this message translates to:
  /// **'Total sleep time'**
  String get totalSleepTime;

  /// No description provided for @sleepHelpTotal.
  ///
  /// In en, this message translates to:
  /// **'7–9 hours scores highest. Sleeping too little or too much lowers the score.'**
  String get sleepHelpTotal;

  /// No description provided for @sleepCycles.
  ///
  /// In en, this message translates to:
  /// **'Sleep cycles'**
  String get sleepCycles;

  /// No description provided for @sleepHelpCycles.
  ///
  /// In en, this message translates to:
  /// **'The number of times you entered REM sleep. More complete cycles (around 4–5) means more restorative sleep.'**
  String get sleepHelpCycles;

  /// No description provided for @awakeRestless.
  ///
  /// In en, this message translates to:
  /// **'Awake / restless'**
  String get awakeRestless;

  /// No description provided for @sleepHelpAwake.
  ///
  /// In en, this message translates to:
  /// **'Time spent awake or restless during the night. Less is better.'**
  String get sleepHelpAwake;

  /// No description provided for @physicalRecoveryDeep.
  ///
  /// In en, this message translates to:
  /// **'Physical recovery (Deep)'**
  String get physicalRecoveryDeep;

  /// No description provided for @sleepHelpDeep.
  ///
  /// In en, this message translates to:
  /// **'Share of deep sleep, which restores your body. About 20% of total sleep is ideal.'**
  String get sleepHelpDeep;

  /// No description provided for @mentalRecoveryRem.
  ///
  /// In en, this message translates to:
  /// **'Mental recovery (REM)'**
  String get mentalRecoveryRem;

  /// No description provided for @sleepHelpRem.
  ///
  /// In en, this message translates to:
  /// **'Share of REM sleep, which supports memory and mood. About 25% of total sleep is ideal.'**
  String get sleepHelpRem;

  /// No description provided for @lastNight.
  ///
  /// In en, this message translates to:
  /// **'Last night'**
  String get lastNight;

  /// No description provided for @totalSleepValue.
  ///
  /// In en, this message translates to:
  /// **'Total sleep  {duration}'**
  String totalSleepValue(String duration);

  /// No description provided for @sleepStageSummary.
  ///
  /// In en, this message translates to:
  /// **'Deep {deep}%  ·  REM {rem}%  ·  Cycles {cycles}'**
  String sleepStageSummary(String deep, String rem, int cycles);

  /// No description provided for @minutesValue.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String minutesValue(int minutes);

  /// No description provided for @hoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours}h {minutes}m'**
  String hoursMinutes(int hours, int minutes);

  /// No description provided for @ecgHelpWhatTitle.
  ///
  /// In en, this message translates to:
  /// **'What it does'**
  String get ecgHelpWhatTitle;

  /// No description provided for @ecgHelpWhat.
  ///
  /// In en, this message translates to:
  /// **'Measuring an ECG on your watch records your heart\'s electrical activity to screen for irregular rhythms such as atrial fibrillation.'**
  String get ecgHelpWhat;

  /// No description provided for @ecgHelpVitalsTitle.
  ///
  /// In en, this message translates to:
  /// **'Vital signs captured'**
  String get ecgHelpVitalsTitle;

  /// No description provided for @ecgHelpVitals.
  ///
  /// In en, this message translates to:
  /// **'Each measurement also collects your SpO2, heart rate and skin temperature at the same time.'**
  String get ecgHelpVitals;

  /// No description provided for @ecgHelpReportTitle.
  ///
  /// In en, this message translates to:
  /// **'Feeds your daily report'**
  String get ecgHelpReportTitle;

  /// No description provided for @ecgHelpReport.
  ///
  /// In en, this message translates to:
  /// **'These readings are automatically reflected in your daily report.'**
  String get ecgHelpReport;

  /// No description provided for @ecgHelpRecordsTitle.
  ///
  /// In en, this message translates to:
  /// **'Saved to records'**
  String get ecgHelpRecordsTitle;

  /// No description provided for @ecgHelpRecords.
  ///
  /// In en, this message translates to:
  /// **'Every measurement is saved to your records calendar, so you can track your heart health over time.'**
  String get ecgHelpRecords;

  /// No description provided for @scoreHelpTipTitle.
  ///
  /// In en, this message translates to:
  /// **'Tip'**
  String get scoreHelpTipTitle;

  /// No description provided for @scoreHelpTip.
  ///
  /// In en, this message translates to:
  /// **'Tap the score card to open its detailed metrics and guidance.'**
  String get scoreHelpTip;

  /// No description provided for @scoreHelpButtonTooltip.
  ///
  /// In en, this message translates to:
  /// **'About this score'**
  String get scoreHelpButtonTooltip;

  /// No description provided for @rangeOptimal.
  ///
  /// In en, this message translates to:
  /// **'Optimal'**
  String get rangeOptimal;

  /// No description provided for @rangeCheck.
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get rangeCheck;

  /// No description provided for @rangeOptimalValue.
  ///
  /// In en, this message translates to:
  /// **'Optimal {range}'**
  String rangeOptimalValue(String range);

  /// No description provided for @sleepStageDeep.
  ///
  /// In en, this message translates to:
  /// **'Deep'**
  String get sleepStageDeep;

  /// No description provided for @sleepStageRem.
  ///
  /// In en, this message translates to:
  /// **'REM'**
  String get sleepStageRem;

  /// No description provided for @sleepStageLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get sleepStageLight;

  /// No description provided for @sleepStageAwake.
  ///
  /// In en, this message translates to:
  /// **'Awake'**
  String get sleepStageAwake;

  /// No description provided for @viewCalendarAndRecords.
  ///
  /// In en, this message translates to:
  /// **'View calendar & records'**
  String get viewCalendarAndRecords;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @totalMeasurements.
  ///
  /// In en, this message translates to:
  /// **'Total measurements'**
  String get totalMeasurements;

  /// No description provided for @abnormalFindings.
  ///
  /// In en, this message translates to:
  /// **'Possible abnormalities'**
  String get abnormalFindings;

  /// No description provided for @ecgAbnormal.
  ///
  /// In en, this message translates to:
  /// **'Possibly abnormal'**
  String get ecgAbnormal;

  /// No description provided for @ecgNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get ecgNormal;

  /// No description provided for @recordsCalendar.
  ///
  /// In en, this message translates to:
  /// **'Records Calendar'**
  String get recordsCalendar;

  /// No description provided for @ecgAnalysis.
  ///
  /// In en, this message translates to:
  /// **'ECG Analysis'**
  String get ecgAnalysis;

  /// No description provided for @ecgAnalysisHelpTooltip.
  ///
  /// In en, this message translates to:
  /// **'About ECG Analysis'**
  String get ecgAnalysisHelpTooltip;

  /// No description provided for @pastRecords.
  ///
  /// In en, this message translates to:
  /// **'Past records'**
  String get pastRecords;

  /// No description provided for @ecgAnalysisHelpHowTitle.
  ///
  /// In en, this message translates to:
  /// **'How it works'**
  String get ecgAnalysisHelpHowTitle;

  /// No description provided for @ecgAnalysisHelpHow.
  ///
  /// In en, this message translates to:
  /// **'Your single-lead watch recording is analysed by AI to screen for irregular heart rhythms such as atrial fibrillation.'**
  String get ecgAnalysisHelpHow;

  /// No description provided for @ecgAnalysisHelpAiTitle.
  ///
  /// In en, this message translates to:
  /// **'What AI looks for'**
  String get ecgAnalysisHelpAiTitle;

  /// No description provided for @ecgAnalysisHelpAi.
  ///
  /// In en, this message translates to:
  /// **'The model flags patterns associated with AMI, IMI and LMI — types of myocardial infarction — when probability exceeds 70 %.'**
  String get ecgAnalysisHelpAi;

  /// No description provided for @ecgAnalysisHelpViewTitle.
  ///
  /// In en, this message translates to:
  /// **'Viewing results'**
  String get ecgAnalysisHelpViewTitle;

  /// No description provided for @ecgAnalysisHelpView.
  ///
  /// In en, this message translates to:
  /// **'Tap any record below to open the full waveform, lead selector, and detailed findings from the analysis.'**
  String get ecgAnalysisHelpView;

  /// No description provided for @ecgAnalysisHelpDisclaimerTitle.
  ///
  /// In en, this message translates to:
  /// **'Disclaimer'**
  String get ecgAnalysisHelpDisclaimerTitle;

  /// No description provided for @ecgAnalysisHelpDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'This is a screening tool only. It does not replace a clinical ECG or medical diagnosis. Consult a doctor if you have concerns.'**
  String get ecgAnalysisHelpDisclaimer;

  /// No description provided for @ecgEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No ECG recorded yet'**
  String get ecgEmptyTitle;

  /// No description provided for @ecgEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Measure an ECG to see a detailed analysis'**
  String get ecgEmptyBody;

  /// No description provided for @hoursMinutesShort.
  ///
  /// In en, this message translates to:
  /// **'{hours}h {minutes}m'**
  String hoursMinutesShort(int hours, int minutes);

  /// No description provided for @minutesShort.
  ///
  /// In en, this message translates to:
  /// **'{minutes}m'**
  String minutesShort(int minutes);

  /// No description provided for @monthlyReport.
  ///
  /// In en, this message translates to:
  /// **'Monthly Report'**
  String get monthlyReport;

  /// No description provided for @monthlyReportSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Monthly average · vs last month'**
  String get monthlyReportSubtitle;

  /// No description provided for @ecgMeasurementHelpTooltip.
  ///
  /// In en, this message translates to:
  /// **'About ECG measurement'**
  String get ecgMeasurementHelpTooltip;

  /// No description provided for @scores.
  ///
  /// In en, this message translates to:
  /// **'Scores'**
  String get scores;

  /// No description provided for @energy.
  ///
  /// In en, this message translates to:
  /// **'Energy'**
  String get energy;

  /// No description provided for @totalSleep.
  ///
  /// In en, this message translates to:
  /// **'Total sleep'**
  String get totalSleep;

  /// No description provided for @deepSleep.
  ///
  /// In en, this message translates to:
  /// **'Deep sleep'**
  String get deepSleep;

  /// No description provided for @remSleep.
  ///
  /// In en, this message translates to:
  /// **'REM sleep'**
  String get remSleep;

  /// No description provided for @vitals.
  ///
  /// In en, this message translates to:
  /// **'Vitals'**
  String get vitals;

  /// No description provided for @ecgMeasurements.
  ///
  /// In en, this message translates to:
  /// **'ECG measurements'**
  String get ecgMeasurements;

  /// No description provided for @thisMonthVsLastMonth.
  ///
  /// In en, this message translates to:
  /// **'This month vs last month'**
  String get thisMonthVsLastMonth;

  /// No description provided for @noDataLastMonth.
  ///
  /// In en, this message translates to:
  /// **'No data last month'**
  String get noDataLastMonth;

  /// No description provided for @thisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get thisMonth;

  /// No description provided for @lastMonth.
  ///
  /// In en, this message translates to:
  /// **'Last month'**
  String get lastMonth;

  /// No description provided for @ecgHelpSavedHereTitle.
  ///
  /// In en, this message translates to:
  /// **'Saved here'**
  String get ecgHelpSavedHereTitle;

  /// No description provided for @ecgHelpSavedHere.
  ///
  /// In en, this message translates to:
  /// **'Every measurement is stored on this calendar, so you can track your heart health over time.'**
  String get ecgHelpSavedHere;

  /// No description provided for @noScoreRecordForDay.
  ///
  /// In en, this message translates to:
  /// **'No score record for this day'**
  String get noScoreRecordForDay;

  /// No description provided for @scoreSummaryForDay.
  ///
  /// In en, this message translates to:
  /// **'{date} · Score summary'**
  String scoreSummaryForDay(String date);

  /// No description provided for @noWaveformData.
  ///
  /// In en, this message translates to:
  /// **'No waveform data'**
  String get noWaveformData;

  /// No description provided for @abnormalFindingSuspected.
  ///
  /// In en, this message translates to:
  /// **'Abnormal finding suspected'**
  String get abnormalFindingSuspected;

  /// No description provided for @noneDetected.
  ///
  /// In en, this message translates to:
  /// **'None detected'**
  String get noneDetected;

  /// No description provided for @todaysEcg.
  ///
  /// In en, this message translates to:
  /// **'Today\'s ECG'**
  String get todaysEcg;

  /// No description provided for @findings.
  ///
  /// In en, this message translates to:
  /// **'Findings'**
  String get findings;

  /// No description provided for @analysing.
  ///
  /// In en, this message translates to:
  /// **'Analysing…'**
  String get analysing;

  /// No description provided for @selectLead.
  ///
  /// In en, this message translates to:
  /// **'Select Lead'**
  String get selectLead;

  /// No description provided for @noDataForLead.
  ///
  /// In en, this message translates to:
  /// **'No data available for this lead.'**
  String get noDataForLead;

  /// No description provided for @leadLabel.
  ///
  /// In en, this message translates to:
  /// **'Lead {lead}'**
  String leadLabel(String lead);

  /// No description provided for @pinchToZoom.
  ///
  /// In en, this message translates to:
  /// **'Pinch to zoom'**
  String get pinchToZoom;

  /// No description provided for @normalRhythm.
  ///
  /// In en, this message translates to:
  /// **'Normal rhythm'**
  String get normalRhythm;

  /// No description provided for @aiDetectedIrregularity.
  ///
  /// In en, this message translates to:
  /// **'AI detected possible irregularity'**
  String get aiDetectedIrregularity;

  /// No description provided for @aiNoIrregularity.
  ///
  /// In en, this message translates to:
  /// **'No irregularity detected by AI'**
  String get aiNoIrregularity;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @device.
  ///
  /// In en, this message translates to:
  /// **'Device'**
  String get device;

  /// No description provided for @profileSaved.
  ///
  /// In en, this message translates to:
  /// **'Profile saved successfully.'**
  String get profileSaved;

  /// No description provided for @saveFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to save: {error}'**
  String saveFailed(String error);

  /// No description provided for @changeProfilePhoto.
  ///
  /// In en, this message translates to:
  /// **'Change profile photo'**
  String get changeProfilePhoto;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get takePhoto;

  /// No description provided for @chooseFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get chooseFromGallery;

  /// No description provided for @useDefaultPhoto.
  ///
  /// In en, this message translates to:
  /// **'Use default photo'**
  String get useDefaultPhoto;

  /// No description provided for @changePhoto.
  ///
  /// In en, this message translates to:
  /// **'Change photo'**
  String get changePhoto;

  /// No description provided for @personalInfo.
  ///
  /// In en, this message translates to:
  /// **'Personal Info'**
  String get personalInfo;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @enterName.
  ///
  /// In en, this message translates to:
  /// **'Enter your name'**
  String get enterName;

  /// No description provided for @phone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get phone;

  /// No description provided for @enterPhone.
  ///
  /// In en, this message translates to:
  /// **'Enter your phone number'**
  String get enterPhone;

  /// No description provided for @dateOfBirth.
  ///
  /// In en, this message translates to:
  /// **'Date of birth'**
  String get dateOfBirth;

  /// No description provided for @selectDate.
  ///
  /// In en, this message translates to:
  /// **'Select date'**
  String get selectDate;

  /// No description provided for @address.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get address;

  /// No description provided for @streetAddress.
  ///
  /// In en, this message translates to:
  /// **'Street address'**
  String get streetAddress;

  /// No description provided for @searchAddress.
  ///
  /// In en, this message translates to:
  /// **'Search for address'**
  String get searchAddress;

  /// No description provided for @detailedAddress.
  ///
  /// In en, this message translates to:
  /// **'Detailed address'**
  String get detailedAddress;

  /// No description provided for @enterDetailedAddress.
  ///
  /// In en, this message translates to:
  /// **'Enter detailed address'**
  String get enterDetailedAddress;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get logout;

  /// No description provided for @logoutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to log out?'**
  String get logoutConfirm;

  /// No description provided for @googleLoginFailed.
  ///
  /// In en, this message translates to:
  /// **'An error occurred while signing in with Google: {error}'**
  String googleLoginFailed(String error);

  /// No description provided for @appleLoginFailed.
  ///
  /// In en, this message translates to:
  /// **'An error occurred while signing in with Apple: {error}'**
  String appleLoginFailed(String error);

  /// No description provided for @signInWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Google'**
  String get signInWithGoogle;

  /// No description provided for @signInWithApple.
  ///
  /// In en, this message translates to:
  /// **'Sign in with Apple'**
  String get signInWithApple;

  /// No description provided for @heartCentricScore.
  ///
  /// In en, this message translates to:
  /// **'Heart Centric Score'**
  String get heartCentricScore;

  /// No description provided for @hcsBNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get hcsBNormal;

  /// No description provided for @hcsBCaution.
  ///
  /// In en, this message translates to:
  /// **'Caution'**
  String get hcsBCaution;

  /// No description provided for @hcsBAlert.
  ///
  /// In en, this message translates to:
  /// **'Alert'**
  String get hcsBAlert;

  /// No description provided for @hcsBInsufficient.
  ///
  /// In en, this message translates to:
  /// **'Not enough data'**
  String get hcsBInsufficient;

  /// No description provided for @hcsRestingHeartRate.
  ///
  /// In en, this message translates to:
  /// **'Resting heart rate'**
  String get hcsRestingHeartRate;

  /// No description provided for @hcsNightSpo2.
  ///
  /// In en, this message translates to:
  /// **'SpO2 (overnight)'**
  String get hcsNightSpo2;

  /// No description provided for @hcsNightHrv.
  ///
  /// In en, this message translates to:
  /// **'HRV (SDNN, overnight)'**
  String get hcsNightHrv;

  /// No description provided for @hcsNightRespiratoryRate.
  ///
  /// In en, this message translates to:
  /// **'Respiratory rate (overnight)'**
  String get hcsNightRespiratoryRate;

  /// No description provided for @hcsWristTempChange.
  ///
  /// In en, this message translates to:
  /// **'Wrist temperature change'**
  String get hcsWristTempChange;

  /// No description provided for @hcsNightHeartRate.
  ///
  /// In en, this message translates to:
  /// **'Heart rate (overnight)'**
  String get hcsNightHeartRate;

  /// No description provided for @hcsWristTemp.
  ///
  /// In en, this message translates to:
  /// **'Wrist temperature (overnight)'**
  String get hcsWristTemp;

  /// No description provided for @hcsPerMinute.
  ///
  /// In en, this message translates to:
  /// **'{value}/min'**
  String hcsPerMinute(String value);

  /// No description provided for @sexMale.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get sexMale;

  /// No description provided for @sexFemale.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get sexFemale;

  /// No description provided for @hcsAGroup.
  ///
  /// In en, this message translates to:
  /// **'{sex} · {age}'**
  String hcsAGroup(String sex, String age);

  /// No description provided for @hcsASubtitle.
  ///
  /// In en, this message translates to:
  /// **'Compared with people of your sex and age'**
  String get hcsASubtitle;

  /// No description provided for @hcsAHelpMeaning.
  ///
  /// In en, this message translates to:
  /// **'A 0–100 score of your heart health compared with people of the same sex and age group. Each metric is scored 0–10 and combined as a weighted average.'**
  String get hcsAHelpMeaning;

  /// No description provided for @hcsAHelpItemsTitle.
  ///
  /// In en, this message translates to:
  /// **'Metrics'**
  String get hcsAHelpItemsTitle;

  /// No description provided for @hcsAHelpItems.
  ///
  /// In en, this message translates to:
  /// **'Resting heart rate, overnight SpO2, HRV and respiratory rate, VO2 max, BMI and wrist temperature change. Metrics without data are shown as “No data” and are not counted.'**
  String get hcsAHelpItems;

  /// No description provided for @hcsAHelpCoverageTitle.
  ///
  /// In en, this message translates to:
  /// **'Coverage'**
  String get hcsAHelpCoverageTitle;

  /// No description provided for @hcsAHelpCoverage.
  ///
  /// In en, this message translates to:
  /// **'When only some metrics are available, their weights are rescaled to add up to 100%. A score is calculated as long as at least one metric is available.'**
  String get hcsAHelpCoverage;

  /// No description provided for @hcsNotCalculated.
  ///
  /// In en, this message translates to:
  /// **'Not calculated yet.'**
  String get hcsNotCalculated;

  /// No description provided for @hcsAUnderage.
  ///
  /// In en, this message translates to:
  /// **'HCS-A is available for users aged 18 or older.'**
  String get hcsAUnderage;

  /// No description provided for @hcsANoProfile.
  ///
  /// In en, this message translates to:
  /// **'Set your sex and date of birth in the Health app to calculate HCS-A.'**
  String get hcsANoProfile;

  /// No description provided for @hcsANoProfileAndroid.
  ///
  /// In en, this message translates to:
  /// **'Set your sex and date of birth in Samsung Health > Profile to calculate HCS-A.'**
  String get hcsANoProfileAndroid;

  /// No description provided for @hcsACoverage.
  ///
  /// In en, this message translates to:
  /// **'Calculated from {available} of {total} metrics'**
  String hcsACoverage(int available, int total);

  /// No description provided for @hcsANeedMoreItems.
  ///
  /// In en, this message translates to:
  /// **'At least {count} metrics are needed to calculate a score.'**
  String hcsANeedMoreItems(int count);

  /// No description provided for @hcsNoData.
  ///
  /// In en, this message translates to:
  /// **'No data'**
  String get hcsNoData;

  /// No description provided for @hcsAHelpConditionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Measurement guide'**
  String get hcsAHelpConditionsTitle;

  /// No description provided for @hcsAHelpConditions.
  ///
  /// In en, this message translates to:
  /// **'Set up the following and each metric is recorded automatically.\n• Resting heart rate: wear your watch during the day.\n• Overnight SpO2: turn on background measurements in Watch Settings > Blood Oxygen, and sleep wearing your watch.\n• Overnight HRV and respiratory rate: turn on a sleep schedule and Sleep tracking in Health > Sleep, and sleep at least 3 hours wearing your watch.\n• VO2 max: record an outdoor walk, run or hike with the Workout app on your watch.\n• BMI: enter your height and weight in the Health app.\n• Wrist temperature change: turn on Sleep tracking and sleep wearing your watch. It is calculated once you have nights recorded at least two days apart.\nIf there is nothing in the last 7 days, the most recent single day is used.'**
  String get hcsAHelpConditions;

  /// No description provided for @hcsAHelpConditionsAndroid.
  ///
  /// In en, this message translates to:
  /// **'Set up the following and each metric is recorded automatically.\n• Heart rate (in place of resting heart rate): set heart rate measurement to Always in Samsung Health, and sleep at least 3 hours wearing your watch. Your sleeping heart rate is used.\n• Overnight SpO2: turn on measurement during sleep in Watch Settings > Blood Oxygen, and sleep wearing your watch.\n• VO2 max: record an outdoor run with your watch.\n• BMI: enter your height and weight in Samsung Health.\n• Skin temperature change: sleep wearing a watch that measures skin temperature during sleep. It is calculated once you have nights recorded at least two days apart.\n• HRV and respiratory rate are not provided by Samsung Health, so they are left out.\nIf there is nothing in the last 7 days, the most recent single day is used.'**
  String get hcsAHelpConditionsAndroid;

  /// No description provided for @hcsBSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Last night compared with your usual'**
  String get hcsBSubtitle;

  /// No description provided for @hcsBNormalDescription.
  ///
  /// In en, this message translates to:
  /// **'Similar to your usual.'**
  String get hcsBNormalDescription;

  /// No description provided for @hcsBCautionDescription.
  ///
  /// In en, this message translates to:
  /// **'A little different from your usual.'**
  String get hcsBCautionDescription;

  /// No description provided for @hcsBAlertDescription.
  ///
  /// In en, this message translates to:
  /// **'Very different from your usual. Check how you feel.'**
  String get hcsBAlertDescription;

  /// No description provided for @hcsBLearning.
  ///
  /// In en, this message translates to:
  /// **'Learning your baseline ({nights}/{required} nights)'**
  String hcsBLearning(int nights, int required);

  /// No description provided for @hcsBTooFewVariables.
  ///
  /// In en, this message translates to:
  /// **'Not enough metrics were measured last night.'**
  String get hcsBTooFewVariables;

  /// No description provided for @hcsBNoLastNight.
  ///
  /// In en, this message translates to:
  /// **'No data from last night.'**
  String get hcsBNoLastNight;

  /// No description provided for @hcsBHelpMeaning.
  ///
  /// In en, this message translates to:
  /// **'Compares last night’s sleep-time vitals (HRV, heart rate, respiratory rate, SpO2, wrist temperature) with your own recent baseline to spot unusual changes.'**
  String get hcsBHelpMeaning;

  /// No description provided for @hcsBHelpBaselineTitle.
  ///
  /// In en, this message translates to:
  /// **'Baseline'**
  String get hcsBHelpBaselineTitle;

  /// No description provided for @hcsBHelpBaseline.
  ///
  /// In en, this message translates to:
  /// **'Your baseline is built from the 28 nights before the last 2 days. One valid night per metric is enough to start; results get more reliable as more nights are recorded.'**
  String get hcsBHelpBaseline;

  /// No description provided for @hcsBHelpLevelsTitle.
  ///
  /// In en, this message translates to:
  /// **'Levels'**
  String get hcsBHelpLevelsTitle;

  /// No description provided for @hcsBHelpLevels.
  ///
  /// In en, this message translates to:
  /// **'Normal, Caution or Alert, based on how unusual last night was compared with your own past nights. Alert requires 2 unusual nights in a row.'**
  String get hcsBHelpLevels;

  /// No description provided for @hcsBHelpIndexTitle.
  ///
  /// In en, this message translates to:
  /// **'Deviation index'**
  String get hcsBHelpIndexTitle;

  /// No description provided for @hcsBHelpIndex.
  ///
  /// In en, this message translates to:
  /// **'0–100. Higher means closer to your usual. It is a personal measure and not meant for comparing with others.'**
  String get hcsBHelpIndex;

  /// No description provided for @hcsBHelpGuideTitle.
  ///
  /// In en, this message translates to:
  /// **'Measurement guide'**
  String get hcsBHelpGuideTitle;

  /// No description provided for @hcsBHelpGuide.
  ///
  /// In en, this message translates to:
  /// **'HCS-B compares what is recorded while you sleep with your usual nights. Set up the following and it is recorded automatically.\n• Turn on a sleep schedule and Sleep tracking in Health > Sleep, and sleep at least 3 hours wearing your watch. (overnight heart rate, HRV, respiratory rate, wrist temperature)\n• Turn on background measurements in Watch Settings > Blood Oxygen. (overnight SpO2)\n• It is calculated once you have last night\'s record and one from at least two days earlier. Wearing your watch every night makes the result more reliable.'**
  String get hcsBHelpGuide;

  /// No description provided for @hcsBHelpGuideAndroid.
  ///
  /// In en, this message translates to:
  /// **'HCS-B compares what is recorded while you sleep with your usual nights. Set up the following and it is recorded automatically.\n• Sleep at least 3 hours wearing your watch. (overnight heart rate, skin temperature)\n• Turn on measurement during sleep in Watch Settings > Blood Oxygen. (overnight SpO2)\n• HRV and respiratory rate are not provided by Samsung Health, so the remaining metrics are compared.\n• It is calculated once you have last night\'s record and one from at least two days earlier. Wearing your watch every night makes the result more reliable.'**
  String get hcsBHelpGuideAndroid;

  /// No description provided for @hcsBIndexLabel.
  ///
  /// In en, this message translates to:
  /// **'Deviation index'**
  String get hcsBIndexLabel;

  /// No description provided for @hcsBMainFactors.
  ///
  /// In en, this message translates to:
  /// **'Main factors: {factors}'**
  String hcsBMainFactors(String factors);

  /// No description provided for @hcsBUsual.
  ///
  /// In en, this message translates to:
  /// **'(usual {value})'**
  String hcsBUsual(String value);

  /// No description provided for @hcsDisclaimerNotMedical.
  ///
  /// In en, this message translates to:
  /// **'HCS is not a medical device and does not diagnose disease.'**
  String get hcsDisclaimerNotMedical;

  /// No description provided for @hcsDisclaimerHcsB.
  ///
  /// In en, this message translates to:
  /// **'An HCS-B alert means “different from your usual”; causes vary, including lack of sleep, alcohol, exercise or stress.'**
  String get hcsDisclaimerHcsB;

  /// No description provided for @hcsDisclaimerSymptoms.
  ///
  /// In en, this message translates to:
  /// **'If you have symptoms such as chest pain or shortness of breath, contact a medical facility regardless of your score.'**
  String get hcsDisclaimerSymptoms;

  /// No description provided for @scoreHelpHcsA.
  ///
  /// In en, this message translates to:
  /// **'Your heart health compared with people of the same sex and age group (0–100).'**
  String get scoreHelpHcsA;

  /// No description provided for @scoreHelpHcsB.
  ///
  /// In en, this message translates to:
  /// **'Whether last night was different from your usual, based on your own 28-day baseline.'**
  String get scoreHelpHcsB;

  /// No description provided for @scoreHelpDisclaimerTitle.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get scoreHelpDisclaimerTitle;

  /// No description provided for @hcsBIndexMonthly.
  ///
  /// In en, this message translates to:
  /// **'HCS-B deviation index'**
  String get hcsBIndexMonthly;

  /// No description provided for @hcsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the Heart Centric Score'**
  String get hcsLoadFailed;

  /// No description provided for @hcsLoadFailedShort.
  ///
  /// In en, this message translates to:
  /// **'Failed to load'**
  String get hcsLoadFailedShort;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @skinTemperature.
  ///
  /// In en, this message translates to:
  /// **'Skin temperature'**
  String get skinTemperature;

  /// No description provided for @ageRange.
  ///
  /// In en, this message translates to:
  /// **'{from}–{to}'**
  String ageRange(int from, int to);

  /// No description provided for @ageOrOlder.
  ///
  /// In en, this message translates to:
  /// **'{age}+'**
  String ageOrOlder(int age);

  /// No description provided for @ecgHelpWhatIos.
  ///
  /// In en, this message translates to:
  /// **'Record an ECG with the ECG app on your Apple Watch, then tap “Fetch ECG” to bring it in from the Health app. It records your heart\'s electrical activity to screen for irregular rhythms such as atrial fibrillation.'**
  String get ecgHelpWhatIos;

  /// No description provided for @ecgHelpVitalsTitleIos.
  ///
  /// In en, this message translates to:
  /// **'Vital signs from the Health app'**
  String get ecgHelpVitalsTitleIos;

  /// No description provided for @ecgHelpVitalsIos.
  ///
  /// In en, this message translates to:
  /// **'SpO2, heart rate and wrist temperature are read from the Health app (Apple Watch), separately from ECG recordings.'**
  String get ecgHelpVitalsIos;

  /// No description provided for @ecgEmptyBodyIos.
  ///
  /// In en, this message translates to:
  /// **'Record an ECG on your Apple Watch and fetch it to see a detailed analysis'**
  String get ecgEmptyBodyIos;

  /// No description provided for @developerOptions.
  ///
  /// In en, this message translates to:
  /// **'Developer options'**
  String get developerOptions;

  /// No description provided for @hcsDemoData.
  ///
  /// In en, this message translates to:
  /// **'Heart Centric Score demo'**
  String get hcsDemoData;

  /// No description provided for @hcsDemoHint.
  ///
  /// In en, this message translates to:
  /// **'Shows the Heart Centric Score screens with generated sample data instead of your Health app data.'**
  String get hcsDemoHint;

  /// No description provided for @hcsDemoOff.
  ///
  /// In en, this message translates to:
  /// **'Off (real data)'**
  String get hcsDemoOff;

  /// No description provided for @hcsDemoNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get hcsDemoNormal;

  /// No description provided for @hcsDemoCaution.
  ///
  /// In en, this message translates to:
  /// **'Caution (1 unusual night)'**
  String get hcsDemoCaution;

  /// No description provided for @hcsDemoAlert.
  ///
  /// In en, this message translates to:
  /// **'Alert (2 unusual nights in a row)'**
  String get hcsDemoAlert;

  /// No description provided for @hcsDemoLearning.
  ///
  /// In en, this message translates to:
  /// **'Learning baseline'**
  String get hcsDemoLearning;

  /// No description provided for @hcsDemoBadge.
  ///
  /// In en, this message translates to:
  /// **'Demo'**
  String get hcsDemoBadge;

  /// No description provided for @hcsDemoBanner.
  ///
  /// In en, this message translates to:
  /// **'Showing demo data, not your real measurements.'**
  String get hcsDemoBanner;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en', 'ko'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {


  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en': return AppLocalizationsEn();
    case 'ko': return AppLocalizationsKo();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.'
  );
}
