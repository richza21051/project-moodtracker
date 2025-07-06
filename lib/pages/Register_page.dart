import 'package:flutter/material.dart';
import 'welcome_page.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  bool acceptPrivacy = false;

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
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 32 * scaleW),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        SizedBox(height: 16 * scaleH),
                        Image.asset(
                          'assets/images/panda_icon.png',
                          height: 200 * scaleH,
                        ),
                        const Text(
                          "สมัครสมาชิก",
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'PANAllure',
                          ),
                        ),
                        SizedBox(height: 16 * scaleH),
                        _buildTextField(label: "อีเมล"),
                        SizedBox(height: 12 * scaleH),
                        _buildTextField(label: "ชื่อผู้ใช้"),
                        SizedBox(height: 12 * scaleH),
                        _buildTextField(label: "รหัสผ่าน", obscure: true),
                        SizedBox(height: 12 * scaleH),
                        _buildTextField(label: "ยืนยัน รหัสผ่าน", obscure: true),
                        SizedBox(height: 20 * scaleH),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: () {},
                            style: OutlinedButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(50),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              backgroundColor: Colors.white,
                              side: const BorderSide(width: 2, color: Colors.black),
                            ),
                            child: Text(
                              "ลงทะเบียน",
                              style: TextStyle(
                                fontSize: 16 * fontScale,
                                fontFamily: 'PANAllure',
                                color: Colors.black,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: 16 * scaleH),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Checkbox(
                              value: acceptPrivacy,
                              onChanged: (value) {
                                setState(() => acceptPrivacy = value ?? false);
                              },
                              activeColor: Colors.orange,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const Text(
                              "ฉันยอมรับนโยบายความเป็นส่วนตัว",
                              style: TextStyle(
                                fontSize: 14,
                                fontFamily: 'PANAllure',
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 16 * scaleH),
                      ],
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

  Widget _buildTextField({required String label, bool obscure = false}) {
    return TextField(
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
