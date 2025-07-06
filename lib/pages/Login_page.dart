import 'package:flutter/material.dart';
import 'welcome_page.dart'; // อย่าลืม import หน้านี้ด้วยนะ

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  bool rememberMe = false;

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.of(context).size;
    final scaleW = screen.width / 412;
    final scaleH = screen.height / 917;
    final fontScale = (scaleW + scaleH) / 2;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/register_bg.png',
            fit: BoxFit.cover,
          ),
          SafeArea(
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
                Expanded(
                  child: SingleChildScrollView(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 32 * scaleW),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          SizedBox(height: 32 * scaleH),
                          Image.asset(
                            'assets/images/panda_icon.png',
                            height: 270 * scaleH,
                          ),
                          const Text(
                            "เข้าสู่ระบบ",
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'PANAllure',
                            ),
                          ),
                          SizedBox(height: 24 * scaleH),
                          _buildInputField("ชื่อผู้ใช้", icon: Icons.person_outline),
                          SizedBox(height: 16 * scaleH),
                          _buildInputField("รหัสผ่าน", icon: Icons.lock_outline, obscure: true),
                          SizedBox(height: 16 * scaleH),
                          Row(
                            children: [
                              Checkbox(
                                value: rememberMe,
                                onChanged: (value) {
                                  setState(() => rememberMe = value ?? false);
                                },
                                activeColor: Colors.black,
                              ),
                              const Text(
                                "จดจำฉัน",
                                style: TextStyle(fontFamily: 'PANAllure', fontSize: 14),
                              ),
                            ],
                          ),
                          SizedBox(height: 8 * scaleH),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton(
                              onPressed: () {
                                Navigator.pushReplacementNamed(context, '/dashboard');
                              },
                              style: OutlinedButton.styleFrom(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(50),
                                ),
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                backgroundColor: Colors.white,
                                side: const BorderSide(width: 2, color: Colors.black),
                              ),
                              child: Text(
                                "เข้าสู่ระบบ",
                                style: TextStyle(
                                  fontSize: 18 * fontScale,
                                  fontFamily: 'PANAllure',
                                  color: Colors.black,
                                ),
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              Navigator.pushNamed(context, '/reset-password');
                            },
                            child: const Text(
                              "ลืมรหัสผ่าน",
                              style: TextStyle(
                                fontFamily: 'PANAllure',
                                fontSize: 14,
                                color: Colors.black,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                          SizedBox(height: 24 * scaleH),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputField(String hint, {IconData? icon, bool obscure = false}) {
    return TextField(
      obscureText: obscure,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(fontFamily: 'PANAllure'),
        prefixIcon: icon != null ? Icon(icon, color: Colors.black) : null,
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
        contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        filled: true,
        fillColor: Colors.white,
      ),
    );
  }
}
