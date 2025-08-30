import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
// ถ้ามี provider สำหรับตั้งค่า UI ให้เปิดสองบรรทัดนี้
// import 'package:provider/provider.dart';
// import '../providers/ui_settings_provider.dart';

import 'Dashboard_page.dart';
import 'Register_page.dart';
import 'Resetpassword_page.dart';
import 'welcome_page.dart';

// -------------------- ตั้งค่า baseUrl ให้เหมาะกับสภาพแวดล้อม --------------------
const String _desktopLocal = 'http://localhost:3000';     // iOS simulator / Desktop
const String _androidEmu  = 'http://10.0.2.2:3000';       // Android Emulator
const String _lanIP       = 'http://192.168.1.35:3000';  // <--- เปลี่ยนเป็น IP คอมคุณเมื่อลองบนมือถือจริง
const bool useLanOnAndroidDevice = true; // true = มือถือจริงใน LAN / false = Emulator

String get baseUrl {
  if (kIsWeb) return _desktopLocal;
  if (Platform.isAndroid) return useLanOnAndroidDevice ? _lanIP : _androidEmu;
  return _desktopLocal;
}

// 🔑 คีย์ SharedPreferences
const _kLoggedIn   = 'logged_in';
const _kRemember   = 'remember_me';
const _kAskPinNow  = 'ask_pin_now';
const _kIsGuest    = 'isGuest';
const _kHasPin     = 'hasPin';
const _kUserPin    = 'user_pin';
const _kSavedEmail = 'saved_email';
const _kUserEmail  = 'user_email';
const _kAuthToken  = 'auth_token'; // JWT token

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool rememberMe = false;
  bool _obscure = true;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _restoreRememberMe();
  }

  Future<void> _restoreRememberMe() async {
    final prefs = await SharedPreferences.getInstance();
    final savedRemember = prefs.getBool(_kRemember) ?? false;
    final savedEmail = prefs.getString(_kSavedEmail) ?? '';
    setState(() {
      rememberMe = savedRemember;
      if (savedRemember && savedEmail.isNotEmpty) {
        emailController.text = savedEmail;
      }
    });
  }

  Future<void> _login() async {
    final email = emailController.text.trim().toLowerCase();
    final password = passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      _showDialog('กรุณากรอกอีเมลและรหัสผ่าน');
      return;
    }

    if (_loading) return;
    setState(() => _loading = true);

    try {
      final uri = Uri.parse('$baseUrl/api/auth/login');
      final res = await http
          .post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      )
          .timeout(const Duration(seconds: 15));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final token = data['token']?.toString();
        if (token == null || token.isEmpty) {
          _showDialog('เข้าสู่ระบบไม่สำเร็จ: ไม่พบโทเคนจากเซิร์ฟเวอร์');
          return;
        }

        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_kLoggedIn, true);
        await prefs.setBool(_kIsGuest, false);
        await prefs.setBool(_kAskPinNow, false);
        await prefs.setBool(_kRemember, rememberMe);
        await prefs.setString(_kUserEmail, email);
        await prefs.setString(_kAuthToken, token);

        if (rememberMe) {
          await prefs.setString(_kSavedEmail, email);
        } else {
          await prefs.remove(_kSavedEmail);
        }

        // ถ้ามี UiSettingsProvider ให้โหลดได้ที่นี่
        // await context.read<UiSettingsProvider>().reloadFromStorage();

        if (!mounted) return;
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const DashboardPage()),
              (r) => false,
        );
      } else if (res.statusCode == 403) {
        _showDialog('ยังไม่ยืนยันอีเมล กรุณาตรวจอีเมลหรือกด “ส่งอีเมลยืนยันอีกครั้ง” ที่หน้า “สมัครสมาชิก”');
      } else if (res.statusCode == 401) {
        _showDialog('อีเมลหรือรหัสผ่านไม่ถูกต้อง');
      } else {
        final msg = _tryParseMessage(res.body) ?? 'เข้าสู่ระบบไม่สำเร็จ (${res.statusCode})';
        _showDialog(msg);
      }
    } catch (e) {
      _showDialog('เชื่อมต่อเซิร์ฟเวอร์ไม่ได้: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loginAsGuest() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool(_kLoggedIn, true);
    await prefs.setBool(_kIsGuest, true);
    await prefs.setBool(_kAskPinNow, false);
    await prefs.setBool(_kHasPin, false);
    await prefs.remove(_kUserPin);
    await prefs.remove(_kUserEmail);
    await prefs.remove(_kAuthToken); // guest ไม่มี token

    // ถ้ามี UiSettingsProvider
    // await context.read<UiSettingsProvider>().reloadFromStorage();

    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const DashboardPage()),
          (r) => false,
    );
  }

  String? _tryParseMessage(String body) {
    try {
      final map = jsonDecode(body) as Map<String, dynamic>;
      return map['message']?.toString();
    } catch (_) {
      return null;
    }
  }

  void _showDialog(String message) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('แจ้งเตือน'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.of(context).size;
    final scaleW = screen.width / 412;
    final scaleH = screen.height / 917;
    final fontScale = (scaleW + scaleH) / 2;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/images/welcome_bg.png', fit: BoxFit.cover),
          SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.only(bottom: 24 * scaleH),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 32 * scaleW),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back),
                      color: Colors.black,
                      onPressed: () {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(builder: (context) => const WelcomePage()),
                        );
                      },
                    ),
                    Center(
                      child: Column(
                        children: [
                          SizedBox(height: 8 * scaleH),
                          Image.asset('assets/images/panda_icon.png', height: 200 * scaleH),
                          const Text(
                            "เข้าสู่ระบบ",
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'PANAllure',
                            ),
                          ),
                          SizedBox(height: 16 * scaleH),

                          _buildTextField(
                            label: 'อีเมล',
                            controller: emailController,
                            keyboardType: TextInputType.emailAddress,
                          ),
                          SizedBox(height: 12 * scaleH),

                          _buildTextField(
                            label: 'รหัสผ่าน',
                            controller: passwordController,
                            obscure: _obscure,
                            suffix: IconButton(
                              icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility),
                              onPressed: () => setState(() => _obscure = !_obscure),
                            ),
                          ),
                          SizedBox(height: 8 * scaleH),

                          Row(
                            children: [
                              Checkbox(
                                value: rememberMe,
                                onChanged: (v) => setState(() => rememberMe = v ?? false),
                                activeColor: Colors.orange,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                              ),
                              const Text('จำฉันไว้', style: TextStyle(fontFamily: 'PANAllure')),
                              const Spacer(),
                              TextButton(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const ResetPasswordPage()),
                                  );
                                },
                                child: const Text(
                                  'ลืมรหัสผ่าน?',
                                  style: TextStyle(fontFamily: 'PANAllure', color: Colors.blue),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 12 * scaleH),

                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton(
                              onPressed: _loading ? null : _login,
                              style: OutlinedButton.styleFrom(
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                backgroundColor: Colors.white,
                                side: const BorderSide(width: 2, color: Colors.black),
                              ),
                              child: _loading
                                  ? const SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                                  : Text(
                                "เข้าสู่ระบบ",
                                style: TextStyle(
                                  fontSize: 16 * fontScale,
                                  fontFamily: 'PANAllure',
                                  color: Colors.black,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(height: 12 * scaleH),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text("ยังไม่มีบัญชี? ", style: TextStyle(fontFamily: 'PANAllure')),
                              TextButton(
                                onPressed: () {
                                  Navigator.pushReplacement(
                                    context,
                                    MaterialPageRoute(builder: (_) => const RegisterPage()),
                                  );
                                },
                                child: const Text(
                                  "สมัครสมาชิก",
                                  style: TextStyle(fontFamily: 'PANAllure', color: Colors.blue),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 8 * scaleH),

                          TextButton(
                            onPressed: _loginAsGuest,
                            child: const Text('เข้าสู่ระบบแบบผู้เยี่ยมชม'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    bool obscure = false,
    TextEditingController? controller,
    TextInputType? keyboardType,
    Widget? suffix,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      style: const TextStyle(fontSize: 14, fontFamily: 'PANAllure'),
      decoration: InputDecoration(
        hintText: label,
        hintStyle: const TextStyle(fontFamily: 'PANAllure', fontSize: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(50),
          borderSide: const BorderSide(width: 2, color: Colors.black),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(50),
          borderSide: const BorderSide(width: 2, color: Colors.black),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(50),
          borderSide: const BorderSide(width: 2, color: Colors.pinkAccent),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        filled: true,
        fillColor: Colors.white,
        suffixIcon: suffix,
      ),
    );
  }
}
