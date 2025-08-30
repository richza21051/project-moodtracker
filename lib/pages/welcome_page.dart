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

          // ไล่เฉดทับบาง ๆ ให้ตัวหนังสืออ่านง่ายขึ้น
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white.withOpacity(0.05),
                    Colors.white.withOpacity(0.25),
                  ],
                ),
              ),
            ),
          ),

          // เนื้อหา
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28.0),
              child: Column(
                children: [
                  const Spacer(),

                  // โลโก้สวย ๆ วงแหวนไล่เฉด + เงานุ่ม
                  _Logo(),

                  const SizedBox(height: 18),

                  // หัวเรื่อง
                  const Text(
                    "Welcome to",
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                      fontFamily: 'PANAllure',
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Text(
                        "Emotion ",
                        style: TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.bold,
                          color: Colors.orange,
                          fontFamily: 'PANAllure',
                        ),
                      ),
                      Text(
                        "Tracker",
                        style: TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.bold,
                          color: Colors.pinkAccent,
                          fontFamily: 'PANAllure',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    "เริ่มต้นทุกความรู้สึก  •  บันทึกทุกอารมณ์",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.black87,
                      fontFamily: 'PANAllure',
                    ),
                  ),

                  const SizedBox(height: 28),

                  // เส้นคั่น sign up
                  Row(
                    children: const [
                      Expanded(
                        child: Divider(
                          color: Colors.black,
                          thickness: 1.2,
                          endIndent: 10,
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
                          thickness: 1.2,
                          indent: 10,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  // ปุ่ม เข้าสู่ระบบ / ลงทะเบียน
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildRoundedButton(
                        text: "เข้าสู่ระบบ",
                        icon: Icons.login,
                        onPressed: () => Navigator.pushNamed(context, '/login'),
                      ),
                      _buildRoundedButton(
                        text: "ลงทะเบียน",
                        icon: Icons.app_registration,
                        onPressed: () => Navigator.pushNamed(context, '/register'),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // ปุ่มโหมดผู้เยี่ยมชม
                  OutlinedButton.icon(
                    onPressed: () => Navigator.pushNamed(context, '/dashboard'),
                    icon: const Icon(Icons.person_outline, color: Colors.black),
                    label: const Text(
                      "โหมดผู้เยี่ยมชม",
                      style: TextStyle(fontSize: 16, fontFamily: 'PANAllure', color: Colors.black),
                    ),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      side: const BorderSide(width: 2, color: Colors.black),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      elevation: 0,
                      shadowColor: Colors.transparent,
                    ),
                  ),

                  const Spacer(flex: 2),


                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoundedButton({
    required String text,
    required VoidCallback onPressed,
    required IconData icon,
  }) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, color: Colors.black, size: 18),
      label: Text(
        text,
        style: const TextStyle(fontSize: 16, fontFamily: 'PANAllure', color: Colors.black),
      ),
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.white,
        side: const BorderSide(width: 2, color: Colors.black),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.9, end: 1),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutBack,
      builder: (context, scale, child) {
        return Transform.scale(
          scale: scale,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // วงแหวนไล่เฉด
              Container(
                width: 132,
                height: 132,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const SweepGradient(
                    colors: [
                      Color(0xFFFFC0CB), // pink
                      Color(0xFFFFD54F), // amber
                      Color(0xFF80DEEA), // cyan
                      Color(0xFFA5D6A7), // green
                      Color(0xFFFFC0CB),
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
              ),
              // วงในสีขาวขอบดำ
              Container(
                width: 118,
                height: 118,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.black, width: 2),
                ),
              ),
              // โลโก้จริง
              ClipOval(
                child: Image.asset(
                  'assets/images/panda_icon.png',
                  width: 190,
                  height: 190,
                  fit: BoxFit.cover,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
