import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'vital_signs_service.dart';
import 'samsung_health_service.dart';
import 'ecg_data_service.dart';
import 'ecg_preview_card.dart';
import 'ecg_page.dart';
import 'main_tab_page.dart' as tabs;
import 'setting_page.dart';
import '../l10n/l10n.dart';
import '../hcs/hcs_models.dart';
import '../hcs/hcs_service.dart';
import '../hcs/hcs_demo_picker.dart';

// ── 데모용 목업 ──────────────────────────────────────────────────────
// 데모 이미지를 위해 실제 데이터가 없을 때 건강/에너지/수면 점수를
// "말이 되는" 임의값으로 채운다. 운영 배포 시 false로 끄면 된다.
const bool _demoMockSamsung = false;
const _mockSamsungSummary = SamsungHealthSummary(
  energyScore: 78,
  sleepScore: 84,
  totalSleepMinutes: 462, // 7시간 42분
  deepSleepMinutes: 92,
  remSleepMinutes: 110,
  lightSleepMinutes: 240,
  awakeDuringMinutes: 20,
  sleepCycleCount: 5,
  physicalRecoveryScore: 95,
  mentalRecoveryScore: 90,
  sleepHR: 56,
);


// 현재 버전에서는 Health 점수만 노출하고 Energy/Sleep 점수 카드는 숨긴다.
// (점수 설명은 AppBar의 ? 버튼으로 대체)
const bool _showEnergyScore = false;
const bool _showSleepScore = false;

// 오늘 날짜의 최신 ECG 측정 항목 (없으면 null)
EcgEntry? _latestTodayEcg(EcgDataService s) {
  final list = s.entriesForDay(DateTime.now());
  if (list.isEmpty) return null;
  list.sort((a, b) => b.dateTime.compareTo(a.dateTime));
  return list.first;
}

class VitalSignsPage extends StatefulWidget {
  /// 탭 활성화 시 자동 갱신을 위해 주입 (선택)
  final tabs.TabController? controller;
  final int? tabIndex;

  const VitalSignsPage({super.key, this.controller, this.tabIndex});

  @override
  State<VitalSignsPage> createState() => _VitalSignsPageState();
}

class _VitalSignsPageState extends State<VitalSignsPage> {
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    widget.controller?.addListener(_onTabChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _refresh();
    });
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_onTabChanged);
    super.dispose();
  }

  void _onTabChanged() {
    if (widget.controller?.index == widget.tabIndex) {
      _refresh();
    }
  }

  // 일일 리포트 진입/탭 시 바이탈 + 삼성헬스를 조용히(다이얼로그 없이) 갱신
  Future<void> _refresh() async {
    if (_isLoading || !mounted) return;
    setState(() => _isLoading = true);
    try {
      await Future.wait([
        Provider.of<VitalSignsService>(context, listen: false)
            .fetchVitalSigns()
            .catchError((_) {}),
        if (Platform.isAndroid || Platform.isIOS)
          Provider.of<SamsungHealthService>(context, listen: false)
              .fetchSummary()
              .catchError((_) {}),
        Provider.of<HcsService>(context, listen: false).refresh(),
      ]);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<String> _getIdToken() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception('Login required');
    final token = await user.getIdToken();
    if (token == null) throw Exception('Failed to issue token');
    return token;
  }

  // 리포트 화면에서 ECG 측정 트리거 (Android: 워치 앱 실행 / iOS: HealthKit 조회)
  Future<void> _handleMeasure() async {
    if (Platform.isAndroid) {
      const platform = MethodChannel('com.example.xalute/watch');
      try {
        final bool isConnected =
            await platform.invokeMethod('isWatchConnected');
        if (!mounted) return;
        if (!isConnected) {
          showDialog(
            context: context,
            builder: (_) => AlertDialog(
              content: Text(context.l10n.watchCheckConnection),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(context.l10n.commonOk)),
              ],
            ),
          );
          return;
        }

        final ecg = Provider.of<EcgDataService>(context, listen: false);
        final name = ecg.userName;
        final birthDate = ecg.birthDate ?? '';
        final token = await _getIdToken();
        if (!mounted) return;

        showDialog(
          context: context,
          builder: (dctx) => AlertDialog(
            content: Text(context.l10n.watchMeasureEcgConfirm),
            actions: [
              TextButton(
                onPressed: () async {
                  Navigator.pop(dctx);
                  try {
                    await platform.invokeMethod('launchWatchApp', {
                      'name': name,
                      'birthDate': birthDate,
                      'token': token,
                    });
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(context.l10n.watchAppLaunched)));
                    }
                  } catch (e) {
                    debugPrint('Watch app launch failed: $e');
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(context.l10n.watchAppLaunchFailed('$e'))));
                    }
                  }
                },
                child: Text(context.l10n.commonOk),
              ),
              TextButton(
                  onPressed: () => Navigator.pop(dctx),
                  child: Text(context.l10n.commonCancel)),
            ],
          ),
        );
      } on PlatformException catch (e) {
        debugPrint('Platform error: ${e.message}');
      }
    } else {
      // iOS: HealthKit에서 ECG 조회
      setState(() => _isLoading = true);
      try {
        await Provider.of<EcgDataService>(context, listen: false).fetchEcgData();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(context.l10n.dataFetchFailed('$e'))));
        }
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: Text(
          context.l10n.dailyReportTitle,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: context.l10n.settingsTitle,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SettingPage()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.help_outline),
            tooltip: context.l10n.scoreHelpTitle,
            onPressed: () => _showScoreHelp(
              context,
              context.l10n.scoreHelpTitle,
              const Color(0xFF34C759),
              _scoreHelpEntries(context),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          Consumer<VitalSignsService>(
            builder: (context, service, _) {
              final todayEcg =
                  _latestTodayEcg(Provider.of<EcgDataService>(context));
              if (!Platform.isIOS && !service.hasData && todayEcg == null && !_demoMockSamsung) {
                return _EmptyState(
                  isLoading: _isLoading,
                  onMeasure: _handleMeasure,
                );
              }
              return _DataView(
                service: service,
                todayEcg: todayEcg,
                isLoading: _isLoading,
                onMeasure: _handleMeasure,
              );
            },
          ),
          if (_isLoading)
            AbsorbPointer(
              absorbing: true,
              child: Container(
                color: Colors.black54,
                alignment: Alignment.center,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(color: Color(0xFFFB755B)),
                    const SizedBox(height: 16),
                    Text(
                      context.l10n.dailyReportUpdating,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final bool isLoading;
  final VoidCallback onMeasure;

  const _EmptyState({required this.isLoading, required this.onMeasure});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.favorite_border, size: 72, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(
            context.l10n.vitalsEmptyTitle,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey.shade500,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            context.l10n.vitalsEmptyBody,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Colors.grey.shade400),
          ),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: _MeasureEcgButton(isLoading: isLoading, onMeasure: onMeasure),
          ),
        ],
      ),
    );
  }
}

/// Measure ECG 버튼 + 옆의 (?) 설명 버튼. Daily Report 하단에 인라인으로 붙는다.
class _MeasureEcgButton extends StatelessWidget {
  final bool isLoading;
  final VoidCallback onMeasure;

  const _MeasureEcgButton({required this.isLoading, required this.onMeasure});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: isLoading ? null : onMeasure,
            icon: const Icon(Icons.monitor_heart, color: Colors.white),
            label: Text(
              Platform.isIOS ? context.l10n.ecgFetch : context.l10n.ecgMeasure,
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFB755B),
              disabledBackgroundColor: const Color(0xFFFB755B).withValues(alpha: 0.5),
              padding: const EdgeInsets.symmetric(vertical: 14),
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 48,
          height: 48,
          child: OutlinedButton(
            onPressed: () => _showScoreHelp(
              context,
              context.l10n.ecgHelpTitle,
              const Color(0xFFFB755B),
              _ecgHelpEntries(context),
            ),
            style: OutlinedButton.styleFrom(
              shape: const CircleBorder(),
              side: const BorderSide(color: Color(0xFFFB755B)),
              foregroundColor: const Color(0xFFFB755B),
              padding: EdgeInsets.zero,
            ),
            child: const Icon(Icons.help_outline),
          ),
        ),
      ],
    );
  }
}

class _DataView extends StatelessWidget {
  final VitalSignsService service;
  final EcgEntry? todayEcg;
  final bool isLoading;
  final VoidCallback onMeasure;

  const _DataView({
    required this.service,
    this.todayEcg,
    required this.isLoading,
    required this.onMeasure,
  });

  @override
  Widget build(BuildContext context) {
    final timeStr = service.lastUpdated != null
        ? DateFormat('yyyy.MM.dd HH:mm').format(service.lastUpdated!)
        : '-';
    // Android: Samsung Health Data SDK / iOS: HealthKit 수면 요약
    final realSummary = (Platform.isAndroid || Platform.isIOS)
        ? Provider.of<SamsungHealthService>(context).summary
        : null;
    // 실제 요약이 있어도 에너지/수면 점수가 안 들어오는 경우가 있어
    // 비어 있는 점수만 목업값으로 채워서 UI에 표시한다(임시).
    SamsungHealthSummary? shSummary;
    if (realSummary != null) {
      shSummary = _demoMockSamsung
          ? realSummary.copyWith(
              energyScore: realSummary.energyScore ?? _mockSamsungSummary.energyScore,
              sleepScore: realSummary.sleepScore ?? _mockSamsungSummary.sleepScore,
              totalSleepMinutes: realSummary.totalSleepMinutes ?? _mockSamsungSummary.totalSleepMinutes,
              deepSleepMinutes: realSummary.deepSleepMinutes ?? _mockSamsungSummary.deepSleepMinutes,
              remSleepMinutes: realSummary.remSleepMinutes ?? _mockSamsungSummary.remSleepMinutes,
              lightSleepMinutes: realSummary.lightSleepMinutes ?? _mockSamsungSummary.lightSleepMinutes,
              awakeDuringMinutes: realSummary.awakeDuringMinutes ?? _mockSamsungSummary.awakeDuringMinutes,
              sleepCycleCount: realSummary.sleepCycleCount ?? _mockSamsungSummary.sleepCycleCount,
              sleepHR: realSummary.sleepHR ?? _mockSamsungSummary.sleepHR,
            )
          : realSummary;
    } else {
      shSummary = _demoMockSamsung ? _mockSamsungSummary : null;
    }

    final hcs = Provider.of<HcsService>(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        // ECG 미리보기 (plot + 의심 질환) — 최상단. 탭하면 ECG 리서치 페이지로.
        if (todayEcg != null) ...[
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const EcgResearchPage()),
            ),
            child: TodayEcgCard(entry: todayEcg!),
          ),
          const SizedBox(height: 14),
        ],

        Row(
          children: [
            const Icon(Icons.access_time, size: 14, color: Colors.grey),
            const SizedBox(width: 4),
            Text(
              context.l10n.lastMeasured(timeStr),
              style: const TextStyle(fontSize: 13, color: Colors.grey),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // 메인에는 심장 건강 점수(HCS-A/HCS-B)만 요약해서 보여주고,
        // 탭하면 세부 지표 페이지로 이동한다. (iOS HealthKit / Android Samsung Health)
        if (hcs.isSupported) ...[
          _HcsSummaryCard(
            hcs: hcs,
            onTap: () => _openHcsDetailPage(context),
          ),
          const SizedBox(height: 14),
        ],

        const SizedBox(height: 2),
        _MeasureEcgButton(isLoading: isLoading, onMeasure: onMeasure),
        const SizedBox(height: 10),
        // ECG 리서치(1-lead → 12-lead) + 과거 기록 진입
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const EcgResearchPage()),
          ),
          icon: const Icon(Icons.biotech),
          label: Text(context.l10n.ecgAnalysisAndRecords),
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFF5E5CE6),
            side: const BorderSide(color: Color(0xFF5E5CE6)),
            padding: const EdgeInsets.symmetric(vertical: 14),
            minimumSize: const Size.fromHeight(0),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14)),
          ),
        ),
      ],
    );
  }

}


// ─── 점수 상세 페이지 ─────────────────────────────────────────────────

void _openHcsDetailPage(BuildContext context) {
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (ctx) => Scaffold(
        backgroundColor: const Color(0xFFF8F9FA),
        appBar: AppBar(
          title: Text(ctx.l10n.heartCentricScore,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
          backgroundColor: Colors.white,
          foregroundColor: Colors.black87,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          actions: [
            // 데모 데이터 전환 (실제 데이터 없이 화면·판정을 확인하는 용도)
            IconButton(
              icon: const Icon(Icons.science_outlined),
              tooltip: ctx.l10n.hcsDemoData,
              onPressed: () => showHcsDemoPicker(ctx),
            ),
          ],
        ),
        // 아래로 당기면 HealthKit(또는 데모) 데이터를 다시 불러와 재계산한다
        body: RefreshIndicator(
          color: _hcsAccent,
          onRefresh: () => ctx.read<HcsService>().refresh(),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: const [_HcsDetail()],
          ),
        ),
      ),
    ),
  );
}

// ─── Heart Health Score (HCS-A / HCS-B) ──────────────────────────────

const _hcsAccent = Color(0xFFFB755B);

/// HCS-A 색상 (0–100 기준)
Color _hcsAColor(double score) {
  if (score >= 80) return const Color(0xFF34C759);
  if (score >= 60) return const Color(0xFF30B0C7);
  if (score >= 40) return const Color(0xFFFF9500);
  return const Color(0xFFFF3B30);
}

Color _hcsBLevelColor(HcsBLevel level) {
  switch (level) {
    case HcsBLevel.normal:           return const Color(0xFF34C759);
    case HcsBLevel.caution:          return const Color(0xFFFF9500);
    case HcsBLevel.alert:            return const Color(0xFFFF3B30);
    case HcsBLevel.insufficientData: return Colors.grey;
  }
}

String _hcsBLevelLabel(AppLocalizations l10n, HcsBLevel level) {
  switch (level) {
    case HcsBLevel.normal:           return l10n.hcsBNormal;
    case HcsBLevel.caution:          return l10n.hcsBCaution;
    case HcsBLevel.alert:            return l10n.hcsBAlert;
    case HcsBLevel.insufficientData: return l10n.hcsBInsufficient;
  }
}

String _hcsVarLabel(AppLocalizations l10n, String key) {
  switch (key) {
    case 'pulse':  return l10n.hcsRestingHeartRate;
    case 'spo2':   return l10n.hcsNightSpo2;
    case 'hrv':    return l10n.hcsNightHrv;
    case 'lnHRV':  return l10n.hcsNightHrv;
    case 'rr':     return l10n.hcsNightRespiratoryRate;
    case 'vo2max': return 'VO2 max';
    case 'bmi':    return 'BMI';
    case 'temp':   return l10n.hcsWristTempChange;
  }
  return key;
}

/// HCS-B의 pulse는 야간 심박이므로 HCS-A(안정시 심박)와 라벨을 구분한다.
String _hcsBVarLabel(AppLocalizations l10n, String key) {
  switch (key) {
    case 'pulse': return l10n.hcsNightHeartRate;
    case 'temp':  return l10n.hcsWristTemp;
  }
  return _hcsVarLabel(l10n, key);
}

/// 표시용 값 포맷. HRV는 SDNN(ms), 손목온도 변화는 |ΔT|.
String _hcsFormat(AppLocalizations l10n, String key, double v) {
  switch (key) {
    case 'pulse':  return '${v.round()} bpm';
    case 'spo2':   return '${v.toStringAsFixed(0)}%';
    case 'hrv':    return '${v.round()} ms';
    case 'lnHRV':  return '${exp(v).round()} ms';
    case 'rr':     return l10n.hcsPerMinute(v.toStringAsFixed(1));
    case 'vo2max': return '${v.toStringAsFixed(1)} ml/kg/min';
    case 'bmi':    return v.toStringAsFixed(1);
    case 'temp':   return '±${v.toStringAsFixed(2)}°C';
  }
  return v.toStringAsFixed(1);
}

String _hcsGroupLabel(AppLocalizations l10n, String group) {
  final parts = group.split('_');
  final age = parts[0] == 'young'
      ? l10n.ageRange(18, 39)
      : parts[0] == 'middle'
          ? l10n.ageRange(40, 64)
          : l10n.ageOrOlder(65);
  final sex = parts[1] == 'm' ? l10n.sexMale : l10n.sexFemale;
  return l10n.hcsAGroup(sex, age);
}

class _HcsSummaryCard extends StatelessWidget {
  final HcsService hcs;
  final VoidCallback onTap;

  const _HcsSummaryCard({required this.hcs, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final aScore = hcs.hcsA?.score;
    final b = hcs.hcsB;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _hcsAccent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.favorite, color: _hcsAccent, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      l10n.heartCentricScore,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600, color: Colors.black87),
                    ),
                  ),
                  if (hcs.isDemo) ...[
                    const SizedBox(width: 6),
                    const _HcsDemoBadge(),
                  ],
                ],
              ),
            ),
            if (hcs.isLoading && !hcs.hasResult)
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2, color: _hcsAccent),
              )
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text('HCS-A  ', style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                      Text(
                        aScore != null ? '${aScore.round()}' : '--',
                        style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: aScore != null ? _hcsAColor(aScore) : Colors.grey.shade400),
                      ),
                      const Text(' /100', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    ],
                  ),
                  if (b != null) ...[
                    const SizedBox(height: 4),
                    _HcsLevelPill(level: b.level),
                  ] else if (hcs.error != null) ...[
                    const SizedBox(height: 4),
                    Text(l10n.hcsLoadFailedShort,
                        style: const TextStyle(fontSize: 11, color: Color(0xFFFF3B30))),
                  ],
                ],
              ),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
          ],
        ),
      ),
    );
  }
}

class _HcsDemoBadge extends StatelessWidget {
  const _HcsDemoBadge();

  @override
  Widget build(BuildContext context) {
    const color = Color(0xFF5E5CE6);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(context.l10n.hcsDemoBadge,
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: color)),
    );
  }
}

class _HcsLevelPill extends StatelessWidget {
  final HcsBLevel level;
  const _HcsLevelPill({required this.level});

  @override
  Widget build(BuildContext context) {
    final color = _hcsBLevelColor(level);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        'HCS-B · ${_hcsBLevelLabel(context.l10n, level)}',
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }
}

/// 상세 페이지 본문. HcsService 갱신을 반영하도록 Consumer로 감싼다.
class _HcsDetail extends StatelessWidget {
  const _HcsDetail();

  @override
  Widget build(BuildContext context) {
    return Consumer<HcsService>(
      builder: (context, hcs, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (hcs.isLoading) ...[
              const LinearProgressIndicator(color: _hcsAccent, minHeight: 2),
              const SizedBox(height: 12),
            ],
            if (hcs.isDemo) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF5E5CE6).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.science_outlined, size: 16, color: Color(0xFF5E5CE6)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(context.l10n.hcsDemoBanner,
                          style: const TextStyle(fontSize: 12, color: Color(0xFF5E5CE6))),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            if (hcs.error != null) ...[
              _HcsErrorBox(message: hcs.error!, onRetry: hcs.refresh),
              const SizedBox(height: 14),
            ],
            _HcsACard(result: hcs.hcsA),
            const SizedBox(height: 14),
            _HcsBCard(result: hcs.hcsB),
            const SizedBox(height: 14),
            const _HcsDisclaimer(),
          ],
        );
      },
    );
  }
}

class _HcsErrorBox extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _HcsErrorBox({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    const red = Color(0xFFFF3B30);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      decoration: BoxDecoration(
        color: red.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: red, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.l10n.hcsLoadFailed,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: red)),
                Text(message, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
              ],
            ),
          ),
          TextButton(onPressed: onRetry, child: Text(context.l10n.retry)),
        ],
      ),
    );
  }
}

class _HcsACard extends StatelessWidget {
  final HcsAResult? result;

  const _HcsACard({required this.result});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final a = result;
    return _HealthCard(
      icon: Icons.groups,
      iconColor: _hcsAccent,
      title: 'HCS-A',
      subtitle: l10n.hcsASubtitle,
      help: [
        _HelpEntry(l10n.helpWhatItMeans, l10n.hcsAHelpMeaning),
        _HelpEntry(l10n.hcsAHelpItemsTitle, l10n.hcsAHelpItems),
        _HelpEntry(l10n.hcsAHelpCoverageTitle, l10n.hcsAHelpCoverage),
        _HelpEntry(l10n.hcsAHelpConditionsTitle,
            Platform.isAndroid ? l10n.hcsAHelpConditionsAndroid : l10n.hcsAHelpConditions),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (a == null)
            Text(l10n.hcsNotCalculated, style: TextStyle(fontSize: 13, color: Colors.grey.shade500))
          else if (a.reason != null)
            Text(
              a.reason == HcsAUnavailableReason.underage
                  ? l10n.hcsAUnderage
                  : Platform.isAndroid ? l10n.hcsANoProfileAndroid : l10n.hcsANoProfile,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            )
          else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  a.score != null ? '${a.score!.round()}' : '--',
                  style: TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w700,
                    height: 1.0,
                    color: a.score != null ? _hcsAColor(a.score!) : Colors.grey.shade400,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(' / ${a.maxScore.round()}',
                      style: const TextStyle(fontSize: 14, color: Colors.grey)),
                ),
                const Spacer(),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (a.group != null)
                      Text(_hcsGroupLabel(l10n, a.group!),
                          style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                    Text(l10n.hcsACoverage(a.available, a.total),
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  ],
                ),
              ],
            ),
            if (a.score == null) ...[
              const SizedBox(height: 8),
              Text(l10n.hcsANeedMoreItems(a.minItems),
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
            ],
            const SizedBox(height: 14),
            for (final item in a.items) _HcsAItemRow(item: item),
          ],
        ],
      ),
    );
  }
}

class _HcsAItemRow extends StatelessWidget {
  final HcsAItem item;
  const _HcsAItemRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final String status;
    Color statusColor = Colors.grey.shade500;
    switch (item.status) {
      case HcsAItemStatus.ok:
        status = '${item.score!.toStringAsFixed(1)} / 10';
        statusColor = _hcsAColor(item.score! * 10);
        break;
      case HcsAItemStatus.pending:
        status = l10n.hcsNoData;
        break;
      case HcsAItemStatus.noData:
        status = l10n.hcsNoData;
        break;
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(_hcsVarLabel(l10n, item.key),
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                ),
                if (item.weight > 0)
                  Text('  ${(item.weight * 100).round()}%',
                      style: TextStyle(fontSize: 10, color: Colors.grey.shade400)),
              ],
            ),
          ),
          if (item.value != null)
            Text(_hcsFormat(l10n, item.key, item.value!),
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
          const SizedBox(width: 12),
          SizedBox(
            width: 64,
            child: Text(status,
                textAlign: TextAlign.right,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: statusColor)),
          ),
        ],
      ),
    );
  }
}

class _HcsBCard extends StatelessWidget {
  final HcsBResult? result;
  const _HcsBCard({required this.result});

  String _levelDescription(AppLocalizations l10n, HcsBResult b) {
    switch (b.level) {
      case HcsBLevel.normal:  return l10n.hcsBNormalDescription;
      case HcsBLevel.caution: return l10n.hcsBCautionDescription;
      case HcsBLevel.alert:   return l10n.hcsBAlertDescription;
      case HcsBLevel.insufficientData:
        switch (b.reason) {
          case HcsBInsufficientReason.learningBaseline:
            return l10n.hcsBLearning(b.baselineNights, b.requiredBaselineNights);
          case HcsBInsufficientReason.tooFewVariables:
            return l10n.hcsBTooFewVariables;
          case HcsBInsufficientReason.noLastNight:
          case null:
            return l10n.hcsBNoLastNight;
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final b = result;
    final color = b == null ? Colors.grey : _hcsBLevelColor(b.level);
    final causes = b == null ? const <String>[] : b.mainContributors;
    return _HealthCard(
      icon: Icons.insights,
      iconColor: const Color(0xFF5E5CE6),
      title: 'HCS-B',
      subtitle: l10n.hcsBSubtitle,
      help: [
        _HelpEntry(l10n.helpWhatItMeans, l10n.hcsBHelpMeaning),
        _HelpEntry(l10n.hcsBHelpBaselineTitle, l10n.hcsBHelpBaseline),
        _HelpEntry(l10n.hcsBHelpLevelsTitle, l10n.hcsBHelpLevels),
        _HelpEntry(l10n.hcsBHelpIndexTitle, l10n.hcsBHelpIndex),
        _HelpEntry(l10n.hcsBHelpGuideTitle,
            Platform.isAndroid ? l10n.hcsBHelpGuideAndroid : l10n.hcsBHelpGuide),
      ],
      child: b == null
          ? Text(l10n.hcsNotCalculated, style: TextStyle(fontSize: 13, color: Colors.grey.shade500))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _HcsLevelPill(level: b.level),
                    const Spacer(),
                    if (b.index != null) ...[
                      Text(l10n.hcsBIndexLabel,
                          style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                      const SizedBox(width: 6),
                      Text('${b.index!.round()}',
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: color)),
                      const Text(' /100', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    ],
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(_levelDescription(l10n, b),
                      style: TextStyle(fontSize: 12, color: color)),
                ),
                if (b.level != HcsBLevel.normal && causes.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    l10n.hcsBMainFactors(causes.map((v) => _hcsBVarLabel(l10n, v)).join(', ')),
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ],
                if (b.availableVars.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  for (final v in b.availableVars)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(_hcsBVarLabel(l10n, v),
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                          ),
                          Text(
                            _hcsBFormat(l10n, v, b.tonight[v]!),
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            l10n.hcsBUsual(_hcsBFormat(l10n, v, b.baselineMedian[v]!)),
                            style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                          ),
                        ],
                      ),
                    ),
                ],
              ],
            ),
    );
  }

  String _hcsBFormat(AppLocalizations l10n, String v, double x) =>
      v == 'temp' ? '${x.toStringAsFixed(2)}°C' : _hcsFormat(l10n, v, x);
}

class _HcsDisclaimer extends StatelessWidget {
  const _HcsDisclaimer();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final line in [l10n.hcsDisclaimerNotMedical, l10n.hcsDisclaimerHcsB, l10n.hcsDisclaimerSymptoms])
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text('· $line', style: TextStyle(fontSize: 11, height: 1.4, color: Colors.grey.shade500)),
            ),
        ],
      ),
    );
  }
}

// ─── Energy Score Card ────────────────────────────────────────────────

class _EnergyScoreCard extends StatefulWidget {
  final SamsungHealthSummary summary;
  const _EnergyScoreCard({required this.summary});

  @override
  State<_EnergyScoreCard> createState() => _EnergyScoreCardState();
}

class _EnergyScoreCardState extends State<_EnergyScoreCard> {
  static const _accent = Color(0xFF5E9BF0);

  Color _scoreColor(double s) {
    if (s >= 80) return const Color(0xFF34C759);
    if (s >= 60) return const Color(0xFF5E9BF0);
    if (s >= 40) return const Color(0xFFFF9500);
    return const Color(0xFFFF3B30);
  }

  @override
  Widget build(BuildContext context) {
    final score = widget.summary.energyScore;
    final sleepHR = widget.summary.sleepHR;
    final totalSleep = widget.summary.totalSleepMinutes;

    return _HealthCard(
      icon: Icons.bolt,
      iconColor: _accent,
      title: context.l10n.energyScore,
      subtitle: 'Samsung Health',
      help: [
        _HelpEntry(context.l10n.helpWhatItMeans, context.l10n.energyHelpMeaning),
        _HelpEntry(context.l10n.activity, context.l10n.energyHelpActivity),
        _HelpEntry(context.l10n.sleep, context.l10n.energyHelpSleep),
        _HelpEntry(context.l10n.sleepHr, context.l10n.energyHelpSleepHr),
        _HelpEntry(context.l10n.sleepHrv, context.l10n.energyHelpSleepHrv),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // 큰 점수 원형
              _BigScoreCircle(
                score: score?.toInt(),
                maxScore: 100,
                color: score != null ? _scoreColor(score) : Colors.grey.shade300,
                label: context.l10n.today,
              ),
              const SizedBox(width: 20),
              // 서브 메트릭 목록 (실제 측정 value)
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SubMetricRow(
                      icon: Icons.directions_run,
                      label: context.l10n.activity,
                      value: context.l10n.yesterday,
                      color: const Color(0xFF34C759),
                    ),
                    _SubMetricRow(
                      icon: Icons.bedtime,
                      label: context.l10n.sleep,
                      value: totalSleep != null ? widget.summary.totalSleepStr(context.l10n) : '--',
                      color: const Color(0xFF5E9BF0),
                    ),
                    _SubMetricRow(
                      icon: Icons.waves,
                      label: context.l10n.sleepHrv,
                      value: '--',
                      color: const Color(0xFFFF9500),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // 수면 중 심박수 — optimal 구간 + 현재값 막대
          _MetricRangeBar(
            icon: Icons.favorite,
            label: context.l10n.sleepHr,
            color: const Color(0xFFFB755B),
            value: sleepHR,
            unit: ' bpm',
            min: 40,
            max: 100,
            optimalLow: 45,
            optimalHigh: 65,
          ),
        ],
      ),
    );
  }
}

// ─── Sleep Score Card ─────────────────────────────────────────────────

class _SleepScoreCard extends StatefulWidget {
  final SamsungHealthSummary summary;
  const _SleepScoreCard({required this.summary});

  @override
  State<_SleepScoreCard> createState() => _SleepScoreCardState();
}

class _SleepScoreCardState extends State<_SleepScoreCard> {
  static const _accent = Color(0xFF7B61FF);

  Color _scoreColor(int s) {
    if (s >= 80) return const Color(0xFF34C759);
    if (s >= 60) return const Color(0xFF7B61FF);
    if (s >= 40) return const Color(0xFFFF9500);
    return const Color(0xFFFF3B30);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.summary;
    final total = s.totalSleepMinutes ?? 0;
    final deep = s.deepSleepMinutes ?? 0;
    final rem = s.remSleepMinutes ?? 0;
    final light = s.lightSleepMinutes ?? 0;
    final awake = s.awakeDuringMinutes ?? 0;
    final deepPct = total > 0 ? deep / total * 100 : 0.0;
    final remPct = total > 0 ? rem / total * 100 : 0.0;

    return _HealthCard(
      icon: Icons.bedtime,
      iconColor: _accent,
      title: context.l10n.sleepScore,
      subtitle: Platform.isIOS ? 'Apple Health' : 'Samsung Health',
      help: [
        _HelpEntry(
          context.l10n.helpWhatItMeans,
          context.l10n.sleepHelpMeaning(
              Platform.isIOS ? 'Apple Health' : 'Samsung Health'),
        ),
        _HelpEntry(context.l10n.totalSleepTime, context.l10n.sleepHelpTotal),
        _HelpEntry(context.l10n.sleepCycles, context.l10n.sleepHelpCycles),
        _HelpEntry(context.l10n.awakeRestless, context.l10n.sleepHelpAwake),
        _HelpEntry(context.l10n.physicalRecoveryDeep, context.l10n.sleepHelpDeep),
        _HelpEntry(context.l10n.mentalRecoveryRem, context.l10n.sleepHelpRem),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _BigScoreCircle(
                score: s.sleepScore,
                maxScore: 100,
                color: s.sleepScore != null ? _scoreColor(s.sleepScore!) : Colors.grey.shade300,
                label: context.l10n.lastNight,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 수면 단계 시각화 바
                    if (total > 0) ...[
                      _SleepStageBar(
                        deep: deep, rem: rem, light: light, awake: awake,
                      ),
                      const SizedBox(height: 10),
                    ],
                    Text(
                      context.l10n.totalSleepValue(s.totalSleepStr(context.l10n)),
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.l10n.sleepStageSummary(deepPct.toStringAsFixed(0), remPct.toStringAsFixed(0), s.sleepCycleCount ?? 0),
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 5개 서브컴포넌트 — 실제 측정 value
          _SleepSubRow(
            label: context.l10n.totalSleepTime,
            value: s.totalSleepStr(context.l10n),
            color: const Color(0xFF5E9BF0),
          ),
          _SleepSubRow(
            label: context.l10n.sleepCycles,
            value: '${s.sleepCycleCount ?? 0}',
            color: _accent,
          ),
          _SleepSubRow(
            label: context.l10n.awakeRestless,
            value: context.l10n.minutesValue(awake),
            color: const Color(0xFFFF9500),
          ),
          const SizedBox(height: 4),
          // 회복 지표 — optimal 구간(권장 비율) + 현재값 막대
          _MetricRangeBar(
            icon: Icons.self_improvement,
            label: context.l10n.physicalRecoveryDeep,
            color: const Color(0xFF34C759),
            value: total > 0 ? deepPct : null,
            unit: '%',
            min: 0,
            max: 40,
            optimalLow: 15,
            optimalHigh: 25,
          ),
          _MetricRangeBar(
            icon: Icons.psychology,
            label: context.l10n.mentalRecoveryRem,
            color: const Color(0xFFFB755B),
            value: total > 0 ? remPct : null,
            unit: '%',
            min: 0,
            max: 40,
            optimalLow: 20,
            optimalHigh: 30,
          ),
        ],
      ),
    );
  }
}

// ─── 공통 서브 위젯들 ─────────────────────────────────────────────────

class _HealthCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Widget child;

  /// 헤더 우측 도움말(?) 버튼에서 보여줄 설명. null이면 버튼을 숨긴다.
  final List<_HelpEntry>? help;

  const _HealthCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.child,
    this.help,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w600, color: Colors.black87)),
                    Text(subtitle,
                        style: TextStyle(fontSize: 11, color: Colors.grey.shade400)),
                  ],
                ),
              ),
              if (help != null)
                _ScoreHelpButton(
                  title: title,
                  accentColor: iconColor,
                  entries: help!,
                ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

// ─── 점수 설명(도움말) ─────────────────────────────────────────────────

/// 도움말 모달에 표시할 한 항목(제목 + 설명).
class _HelpEntry {
  final String title;
  final String description;
  const _HelpEntry(this.title, this.description);
}

/// ECG 측정이 무엇을 하는지 설명(Daily Report·기록 화면 상단 도움말 공용).
List<_HelpEntry> _ecgHelpEntries(BuildContext context) => [
      // iOS는 Apple Watch ECG 앱으로 측정한 기록을 HealthKit에서 가져오고,
      // 바이탈도 ECG와 별개로 건강 앱에서 읽는다.
      _HelpEntry(context.l10n.ecgHelpWhatTitle,
          Platform.isIOS ? context.l10n.ecgHelpWhatIos : context.l10n.ecgHelpWhat),
      _HelpEntry(
          Platform.isIOS ? context.l10n.ecgHelpVitalsTitleIos : context.l10n.ecgHelpVitalsTitle,
          Platform.isIOS ? context.l10n.ecgHelpVitalsIos : context.l10n.ecgHelpVitals),
      _HelpEntry(context.l10n.ecgHelpReportTitle, context.l10n.ecgHelpReport),
      _HelpEntry(context.l10n.ecgHelpRecordsTitle, context.l10n.ecgHelpRecords),
    ];

/// Daily Report 상단 (?) 버튼에서 보여줄 점수 설명.
List<_HelpEntry> _scoreHelpEntries(BuildContext context) => [
      _HelpEntry('HCS-A', context.l10n.scoreHelpHcsA),
      _HelpEntry('HCS-B', context.l10n.scoreHelpHcsB),
      _HelpEntry(context.l10n.scoreHelpTipTitle, context.l10n.scoreHelpTip),
      _HelpEntry(context.l10n.scoreHelpDisclaimerTitle, context.l10n.hcsDisclaimerNotMedical),
    ];

/// 카드 헤더 우측의 (?) 버튼. 탭하면 점수 설명 바텀시트를 연다.
class _ScoreHelpButton extends StatelessWidget {
  final String title;
  final Color accentColor;
  final List<_HelpEntry> entries;

  const _ScoreHelpButton({
    required this.title,
    required this.accentColor,
    required this.entries,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(Icons.help_outline, size: 20, color: Colors.grey.shade400),
      tooltip: context.l10n.scoreHelpButtonTooltip,
      splashRadius: 20,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
      onPressed: () => _showScoreHelp(context, title, accentColor, entries),
    );
  }
}

void _showScoreHelp(
  BuildContext context,
  String title,
  Color accentColor,
  List<_HelpEntry> entries,
) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    isScrollControlled: true,
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Icon(Icons.help_outline, color: accentColor, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w700, color: Colors.black87),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final e in entries) ...[
                        Text(
                          e.title,
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: accentColor),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          e.description,
                          style: const TextStyle(
                              fontSize: 13, height: 1.45, color: Colors.black87),
                        ),
                        const SizedBox(height: 14),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _BigScoreCircle extends StatelessWidget {
  final int? score;
  final int maxScore;
  final Color color;
  final String label;

  const _BigScoreCircle({
    required this.score,
    required this.maxScore,
    required this.color,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final ratio = score != null ? score! / maxScore : 0.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              width: 72,
              height: 72,
              child: CircularProgressIndicator(
                value: ratio,
                strokeWidth: 6,
                backgroundColor: color.withValues(alpha: 0.12),
                valueColor: AlwaysStoppedAnimation<Color>(color),
                strokeCap: StrokeCap.round,
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  score != null ? '$score' : '--',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: color,
                    height: 1.0,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(label, style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
      ],
    );
  }
}

class _SubMetricRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String? note;
  final Color color;

  const _SubMetricRow({
    required this.icon,
    required this.label,
    required this.value,
    this.note,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        value,
                        textAlign: TextAlign.right,
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w600, color: color),
                      ),
                    ),
                  ],
                ),
                if (note != null)
                  Text(note!,
                      style: TextStyle(fontSize: 10, color: Colors.grey.shade400)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 수치 + 막대로 지표를 표시한다.
/// 회색 트랙 위에 초록색 optimal 구간을 겹치고, 현재값을 원형 마커로 찍는다.
class _MetricRangeBar extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final double? value;
  final String unit;
  final double min;
  final double max;
  final double optimalLow;
  final double optimalHigh;

  const _MetricRangeBar({
    required this.icon,
    required this.label,
    required this.color,
    required this.value,
    required this.unit,
    required this.min,
    required this.max,
    required this.optimalLow,
    required this.optimalHigh,
  });

  static const _okColor = Color(0xFF34C759);
  static const _warnColor = Color(0xFFFF9500);

  double _frac(double v) =>
      max > min ? ((v - min) / (max - min)).clamp(0.0, 1.0) : 0.0;

  String _fmt(double v) => v.toStringAsFixed(0);

  @override
  Widget build(BuildContext context) {
    final v = value;
    final inRange = v != null && v >= optimalLow && v <= optimalHigh;
    final valueColor = v == null ? Colors.grey : (inRange ? _okColor : _warnColor);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 6),
              Text(label,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
              const Spacer(),
              Text(
                v != null ? '${_fmt(v)}$unit' : '--',
                style: TextStyle(
                    fontSize: 13, fontWeight: FontWeight.w700, color: valueColor),
              ),
              if (v != null) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: valueColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    inRange ? context.l10n.rangeOptimal : context.l10n.rangeCheck,
                    style: TextStyle(
                        fontSize: 10, fontWeight: FontWeight.w600, color: valueColor),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, c) {
              final w = c.maxWidth;
              const barH = 8.0;
              const markerSize = 14.0;
              final optLeft = _frac(optimalLow) * w;
              final optRight = _frac(optimalHigh) * w;
              final markerLeft = v != null
                  ? (_frac(v) * w - markerSize / 2).clamp(0.0, w - markerSize)
                  : 0.0;
              return SizedBox(
                height: markerSize,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // 전체 트랙
                    Positioned(
                      left: 0,
                      right: 0,
                      top: (markerSize - barH) / 2,
                      child: Container(
                        height: barH,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    // optimal 구간
                    Positioned(
                      left: optLeft,
                      top: (markerSize - barH) / 2,
                      child: Container(
                        width: (optRight - optLeft).clamp(0.0, w),
                        height: barH,
                        decoration: BoxDecoration(
                          color: _okColor.withValues(alpha: 0.30),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    // 현재값 마커
                    if (v != null)
                      Positioned(
                        left: markerLeft,
                        top: 0,
                        child: Container(
                          width: markerSize,
                          height: markerSize,
                          decoration: BoxDecoration(
                            color: valueColor,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.15),
                                blurRadius: 3,
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('${_fmt(min)}$unit',
                  style: TextStyle(fontSize: 10, color: Colors.grey.shade400)),
              Text(context.l10n.rangeOptimalValue('${_fmt(optimalLow)}–${_fmt(optimalHigh)}$unit'),
                  style: const TextStyle(
                      fontSize: 10,
                      color: _okColor,
                      fontWeight: FontWeight.w600)),
              Text('${_fmt(max)}$unit',
                  style: TextStyle(fontSize: 10, color: Colors.grey.shade400)),
            ],
          ),
        ],
      ),
    );
  }
}

class _SleepSubRow extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SleepSubRow({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
          Text(value,
              style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }
}

class _SleepStageBar extends StatelessWidget {
  final int deep, rem, light, awake;

  const _SleepStageBar({
    required this.deep,
    required this.rem,
    required this.light,
    required this.awake,
  });

  @override
  Widget build(BuildContext context) {
    final total = (deep + rem + light + awake).toDouble();
    if (total == 0) return const SizedBox.shrink();

    Widget segment(int mins, Color color) => Expanded(
          flex: mins,
          child: Container(color: color, height: 8),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: Row(
            children: [
              if (deep > 0) segment(deep, const Color(0xFF3478F6)),
              if (rem > 0) segment(rem, const Color(0xFF7B61FF)),
              if (light > 0) segment(light, const Color(0xFF5AC8FA)),
              if (awake > 0) segment(awake, Colors.grey.shade300),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            _LegendDot(color: const Color(0xFF3478F6), label: context.l10n.sleepStageDeep),
            _LegendDot(color: const Color(0xFF7B61FF), label: context.l10n.sleepStageRem),
            _LegendDot(color: const Color(0xFF5AC8FA), label: context.l10n.sleepStageLight),
            _LegendDot(color: Colors.grey.shade300, label: context.l10n.sleepStageAwake),
          ],
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 6, height: 6, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 2),
          Text(label, style: TextStyle(fontSize: 10, color: Colors.grey.shade500)),
        ],
      ),
    );
  }
}
