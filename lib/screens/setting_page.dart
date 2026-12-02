import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'ecg_data_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:xalute/screens/api_client.dart';
import 'package:kpostal/kpostal.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:xalute/l10n/l10n.dart';
import 'package:xalute/hcs/hcs_demo_picker.dart';
import 'package:xalute/hcs/hcs_service.dart';

final api = ApiClient();


class SettingPage extends StatefulWidget {
  const SettingPage({super.key});

  @override
  State<SettingPage> createState() => _SettingPageState();
}

class PhoneNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue,
      TextEditingValue newValue) {
    String digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');

    String formatted = '';
    if (digits.length <= 3) {
      formatted = digits;
    } else if (digits.length <= 7) {
      formatted = '${digits.substring(0, 3)}-${digits.substring(3)}';
    } else if (digits.length <= 11) {
      formatted =
      '${digits.substring(0, 3)}-${digits.substring(3, 7)}-${digits.substring(7)}';
    } else {
      // 11자리 초과하면 잘라 버림
      digits = digits.substring(0, 11);
      formatted =
      '${digits.substring(0, 3)}-${digits.substring(3, 7)}-${digits.substring(7)}';
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}



//name, birthDate, phone, address
class _SettingPageState extends State<SettingPage> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _birthdayController = TextEditingController();
  final TextEditingController _phoneNumberController  = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _detailedAddressController = TextEditingController();

  final FocusNode _nameFocus = FocusNode();
  File? _profileImage;
  bool _hasChanges = false;
  String postCode = '';
  String roadAddress = '';
  String jibunAddress = '';
  String detailedAddress = '';

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _nameFocus.addListener(() {
      if (_nameFocus.hasFocus && _nameController.text.isEmpty) {
        _nameController.clear();
      }
    });
  }

  Future<void> _loadUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString('username') ?? '';
    final birthday = prefs.getString('birthDate') ?? '';
    final imagePath = prefs.getString('profileImagePath');
    final phoneNumber = prefs.getString('phoneNumber') ?? '';
    final address = prefs.getString('address') ?? '';
    final detail = prefs.getString('detailedAddress') ?? '';

    // Firebase User 정보
    final user = FirebaseAuth.instance.currentUser;
    String firebaseName = '';
    if (user != null) {
      for (final providerProfile in user.providerData) {
        if (providerProfile.providerId == 'google.com') {
          firebaseName = providerProfile.displayName ?? '';
        }
      }
    }

    setState(() {
      _nameController.text =  name.isNotEmpty ? name : firebaseName;
      _birthdayController.text = birthday;
      _phoneNumberController.text = phoneNumber;
      _addressController.text = address;
      _detailedAddressController.text = detail;

      roadAddress = address;
      detailedAddress = detail;
      if (imagePath != null) {
        _profileImage = File(imagePath);
      }
    });

    final ecgService = Provider.of<EcgDataService>(context, listen: false);
    ecgService.setUserName(_nameController.text);
    ecgService.setBirthDate(_birthdayController.text);
    ecgService.setPhoneNumber(_phoneNumberController.text);
    ecgService.setAddress(_addressController.text);
    ecgService.setDetailedAddress(_detailedAddressController.text);
  }

  Future<void> _saveUserData() async {
    // 1. 로딩 시작 (화면 터치 방지)
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(color: Color(0xFFFB755B)),
      ),
    );

    try {
      // 2. 인증 정보 및 서비스 준비
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("Login required.");
      final token = await user.getIdToken();
      final prefs = await SharedPreferences.getInstance();
      final ecgService = Provider.of<EcgDataService>(context, listen: false);

      // 3. 서버 전송용 데이터 구성 (보내주신 PATCH 명세 기준)
      final Map<String, dynamic> requestBody = {
        "uid": user.uid,
        "email": user.email,
        "name": _nameController.text,
        "phone": _phoneNumberController.text,
        "address": _addressController.text,
        "detail_address": _detailedAddressController.text,
        "userRole": "USER",
        "device": null,
        "onboarded": true, // 정보를 입력했으므로 true로 변경
      };

      // 4. 서버 API 호출 (PATCH /user)
      // URL은 본인의 서버 주소로 변경하세요 (예: http://10.0.2.2:3000/user)
      final url = Uri.parse('http://35.216.60.242:9101/user');
      final response = await http.patch(
        url,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode(requestBody),
      );

      // 5. 로딩 다이얼로그 닫기
      if (mounted) Navigator.of(context, rootNavigator: true).pop();

      if (response.statusCode == 200) {
        // 6. 서버 저장 성공 시 -> 로컬 데이터 업데이트
        await prefs.setString('username', _nameController.text);
        await prefs.setString('birthDate', _birthdayController.text);
        await prefs.setString('phoneNumber', _phoneNumberController.text);
        await prefs.setString('address', _addressController.text);
        await prefs.setString('detailedAddress', _detailedAddressController.text);

        // Provider 업데이트 (메인 화면 등 즉시 반영)
        ecgService.setUserName(_nameController.text);
        ecgService.setBirthDate(_birthdayController.text);
        ecgService.setPhoneNumber(_phoneNumberController.text);
        ecgService.setAddress(_addressController.text);
        ecgService.setDetailedAddress(_detailedAddressController.text);

        // 프로필 이미지 경로 저장
        if (_profileImage != null) {
          await prefs.setString('profileImagePath', _profileImage!.path);
          ecgService.setProfileImagePath(_profileImage!.path);
        }

        setState(() => _hasChanges = false);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.profileSaved)),
        );
      } else {
        throw Exception("Server error (status: ${response.statusCode})");
      }
    } catch (e) {
      // 에러 시 로딩 다이얼로그 닫기
      if (mounted && Navigator.canPop(context)) Navigator.of(context, rootNavigator: true).pop();

      debugPrint('Save error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.saveFailed('$e'))),
      );
    }
  }

  Future<void> _logout() async {
    // SharedPreferences 초기화 (로컬 사용자 데이터 삭제)
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    // Firebase 로그아웃
    await FirebaseAuth.instance.signOut();

    // 상태 초기화 (UI 반영)
    if (!mounted) return;
    setState(() {
      _nameController.clear();
      _birthdayController.clear();
      _phoneNumberController.clear();
      _addressController.clear();
      _detailedAddressController.clear();
      _profileImage = null;
      _hasChanges = false;
      postCode = '';
      roadAddress = '';
      jibunAddress = '';
      detailedAddress = '';
    });

    // EcgDataService 초기화
    final ecgService = Provider.of<EcgDataService>(context, listen: false);
    ecgService.setUserName('');
    ecgService.setBirthDate('');
    ecgService.setPhoneNumber('');
    ecgService.setAddress('');
    ecgService.setProfileImagePath(null);

    // 로그인 화면으로 이동 (이전 스택 전체 제거)
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
  }


// 2. 날짜 선택 함수 구현
  Future<void> _selectBirthday() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime(2000, 1, 1), // 초기 표시 날짜 (예: 2000년생)
      firstDate: DateTime(1900),          // 선택 가능한 가장 과거 날짜
      lastDate: DateTime.now(),           // 오늘 이후는 선택 불가
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFFFB755B), // 선택 바 및 버튼 색상
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _birthdayController.text = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }
  Future<void> _pickImage() async {
    showDialog(
      context: context,
      builder: (context) {
        return SimpleDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          title: Text(context.l10n.changeProfilePhoto),
          children: [
            SimpleDialogOption(
              child: Text(context.l10n.takePhoto),
              onPressed: () async {
                Navigator.pop(context, true);
                final pickedFile = await ImagePicker().pickImage(source: ImageSource.camera);
                if (pickedFile != null) {
                  setState(() {
                    _profileImage = File(pickedFile.path);
                    _hasChanges = true;
                  });
                }
              },
            ),
            SimpleDialogOption(
              child: Text(context.l10n.chooseFromGallery),
              onPressed: () async {
                Navigator.pop(context);
                final pickedFile = await ImagePicker().pickImage(source: ImageSource.gallery);
                if (pickedFile != null) {
                  setState(() {
                    _profileImage = File(pickedFile.path);
                    _hasChanges = true;
                  });
                }
              },
            ),
            SimpleDialogOption(
              child: Text(context.l10n.useDefaultPhoto),
              onPressed: () {
                Navigator.pop(context);
                setState(() {
                  _profileImage = null;
                  _hasChanges = true;
                });
              },
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _birthdayController.dispose();
    _phoneNumberController.dispose();
    _addressController.dispose();
    _detailedAddressController.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: Text(
          context.l10n.settingsTitle,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Profile photo ───────────────────────────────────────
            Center(
              child: GestureDetector(
                onTap: _pickImage,
                child: Column(
                  children: [
                    Stack(
                      children: [
                        CircleAvatar(
                          radius: 44,
                          backgroundColor: Colors.grey[100],
                          backgroundImage: _profileImage != null
                              ? FileImage(_profileImage!)
                              : const AssetImage('assets/icon/profile.png')
                                  as ImageProvider,
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFB755B),
                              shape: BoxShape.circle,
                              border:
                                  Border.all(color: Colors.white, width: 2),
                            ),
                            child: const Icon(Icons.edit,
                                color: Colors.white, size: 14),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      context.l10n.changePhoto,
                      style: TextStyle(
                        fontSize: 13,
                        color: const Color(0xFFFB755B),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // ── Personal info card ──────────────────────────────────
            _sectionLabel(context.l10n.personalInfo),
            const SizedBox(height: 8),
            _FormCard(
              children: [
                _FieldRow(
                  icon: Icons.person_outline,
                  label: context.l10n.name,
                  child: TextField(
                    controller: _nameController,
                    focusNode: _nameFocus,
                    decoration: InputDecoration(
                      hintText: context.l10n.enterName,
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                    onChanged: (_) => setState(() => _hasChanges = true),
                  ),
                ),
                _fieldDivider(),
                _FieldRow(
                  icon: Icons.phone_outlined,
                  label: context.l10n.phone,
                  child: TextField(
                    controller: _phoneNumberController,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [PhoneNumberFormatter()],
                    decoration: InputDecoration(
                      hintText: context.l10n.enterPhone,
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                    onChanged: (_) => setState(() => _hasChanges = true),
                  ),
                ),
                _fieldDivider(),
                _FieldRow(
                  icon: Icons.cake_outlined,
                  label: context.l10n.dateOfBirth,
                  child: GestureDetector(
                    onTap: _selectBirthday,
                    child: AbsorbPointer(
                      child: TextField(
                        controller: _birthdayController,
                        decoration: InputDecoration(
                          hintText: context.l10n.selectDate,
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                          suffixIcon: const Icon(Icons.chevron_right,
                              color: Colors.grey, size: 20),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // ── Address card ────────────────────────────────────────
            _sectionLabel(context.l10n.address),
            const SizedBox(height: 8),
            _FormCard(
              children: [
                _FieldRow(
                  icon: Icons.location_on_outlined,
                  label: context.l10n.streetAddress,
                  child: GestureDetector(
                    onTap: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => KpostalView(
                            useLocalServer: true,
                            localPort: 1024,
                            callback: (Kpostal result) {
                              setState(() {
                                postCode = result.postCode;
                                roadAddress = result.address;
                                jibunAddress = result.jibunAddress;
                                _addressController.text = roadAddress;
                                _hasChanges = true;
                              });
                            },
                          ),
                        ),
                      );
                    },
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            roadAddress.isNotEmpty
                                ? roadAddress
                                : context.l10n.searchAddress,
                            style: TextStyle(
                              fontSize: 15,
                              color: roadAddress.isNotEmpty
                                  ? Colors.black87
                                  : Colors.grey,
                            ),
                          ),
                        ),
                        const Icon(Icons.search,
                            color: Colors.grey, size: 20),
                      ],
                    ),
                  ),
                ),
                _fieldDivider(),
                _FieldRow(
                  icon: Icons.apartment_outlined,
                  label: context.l10n.detailedAddress,
                  child: TextField(
                    controller: _detailedAddressController,
                    decoration: InputDecoration(
                      hintText: context.l10n.enterDetailedAddress,
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                    onChanged: (v) => setState(() {
                      detailedAddress = v;
                      _hasChanges = true;
                    }),
                  ),
                ),
              ],
            ),
            if (Platform.isIOS) ...[
              const SizedBox(height: 28),
              _sectionLabel(context.l10n.settingsLanguage),
              const SizedBox(height: 8),
              _FormCard(
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: _openAppLanguageSettings,
                    child: _FieldRow(
                      icon: Icons.language,
                      label: context.l10n.settingsLanguage,
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              context.l10n.settingsLanguageCurrent,
                              style: const TextStyle(fontSize: 15, color: Colors.black87),
                            ),
                          ),
                          const Icon(Icons.open_in_new, color: Colors.grey, size: 20),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(top: 6, left: 4),
                child: Text(
                  context.l10n.settingsLanguageHint,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                ),
              ),
            ],
            // ── Developer options ───────────────────────────────────
            const SizedBox(height: 28),
            _sectionLabel(context.l10n.developerOptions),
            const SizedBox(height: 8),
            _FormCard(
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => showHcsDemoPicker(context),
                  child: _FieldRow(
                    icon: Icons.science_outlined,
                    label: context.l10n.hcsDemoData,
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            hcsDemoLabel(context.l10n, context.watch<HcsService>().demoScenario),
                            style: const TextStyle(fontSize: 15, color: Colors.black87),
                          ),
                        ),
                        const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 4),
              child: Text(
                context.l10n.hcsDemoHint,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
              ),
            ),
            const SizedBox(height: 28),

            // ── Save button ─────────────────────────────────────────
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _hasChanges ? _saveUserData : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFB755B),
                  disabledBackgroundColor: Colors.grey.shade200,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: Text(
                  context.l10n.save,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // ── Log out button ──────────────────────────────────────
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () async {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: Text(context.l10n.logout),
                      content: Text(context.l10n.logoutConfirm),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: Text(context.l10n.commonCancel,
                              style: const TextStyle(color: Colors.grey)),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: Text(context.l10n.logout,
                              style:
                                  const TextStyle(color: Color(0xFFFB755B))),
                        ),
                      ],
                    ),
                  );
                  if (confirm == true) _logout();
                },
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFFFB755B)),
                  foregroundColor: const Color(0xFFFB755B),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: Text(
                  context.l10n.logout,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // iOS 설정 앱의 Xalute 페이지를 열어 앱별 언어를 변경하도록 함
  Future<void> _openAppLanguageSettings() async {
    await launchUrl(Uri.parse('app-settings:'));
  }

  Widget _sectionLabel(String text) => Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Colors.grey.shade500,
          letterSpacing: 0.3,
        ),
      );

  Widget _fieldDivider() => Divider(
        height: 1,
        indent: 44,
        color: Colors.grey.shade100,
      );
}

class _FormCard extends StatelessWidget {
  final List<Widget> children;
  const _FormCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }
}

class _FieldRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final Widget child;
  const _FieldRow({required this.icon, required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, size: 20, color: Colors.grey.shade400),
          const SizedBox(width: 12),
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.black54),
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}