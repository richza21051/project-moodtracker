import 'package:flutter/material.dart';

void main() {
  runApp(RegistrationApp());
}

class RegistrationApp extends StatelessWidget {
  const RegistrationApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: RegistrationScreen(),
    );
  }
}

class RegistrationScreen extends StatefulWidget {
  @override
  _RegistrationScreenState createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  bool isPrivacyPolicyAccepted = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage("assets/ba.png"), // พื้นหลังตามภาพ
            fit: BoxFit.cover,
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Panda Icon
              Container(
                width: 120,
                height: 120,
                decoration: const BoxDecoration(
                  image: DecorationImage(
                    image: AssetImage("assets/panda.png"), // รูปแพนด้า
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              const SizedBox(height: 30),

              // Centered Username Field
              CustomInputField(
                hintText: "ชื่อผู้ใช้",
              ),
              const SizedBox(height: 10),

              // Password Field
              CustomInputField(
                hintText: "รหัสผ่าน",
                obscureText: true,
              ),
              const SizedBox(height: 10),

              // Confirm Password Field
              CustomInputField(
                hintText: "ยืนยัน รหัสผ่าน",
                obscureText: true,
              ),
              const SizedBox(height: 20),

              // Register Button
              ElevatedButton(
                onPressed: () {},
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                    side: const BorderSide(color: Colors.black),
                  ),
                ),
                child: const Text(
                  "ลงทะเบียน",
                  style: TextStyle(
                    fontFamily: "PANIAllure", // ใช้ฟอนต์ที่เพิ่มเข้ามา
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 15),

              // Privacy Policy Checkbox
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Checkbox(
                    value: isPrivacyPolicyAccepted,
                    onChanged: (value) {
                      setState(() {
                        isPrivacyPolicyAccepted = value ?? false;
                      });
                    },
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  const Text(
                    "ฉันยอมรับ นโยบายความเป็นส่วนตัว",
                    style: TextStyle(
                      fontFamily: "PANIAllure", // ใช้ฟอนต์ที่เพิ่มเข้ามา
                      fontSize: 12,
                      color: Colors.black,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CustomInputField extends StatelessWidget {
  final String hintText;
  final bool obscureText;

  const CustomInputField({
    required this.hintText,
    this.obscureText = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 30),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.black, width: 2),
        borderRadius: BorderRadius.circular(30),
        color: Colors.white,
      ),
      child: TextField(
        obscureText: obscureText,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontFamily: "PANIAllure", // ใช้ฟอนต์ที่เพิ่มเข้ามา
          fontSize: 16,
        ),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: const TextStyle(
            fontFamily: "PANIAllure", // ใช้ฟอนต์ที่เพิ่มเข้ามา
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
        ),
      ),
    );
  }
}
