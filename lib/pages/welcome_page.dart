import 'package:flutter/material.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // พื้นหลัง
          Positioned.fill(
            child: Image.asset(
              'assets/images/welcome_bg.png',
              fit: BoxFit.cover,
            ),
          ),

          // เนื้อหา
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(flex: 3),

                // หัวเรื่อง
                const Text(
                  "Welcome to",
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                    fontFamily: 'PANAllure',
                  ),
                ),
                const Text(
                  "Emotion",
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.yellow,
                    fontFamily: 'PANAllure',
                  ),
                ),
                const Text(
                  "Tracker",
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange,
                    fontFamily: 'PANAllure',
                  ),
                ),
                const SizedBox(height: 12),

                const Text(
                  "เริ่มต้นทุกความรู้สึก\nบันทึกทุกอารมณ์",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.black,
                    fontFamily: 'PANAllure',
                  ),
                ),

                const SizedBox(height: 32),

                // เส้นขีด sign up
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Expanded(
                      child: Divider(
                        color: Colors.black,
                        thickness: 1,
                        endIndent: 8,
                      ),
                    ),
                    Text(
                      "sign up",
                      style: TextStyle(
                        fontFamily: 'PANAllure',
                        fontSize: 16,
                        color: Colors.black,
                      ),
                    ),
                    Expanded(
                      child: Divider(
                        color: Colors.black,
                        thickness: 1,
                        indent: 8,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // ปุ่ม เข้าสู่ระบบ / ลงทะเบียน
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildRoundedButton(
                      text: "เข้าสู่ระบบ",
                      onPressed: () => Navigator.pushNamed(context, '/login'),
                    ),
                    _buildRoundedButton(
                      text: "ลงทะเบียน",
                      onPressed: () => Navigator.pushNamed(context, '/register'),
                    ),

                  ],
                ),

                const SizedBox(height: 20),

                // ปุ่มโหมดผู้เยี่ยมชม
                OutlinedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.person_outline, color: Colors.black),
                  label: const Text(
                    "โหมดผู้เยี่ยมชม",
                    style: TextStyle(fontSize: 16, fontFamily: 'PANAllure', color: Colors.black),
                  ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    side: const BorderSide(width: 2, color: Colors.black),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(50),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  ),
                ),

                const Spacer(flex: 2),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildRoundedButton({required String text, required VoidCallback onPressed}) {
    return OutlinedButton(
      onPressed: onPressed,
      child: Text(
        text,
        style: const TextStyle(fontSize: 16, fontFamily: 'PANAllure', color: Colors.black),
      ),
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.white,
        side: const BorderSide(width: 2, color: Colors.black),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(50),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
      ),
    );
  }
}
