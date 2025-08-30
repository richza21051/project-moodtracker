import 'package:flutter/material.dart';

class ResetPasswordPage extends StatefulWidget {
  const ResetPasswordPage({super.key});

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController otpController = TextEditingController();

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
                      "กู้คืนรหัสผ่าน",
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'PANAllure',
                      ),
                    ),

                    SizedBox(height: 24 * scaleH),

                    Stack(
                      children: [
                        _buildInputField("อีเมล", icon: Icons.email_outlined, controller: emailController),
                        Positioned(
                          right: 8,
                          top: 8,
                          bottom: 8,
                          child: OutlinedButton(
                            onPressed: () {
                              // TODO: ส่งรหัส OTP ไปยังอีเมล
                            },
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              side: const BorderSide(width: 2, color: Colors.black),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                              backgroundColor: Colors.white,
                            ),
                            child: const Text(
                              "ส่งรหัส",
                              style: TextStyle(fontFamily: 'PANAllure', color: Colors.black),
                            ),
                          ),
                        ),
                      ],
                    ),

                    SizedBox(height: 16 * scaleH),
                    _buildInputField("รหัส OTP", controller: otpController),

                    SizedBox(height: 24 * scaleH),

                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () {
                          // TODO: ดำเนินการยืนยัน OTP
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
                          "ยืนยัน",
                          style: TextStyle(
                            fontSize: 18 * fontScale,
                            fontFamily: 'PANAllure',
                            color: Colors.black,
                          ),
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
    );
  }

  Widget _buildInputField(String hint, {IconData? icon, TextEditingController? controller}) {
    return TextField(
      controller: controller,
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