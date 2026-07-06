import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'vital_signs_page.dart';
import 'vital_signs_service.dart';

// TabController는 하위 호환성을 위해 유지
class TabController extends ChangeNotifier {
  int _index = 0;
  int get index => _index;
  void jumpTo(int index) {
    if (_index == index) return;
    _index = index;
    notifyListeners();
  }
}

class MainTabPage extends StatefulWidget {
  const MainTabPage({super.key});

  @override
  State<MainTabPage> createState() => _MainTabPageState();
}

class _MainTabPageState extends State<MainTabPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<VitalSignsService>(context, listen: false)
          .fetchVitalSigns()
          .catchError((e) {
        if (e is! PlatformException || e.code != 'NO_DATA') {
          debugPrint('⚠️ 바이탈 사인 조회 실패: $e');
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return const VitalSignsPage();
  }
}