import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'Login_page.dart';
import 'welcome_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

// -------------------- ตั้งค่า baseUrl ให้เหมาะกับสภาพแวดล้อม --------------------
const String _desktopLocal = 'http://localhost:3000';     // iOS simulator / Desktop
const String _androidEmu  = 'http://10.0.2.2:3000';       // Android Emulator
const String _lanIP       = 'http://192.168.1.35:3000';  // <--- เปลี่ยนเป็น IP คอมคุณเมื่อลองบนมือถือจริง
const bool useLanOnAndroidDevice = true; // true = มือถือจริงใน LAN / false = Android Emulator

String get baseUrl {
  if (kIsWeb) return _desktopLocal;
  if (Platform.isAndroid) return useLanOnAndroidDevice ? _lanIP : _androidEmu;
  return _desktopLocal;
}

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  bool acceptPrivacy = false;
  bool _submitting = false;
  bool _resending = false;

  // ================== สมัครสมาชิกผ่าน Backend ==================
  Future<void> register() async {
    final email = emailController.text.trim().toLowerCase();
    final password = passwordController.text.trim();
    final confirmPassword = confirmPasswordController.text.trim();

    if (!acceptPrivacy) {
      _showDialog('กรุณายอมรับนโยบายความเป็นส่วนตัว');
      return;
    }
    if (email.isEmpty || password.isEmpty || confirmPassword.isEmpty) {
      _showDialog('กรุณากรอกข้อมูลให้ครบ');
      return;
    }
    if (password != confirmPassword) {
      _showDialog('รหัสผ่านไม่ตรงกัน');
      return;
    }
    // ถ้าอยากเช็คความแข็งแรงรหัสผ่านเพิ่ม:
    // if (password.length < 8 || !RegExp(r'\d').hasMatch(password)) {
    //   _showDialog('รหัสผ่านต้องยาวอย่างน้อย 8 ตัวและมีตัวเลขอย่างน้อย 1 ตัว');
    //   return;
    // }

    if (_submitting) return;
    setState(() => _submitting = true);

    try {
      final uri = Uri.parse('$baseUrl/api/auth/register');
      final res = await http
          .post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password, 'name': ''}),
      )
          .timeout(const Duration(seconds: 15));

      if (res.statusCode == 200) {
        // จำอีเมลไว้สำหรับหน้า Login
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('saved_email', email);
        await prefs.setBool('remember_me', true);

        _showDialog('สมัครสำเร็จ! โปรดเช็คอีเมลเพื่อกดยืนยัน', onOk: () {
          Navigator.pop(context);
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const LoginPage()),
          );
        });
      } else if (res.statusCode == 409) {
        _showDialog('อีเมลนี้ถูกใช้ไปแล้ว กรุณาใช้อีเมลอื่น');
      } else {
        final msg = _tryParseMessage(res.body) ?? 'สมัครไม่สำเร็จ (${res.statusCode})';
        _showDialog(msg);
      }
    } catch (e) {
      _showDialog('เชื่อมต่อเซิร์ฟเวอร์ไม่ได้: $e');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  // ================== ส่งอีเมลยืนยันอีกครั้ง ==================
  Future<void> _verifyEmail() async {
    final email = emailController.text.trim().toLowerCase();
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');

    if (email.isEmpty) {
      _showDialog("กรุณากรอกอีเมลก่อน");
      return;
    } else if (!emailRegex.hasMatch(email)) {
      _showDialog("อีเมลไม่ถูกต้อง");
      return;
    }

    if (_resending) return;
    setState(() => _resending = true);

    try {
      final uri = Uri.parse('$baseUrl/api/auth/resend-verification');
      final res = await http
          .post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email}),
      )
          .timeout(const Duration(seconds: 15));

      if (res.statusCode == 200) {
        _showDialog("ส่งลิงก์ยืนยันไปที่ $email แล้ว โปรดตรวจใน Inbox/Spam");
      } else if (res.statusCode == 404) {
        _showDialog('ยังไม่มีบัญชีอีเมลนี้ กรุณากด “ลงทะเบียน” ก่อน');
      } else if (res.statusCode == 400) {
        final msg = _tryParseMessage(res.body) ?? 'บัญชีนี้ยืนยันแล้ว';
        _showDialog(msg);
      } else if (res.statusCode == 429) {
        _showDialog(_tryParseMessage(res.body) ?? 'กรุณารอสักครู่ก่อนส่งอีกครั้ง');
      } else {
        _showDialog('ส่งอีเมลยืนยันไม่สำเร็จ (${res.statusCode})');
      }
    } catch (e) {
      _showDialog('เชื่อมต่อเซิร์ฟเวอร์ไม่ได้: $e');
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  String? _tryParseMessage(String body) {
    try {
      final map = jsonDecode(body) as Map<String, dynamic>;
      return map['message']?.toString();
    } catch (_) {
      return null;
    }
  }

  void _showDialog(String message, {VoidCallback? onOk}) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('แจ้งเตือน'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              if (onOk != null) onOk();
            },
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
              padding: EdgeInsets.only(bottom: 32 * scaleH),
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
                          SizedBox(height: 16 * scaleH),
                          Image.asset('assets/images/panda_icon.png', height: 200 * scaleH),
                          const Text(
                            "สมัครสมาชิก",
                            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, fontFamily: 'PANAllure'),
                          ),
                          SizedBox(height: 16 * scaleH),

                          // ================ ช่องอีเมล + ปุ่มส่งยืนยัน ================
                          Container(
                            height: 56,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(50),
                              border: Border.all(width: 2, color: Colors.black),
                            ),
                            child: Row(
                              children: [
                                const SizedBox(width: 14),
                                const Icon(Icons.mail_outline, color: Colors.black, size: 24),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: TextField(
                                    controller: emailController,
                                    keyboardType: TextInputType.emailAddress,
                                    style: const TextStyle(fontSize: 14, fontFamily: 'PANAllure'),
                                    decoration: const InputDecoration(
                                      isCollapsed: true,
                                      hintText: 'อีเมล',
                                      hintStyle: TextStyle(fontFamily: 'PANAllure', fontSize: 14),
                                      border: InputBorder.none,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton(
                                  onPressed: _resending ? null : _verifyEmail,
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                    shape: const StadiumBorder(),
                                    side: const BorderSide(width: 2, color: Colors.black),
                                    backgroundColor: Colors.white,
                                    foregroundColor: Colors.black,
                                    textStyle: const TextStyle(fontFamily: 'PANAllure', fontSize: 14),
                                    minimumSize: Size.zero,
                                  ),
                                  child: _resending
                                      ? const SizedBox(
                                      width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                                      : const Text('ยืนยัน'),
                                ),
                                const SizedBox(width: 10),
                              ],
                            ),
                          ),

                          SizedBox(height: 12 * scaleH),
                          _buildTextField(label: "รหัสผ่าน", controller: passwordController, obscure: true),
                          SizedBox(height: 12 * scaleH),
                          _buildTextField(label: "ยืนยัน รหัสผ่าน", controller: confirmPasswordController, obscure: true),

                          SizedBox(height: 20 * scaleH),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton(
                              onPressed: _submitting ? null : register,
                              style: OutlinedButton.styleFrom(
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                backgroundColor: Colors.white,
                                side: const BorderSide(width: 2, color: Colors.black),
                              ),
                              child: _submitting
                                  ? const SizedBox(
                                  width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                                  : Text(
                                "ลงทะเบียน",
                                style: TextStyle(fontSize: 16 * fontScale, fontFamily: 'PANAllure', color: Colors.black),
                              ),
                            ),
                          ),

                          SizedBox(height: 16 * scaleH),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Checkbox(
                                value: acceptPrivacy,
                                onChanged: (value) => setState(() => acceptPrivacy = value ?? false),
                                activeColor: Colors.orange,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                              ),
                              const Text("ฉันยอมรับนโยบายความเป็นส่วนตัว",
                                  style: TextStyle(fontSize: 14, fontFamily: 'PANAllure')),
                            ],
                          ),
                          SizedBox(height: 16 * scaleH),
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

  Widget _buildTextField({required String label, bool obscure = false, TextEditingController? controller}) {
    return TextField(
      controller: controller,
      obscureText: obscure,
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
      ),
    );
  }
}
