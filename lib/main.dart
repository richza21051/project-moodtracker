import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

void main() {
  runApp(const EmotionTrackerApp());
}

class EmotionTrackerApp extends StatelessWidget {
  const EmotionTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: const LoginPage(),
    );
  }
}

class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage("assets/ga.png"), // ใช้ภาพพื้นหลัง
            fit: BoxFit.cover,
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Title
              const Text(
                "Welcome to",
                style: TextStyle(
                  fontFamily: "PANIAllure", // ใช้ฟอนต์ที่เพิ่มเข้ามา
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              Text(
                "Emotion Tracker",
                style: TextStyle(
                  fontFamily: "PANIAllure", // ใช้ฟอนต์ที่เพิ่มเข้ามา
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: Colors.deepOrange.shade500,
                ),
              ),
              const SizedBox(height: 10),

              // Thai description
              const Text(
                "เติมเต็มทุกความรู้สึก\nบันทึกทุกอารมณ์",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: "PANIAllure", // ใช้ฟอนต์ที่เพิ่มเข้ามา
                  fontSize: 18,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 30),

              // "Sign up with" text with lines
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Expanded(
                    child: Divider(
                      color: Colors.black,
                      thickness: 1,
                      indent: 40,
                      endIndent: 10,
                    ),
                  ),
                  Text(
                    "sign up with",
                    style: TextStyle(
                      fontFamily: "PANIAllure", // ใช้ฟอนต์ที่เพิ่มเข้ามา
                      fontSize: 16,
                      color: Colors.black,
                    ),
                  ),
                  Expanded(
                    child: Divider(
                      color: Colors.black,
                      thickness: 1,
                      indent: 10,
                      endIndent: 40,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Sign up buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  SignUpButton(
                    icon: FontAwesomeIcons.google,
                    label: "GOOGLE",
                    borderColor: Colors.red,
                    textColor: Colors.red,
                  ),
                  SizedBox(width: 20),
                  SignUpButton(
                    icon: FontAwesomeIcons.facebook,
                    label: "FACEBOOK",
                    borderColor: Colors.blue,

                    textColor: Colors.blue,
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Guest Sign In
              ElevatedButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.person),
                label: const Text("Sign in with guest"),

                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                  side: const BorderSide(color: Colors.black),
                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Bottom line indicator
              Container(
                width: 100,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// คลาสสำหรับปุ่มสมัคร
class SignUpButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color borderColor;
  final Color textColor;

  const SignUpButton({
    super.key,
    required this.icon,
    required this.label,
    required this.borderColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: () {
        // เพิ่มฟังก์ชันสำหรับปุ่ม
      },
      icon: FaIcon(icon, color: textColor),
      label: Text(
        label,
        style: TextStyle(color: textColor),
      ),
      style: OutlinedButton.styleFrom(
        side: BorderSide(color: borderColor),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(30),
        ),
      ),
    );
  }
}
