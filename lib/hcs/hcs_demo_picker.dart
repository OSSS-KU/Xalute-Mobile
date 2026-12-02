import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/l10n.dart';
import 'hcs_demo_data.dart';
import 'hcs_service.dart';

String hcsDemoLabel(AppLocalizations l10n, HcsDemoScenario? s) {
  switch (s) {
    case null:                     return l10n.hcsDemoOff;
    case HcsDemoScenario.normal:   return l10n.hcsDemoNormal;
    case HcsDemoScenario.caution:  return l10n.hcsDemoCaution;
    case HcsDemoScenario.alert:    return l10n.hcsDemoAlert;
    case HcsDemoScenario.learning: return l10n.hcsDemoLearning;
  }
}

/// HCS 화면을 실제 HealthKit 데이터 대신 예시 데이터로 보여줄 시나리오를 고른다.
/// 점수 상세 화면과 설정 화면에서 공용으로 사용한다.
Future<void> showHcsDemoPicker(BuildContext context) async {
  final hcs = context.read<HcsService>();
  final l10n = context.l10n;
  final current = hcs.demoScenario;
  final options = <HcsDemoScenario?>[null, ...HcsDemoScenario.values];
  // 다이얼로그 바깥을 눌러 닫으면 null이므로 선택 결과는 인덱스로 받는다
  final picked = await showDialog<int>(
    context: context,
    builder: (ctx) => SimpleDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      title: Text(l10n.hcsDemoData),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
          child: Text(l10n.hcsDemoHint,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
        ),
        for (var i = 0; i < options.length; i++)
          SimpleDialogOption(
            onPressed: () => Navigator.pop(ctx, i),
            child: Row(
              children: [
                Expanded(child: Text(hcsDemoLabel(l10n, options[i]))),
                if (options[i] == current)
                  const Icon(Icons.check, size: 18, color: Color(0xFFFB755B)),
              ],
            ),
          ),
      ],
    ),
  );
  if (picked == null) return;
  final scenario = options[picked];
  if (scenario != current) await hcs.setDemoScenario(scenario);
}
