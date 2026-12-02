import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'ecg_data_service.dart';
import '../l10n/l10n.dart';

class EcgDetailPage extends StatefulWidget {
  final String txtPath;
  final String jsonPath;
  final DateTime timestamp;
  final String result;
  final String deviceType;

  const EcgDetailPage({
    super.key,
    required this.txtPath,
    required this.jsonPath,
    required this.timestamp,
    required this.result,
    required this.deviceType,
  });

  @override
  State<EcgDetailPage> createState() => _EcgDetailPageState();
}

class _EcgDetailPageState extends State<EcgDetailPage> {
  int selectedLead = 0;
  List<List<FlSpot>> leadData = List.generate(12, (_) => []);
  List<int> rPeaks = [];
  List<double> distances = [];
  bool isLoading = true;
  double zoomScale = 1.0;
  final ScrollController _scrollController = ScrollController();
  final TransformationController _transformationController = TransformationController();
  List<String> highProbabilityDiagnoses = [];

  static const _leadLabels = [
    'I', 'II', 'III', 'aVR', 'aVL', 'aVF',
    'V1', 'V2', 'V3', 'V4', 'V5', 'V6',
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _transformationController.dispose();
    super.dispose();
  }

  String sanitizeJson(String jsonString) {
    return jsonString
        .replaceAll(RegExp(r'\bNaN\b'), 'null')
        .replaceAll(RegExp(r'\bInfinity\b'), 'null')
        .replaceAll(RegExp(r'-Infinity\b'), 'null');
  }

  Future<Map<String, dynamic>> _postToEcgFounder(List<List<double>> rawData, int samplingRate) async {
    List<String> highProbabilityDiagnoses = [];
    List<List<FlSpot>> reconstructedLeads = List.generate(12, (_) => []);

    try {
      final url = Uri.parse('http://35.216.60.242:9102/ecg_founder/single_ecg');

      final body = jsonEncode({
        'sampling_rate': samplingRate,
        'data': rawData,
      });

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: body,
      ).timeout(const Duration(seconds: 60));

      if (response.statusCode == 200) {
        final cleanedBody = sanitizeJson(response.body);
        final result = jsonDecode(cleanedBody);

        if (result['m_ecg_net_results'] != null && result['m_ecg_net_results'] is List) {
          final leads = result['m_ecg_net_results'] as List;
          for (int i = 0; i < leads.length && i < 12; i++) {
            final samples = leads[i] as List;
            reconstructedLeads[i] = List.generate(
              samples.length,
              (j) => FlSpot(j * (10.0 / 512.0), (samples[j] as num).toDouble()),
            );
          }
        }

        if (result['ecg_founder_results'] != null && result['ecg_founder_results'] is List) {
          final diagnosisResults = result['ecg_founder_results'] as List;
          for (var item in diagnosisResults) {
            if (item is Map<String, dynamic>) {
              final probability = item['probability'];
              final diagnosis = item['diagnosis'];
              if (probability != null && diagnosis != null) {
                final prob = (probability is num) ? probability.toDouble() : double.tryParse(probability.toString());
                const _targetDiseases = {'AMI', 'IMI', 'LMI'};
                if (prob != null && prob >= 0.7 && _targetDiseases.contains(diagnosis.toString())) {
                  highProbabilityDiagnoses.add(diagnosis.toString());
                }
              }
            }
          }
        }
      } else {
        debugPrint('❌ ECG Founder API Error: ${response.statusCode}');
      }
    } catch (e, stackTrace) {
      debugPrint('❌ ECG Founder Post Error: $e');
      debugPrint('StackTrace: $stackTrace');
    }

    return {
      'diagnoses': highProbabilityDiagnoses,
      'leads': reconstructedLeads,
    };
  }

  Future<void> _loadData() async {
    try {
      final txtFile = File(widget.txtPath);
      if (txtFile.existsSync()) {
        final txtContent = await txtFile.readAsString();
        final rawRecords = txtContent.trim().split(') (');
        List<FlSpot> txtSpots = [];
        List<List<double>> rawData = [];

        for (final record in rawRecords) {
          final clean = record.replaceAll('(', '').replaceAll(')', '');
          final parts = clean.split(',');
          if (parts.length == 2) {
            final y = double.tryParse(parts[0].trim());
            final x = double.tryParse(parts[1].trim());
            if (x != null && y != null) {
              txtSpots.add(FlSpot(x, y));
              rawData.add([y, x]);
            }
          }
        }
        txtSpots.sort((a, b) => a.x.compareTo(b.x));
        final baseX = txtSpots.isNotEmpty ? txtSpots.first.x : 0;
        leadData[0] = txtSpots.map((s) => FlSpot(s.x - baseX, s.y)).toList();

        final ecgResult = await _postToEcgFounder(rawData, 512);

        if (mounted) {
          final diagnoses = ecgResult['diagnoses'] as List<String>;
          setState(() {
            highProbabilityDiagnoses = diagnoses;
            final reconstructed = ecgResult['leads'] as List<List<FlSpot>>;
            for (int i = 1; i < 12; i++) {
              if (reconstructed[i].isNotEmpty) {
                leadData[i] = reconstructed[i];
              }
            }
          });
          final diagnosisResult = diagnoses.isEmpty ? EcgResult.normal : EcgResult.abnormal;
          if (widget.txtPath.isNotEmpty) {
            Provider.of<EcgDataService>(context, listen: false)
                .updateDiagnosisResult(widget.txtPath, diagnosisResult);
          }
        }
      }

      if (widget.jsonPath.isNotEmpty && File(widget.jsonPath).existsSync()) {
        final jsonStr = await File(widget.jsonPath).readAsString();
        final cleanedJsonStr = sanitizeJson(jsonStr);
        final jsonData = jsonDecode(cleanedJsonStr);

        var targetData = jsonData['result'] ?? jsonData;

        if (targetData is Map<String, dynamic>) {
          distances = List<double>.from(targetData['distance_from_median'] ?? [])
              .map((e) => (e as num).toDouble())
              .toList();
          rPeaks = List<int>.from(targetData['r_peaks'] ?? []);
        }
      }
    } catch (e) {
      debugPrint('❌ Load error: $e');
    }

    if (mounted) setState(() => isLoading = false);
  }

  // ── Lead selector ────────────────────────────────────────────────────

  Widget _buildLeadSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 10),
          child: Text(
            context.l10n.selectLead,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade500,
              letterSpacing: 0.3,
            ),
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(_leadLabels.length, (i) {
            final selected = selectedLead == i;
            final hasData = leadData[i].isNotEmpty;
            return GestureDetector(
              onTap: () => setState(() {
                selectedLead = i;
                zoomScale = 1.0;
              }),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 56,
                height: 36,
                decoration: BoxDecoration(
                  color: selected
                      ? const Color(0xFFFB755B)
                      : hasData
                          ? Colors.white
                          : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: selected
                        ? const Color(0xFFFB755B)
                        : hasData
                            ? Colors.grey.shade300
                            : Colors.grey.shade200,
                  ),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: const Color(0xFFFB755B).withValues(alpha: 0.3),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : [],
                ),
                alignment: Alignment.center,
                child: Text(
                  _leadLabels[i],
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: selected
                        ? Colors.white
                        : hasData
                            ? Colors.black87
                            : Colors.grey.shade400,
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  // ── Chart (logic unchanged) ──────────────────────────────────────────

  double baseScale = 1.0;

  Widget _buildChart() {
    final spots = leadData[selectedLead];
    final isFirstSignal = selectedLead == 0;

    if (spots.isEmpty) {
      return Container(
        height: 200,
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.monitor_heart_outlined,
                size: 36, color: Colors.grey.shade300),
            const SizedBox(height: 8),
            Text(
              context.l10n.noDataForLead,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade400),
            ),
          ],
        ),
      );
    }

    final adjustedSpots = isFirstSignal
        ? spots.where((s) => s.x >= 5.0).toList()
        : spots;

    final double minX = isFirstSignal ? 5.0 : adjustedSpots.first.x;
    final double maxX = isFirstSignal ? 30.0 : adjustedSpots.last.x;

    final List<double> yValues = spots.map((e) => e.y).toList()..sort();
    final double q1 = yValues[(yValues.length * 0.25).toInt()];
    final double q2 = yValues[(yValues.length * 0.5).toInt()];
    final double q3 = yValues[(yValues.length * 0.75).toInt()];
    final double iqr = q3 - q1;
    const double k = 7.0;
    final double yMin = q2 - (iqr * k);
    final double yMax = q2 + (iqr * k);

    final chartWidth = (maxX - minX) * 50 * zoomScale;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onScaleStart: (_) => baseScale = zoomScale,
      onScaleUpdate: (details) {
        setState(() {
          final newScale = baseScale * (1 + (details.scale - 1) * 10);
          zoomScale = newScale.clamp(1.0, 4.0);
        });
      },
      child: Container(
        height: 220,
        color: Colors.transparent,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const ClampingScrollPhysics(),
          child: SizedBox(
            width: chartWidth,
            height: 220,
            child: LineChart(
              LineChartData(
                minX: minX,
                maxX: maxX,
                minY: yMin,
                maxY: yMax,
                clipData: FlClipData.all(),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: true,
                  drawHorizontalLine: true,
                  verticalInterval: 1,
                  horizontalInterval:
                      ((yMax - yMin) / 5).clamp(0.1, double.infinity),
                  getDrawingVerticalLine: (_) => FlLine(
                    color: Colors.grey.shade200,
                    strokeWidth: 0.5,
                  ),
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: Colors.grey.shade200,
                    strokeWidth: 0.5,
                  ),
                ),
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      reservedSize: 22,
                      getTitlesWidget: (value, meta) {
                        final displayValue = isFirstSignal
                            ? (value - 5.0).round()
                            : value.round();
                        if ((value - value.round()).abs() < 0.05 &&
                            displayValue >= 0) {
                          return Text('${displayValue}s',
                              style: TextStyle(
                                  fontSize: 9, color: Colors.grey.shade400));
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ),
                  leftTitles:
                      AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles:
                      AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles:
                      AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                lineTouchData: LineTouchData(enabled: false),
                rangeAnnotations: isFirstSignal
                    ? RangeAnnotations(
                        verticalRangeAnnotations:
                            List.generate(distances.length ~/ 2, (i) {
                          if (distances[i] < 0.31) return null;
                          if (rPeaks.length <= i * 2 + 1 ||
                              rPeaks[i * 2 + 1] >= spots.length) return null;
                          final x1 = spots[rPeaks[i * 2]].x;
                          final x2 = spots[rPeaks[i * 2 + 1]].x;
                          if (x2 < 5.0) return null;
                          return VerticalRangeAnnotation(
                            x1: x1,
                            x2: x2,
                            color: const Color(0x33FB755B),
                          );
                        })
                                .whereType<VerticalRangeAnnotation>()
                                .toList(),
                      )
                    : const RangeAnnotations(),
                lineBarsData: [
                  if (isFirstSignal)
                    ...List.generate(distances.length ~/ 2, (i) {
                      final x1 = rPeaks[i * 2];
                      final x2 = rPeaks[i * 2 + 1];
                      if (x2 >= spots.length) return null;
                      final rangeSpots = spots
                          .where((e) =>
                              e.x >= spots[x1].x && e.x <= spots[x2].x)
                          .map((e) => FlSpot(e.x * zoomScale, e.y))
                          .toList();
                      return LineChartBarData(
                        spots: rangeSpots,
                        isCurved: false,
                        barWidth: 0,
                        color: Colors.transparent,
                        dotData: FlDotData(show: false),
                      );
                    }).whereType<LineChartBarData>(),
                  LineChartBarData(
                    spots: adjustedSpots,
                    isCurved: false,
                    barWidth: 1.5,
                    color: const Color(0xFFFB755B),
                    dotData: FlDotData(show: false),
                  ),
                  if (isFirstSignal)
                    LineChartBarData(
                      spots: rPeaks
                          .where((idx) =>
                              idx < spots.length && spots[idx].x >= 5.0)
                          .map((idx) => FlSpot(spots[idx].x, spots[idx].y))
                          .toList(),
                      isCurved: false,
                      color: Colors.transparent,
                      dotData: FlDotData(
                        show: true,
                        getDotPainter: (_, __, ___, ____) =>
                            FlDotCirclePainter(
                          radius: 2.5,
                          strokeWidth: 1.5,
                          color: const Color(0xFFF9FAFE),
                          strokeColor: const Color(0xFFFB755B),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── Build ────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final isAbnormal = widget.result == EcgResult.abnormal ||
        highProbabilityDiagnoses.isNotEmpty;
    final resultColor =
        isAbnormal ? const Color(0xFFFB755B) : const Color(0xFF34C759);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: Text(
          context.l10n.ecgAnalysis,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
        ),
        actions: [
          if (!isLoading)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: resultColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isAbnormal ? Icons.warning_amber_rounded : Icons.check_circle_outline,
                        size: 13,
                        color: resultColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isAbnormal ? 'Abnormal' : 'Normal',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: resultColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFFFB755B)))
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Info card ──────────────────────────────────────
                  _InfoCard(
                    timestamp: widget.timestamp,
                    deviceType: widget.deviceType,
                    diagnoses: highProbabilityDiagnoses,
                    resultColor: resultColor,
                    isAbnormal: isAbnormal,
                  ),
                  const SizedBox(height: 16),

                  // ── Chart card ─────────────────────────────────────
                  Container(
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
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFB755B)
                                    .withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                context.l10n.leadLabel(_leadLabels[selectedLead]),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFFB755B),
                                ),
                              ),
                            ),
                            const Spacer(),
                            Icon(Icons.pinch_outlined,
                                size: 14, color: Colors.grey.shade400),
                            const SizedBox(width: 4),
                            Text(
                              context.l10n.pinchToZoom,
                              style: TextStyle(
                                  fontSize: 11, color: Colors.grey.shade400),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _buildChart(),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // ── Lead selector ──────────────────────────────────
                  Container(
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
                    padding: const EdgeInsets.all(16),
                    child: _buildLeadSelector(),
                  ),
                ],
              ),
            ),
    );
  }
}

// ── Info card ────────────────────────────────────────────────────────────

class _InfoCard extends StatelessWidget {
  final DateTime timestamp;
  final String deviceType;
  final List<String> diagnoses;
  final Color resultColor;
  final bool isAbnormal;

  const _InfoCard({
    required this.timestamp,
    required this.deviceType,
    required this.diagnoses,
    required this.resultColor,
    required this.isAbnormal,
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
      child: Column(
        children: [
          // Result banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: BoxDecoration(
              color: resultColor.withValues(alpha: 0.08),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(
              children: [
                Icon(
                  isAbnormal
                      ? Icons.warning_amber_rounded
                      : Icons.favorite_rounded,
                  color: resultColor,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAbnormal
                          ? context.l10n.abnormalFindingSuspected
                          : context.l10n.normalRhythm,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: resultColor,
                      ),
                    ),
                    Text(
                      isAbnormal
                          ? context.l10n.aiDetectedIrregularity
                          : context.l10n.aiNoIrregularity,
                      style: TextStyle(
                          fontSize: 11, color: resultColor.withValues(alpha: 0.8)),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Metadata rows
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
            child: Column(
              children: [
                _InfoRow(
                  icon: Icons.calendar_today_outlined,
                  label: context.l10n.date,
                  value: DateFormat.yMMMd().add_Hm().format(timestamp),
                ),
                const _Divider(),
                _InfoRow(
                  icon: Icons.watch_outlined,
                  label: context.l10n.device,
                  value: deviceType,
                ),
                const _Divider(),
                _InfoRow(
                  icon: Icons.biotech_outlined,
                  label: context.l10n.findings,
                  value: diagnoses.isEmpty
                      ? context.l10n.noneDetected
                      : diagnoses.join(', '),
                  valueColor: diagnoses.isEmpty ? null : const Color(0xFFFB755B),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey.shade400),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(
              fontSize: 13, fontWeight: FontWeight.w500, color: Colors.black54),
        ),
        const Spacer(),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: valueColor ?? Colors.black87,
            ),
          ),
        ),
      ],
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Divider(height: 1, color: Colors.grey.shade100),
    );
  }
}
