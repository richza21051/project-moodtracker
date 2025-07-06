import 'package:flutter/material.dart';
import 'Goal_page.dart';

class AddGoalPage extends StatefulWidget {
  const AddGoalPage({super.key});

  @override
  State<AddGoalPage> createState() => _AddGoalPageState();
}

class _AddGoalPageState extends State<AddGoalPage> {
  final TextEditingController goalController = TextEditingController();
  int selectedDays = 7;
  final List<int> options = [7, 15, 30];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // 🌈 Background
          Positioned.fill(
            child: Image.asset(
              'assets/images/dashboard_bg.png',
              fit: BoxFit.cover,
            ),
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 🔙 Back + Title
                  SizedBox(
                    height: 50,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: IconButton(
                            icon: const Icon(Icons.arrow_back),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ),
                        const Align(
                          alignment: Alignment.center,
                          child: Text(
                            'ตั้งเป้าหมาย',
                            style: TextStyle(
                              fontFamily: 'panallure_regular',
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // 🧠 Goal Input
                  const Text('เป้าหมาย', style: TextStyle(fontFamily: 'panallure_regular', fontSize: 18)),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 60,
                    child: TextField(
                      controller: goalController,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white.withOpacity(0.9),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                        hintText: 'type...',
                        hintStyle: const TextStyle(fontFamily: 'panallure_regular'),
                      ),
                      style: const TextStyle(fontFamily: 'panallure_regular'),
                    ),
                  ),

                  const SizedBox(height: 16),

                  const Text('เลือกระยะเวลา', style: TextStyle(fontFamily: 'panallure_regular', fontSize: 18)),
                  const SizedBox(height: 12),

                  // 🗓️ ตัวเลือกวัน
                  ...options.map((day) {
                    return Column(
                      children: [
                        GestureDetector(
                          onTap: () => setState(() => selectedDays = day),
                          child: Container(
                            height: 50,
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.9),
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(color: Colors.black),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  "$day วัน",
                                  style: const TextStyle(fontFamily: 'panallure_regular', fontSize: 18),
                                ),
                                if (selectedDays == day)
                                  const Icon(Icons.check_circle, color: Colors.green, size: 24)
                                else
                                  const Icon(Icons.circle_outlined, size: 24),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12), // สมมาตรด้านบน
                        Container(height: 2, color: Colors.black),
                        const SizedBox(height: 12), // สมมาตรด้านล่าง
                      ],
                    );
                  }).toList(),

                  const Spacer(),

                  // ✅ ปุ่มบันทึก
                  Align(
                    alignment: Alignment.bottomRight,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        final name = goalController.text.trim();
                        if (name.isEmpty) return;

                        Navigator.pop(context, {
                          'title': name,
                          'total': selectedDays,
                          'progress': 0,
                        });
                      },
                      icon: const Icon(Icons.save_alt),
                      label: const Text("บันทึก", style: TextStyle(fontFamily: 'panallure_regular')),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE9A2A3),
                        foregroundColor: Colors.black,
                        elevation: 4,
                        shadowColor: Colors.black54,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                          side: const BorderSide(color: Colors.black),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
