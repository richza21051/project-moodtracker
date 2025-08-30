import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

// ===== คีย์ session กลาง (ต้องตั้งค่าตอนล็อกอิน/โหมดผู้เยี่ยมชม) =====
const _kUserEmail = 'user_email';
const _kIsGuest   = 'isGuest';

// ===== ตัวช่วยแยกคีย์ตามผู้ใช้ =====
String _normalize(String s) => s.trim().toLowerCase();

Future<String> _getCurrentEmailOrGuest() async {
  final prefs = await SharedPreferences.getInstance();
  // ✅ แก้จุดสำคัญ: default เป็น false กันพลาดตกไป guest
  final isGuest = prefs.getBool(_kIsGuest) ?? false;
  final email = prefs.getString(_kUserEmail);
  return isGuest ? 'guest' : _normalize(email ?? 'guest');
}

String _goalsKeyForUser(String emailOrGuest) {
  final key = _normalize(emailOrGuest.isEmpty ? 'guest' : emailOrGuest);
  return 'goals_$key';
}

class AddGoalPage extends StatefulWidget {
  const AddGoalPage({super.key});

  @override
  State<AddGoalPage> createState() => _AddGoalPageState();
}

class _AddGoalPageState extends State<AddGoalPage> with TickerProviderStateMixin {
  final TextEditingController goalController = TextEditingController();
  int selectedDays = 7;
  final List<int> options = [7, 15, 30];

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    ));

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    goalController.dispose();
    super.dispose();
  }

  Future<void> _saveGoalForUser() async {
    final name = goalController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('กรุณาใส่ชื่อเป้าหมาย', style: TextStyle(fontFamily: 'PANAllure')),
          backgroundColor: Colors.red.shade400,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final emailOrGuest = await _getCurrentEmailOrGuest();
      final goalsKey = _goalsKeyForUser(emailOrGuest);

      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(goalsKey);
      final list = (raw == null || raw.isEmpty)
          ? <Map<String, dynamic>>[]
          : (jsonDecode(raw) as List)
          .whereType<Map>()
          .map<Map<String, dynamic>>((e) => Map<String, dynamic>.from(e))
          .toList();

      final newGoal = {
        'title'    : name,
        'total'    : selectedDays,
        'progress' : 0,
        'createdAt': DateTime.now().toIso8601String(), // ← ตรงกับ Goal_page
      };

      list.add(newGoal);
      await prefs.setString(goalsKey, jsonEncode(list)); // ✅ เก็บตามผู้ใช้

      if (!mounted) return;
      Navigator.pop(context, newGoal); // ส่งกลับให้ GoalPage อัปเดตทันที
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: const Color(0xFFFDEBE4),
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _slideAnimation,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: IconButton(
                              icon: const Icon(Icons.arrow_back_ios_new, size: 20),
                              onPressed: () => Navigator.pop(context),
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(width: 16),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'ตั้งเป้าหมาย',
                                  style: TextStyle(
                                    fontFamily: 'PANAllure',
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                  ),
                                ),
                                Text(
                                  'สร้างเป้าหมายใหม่ของคุณ',
                                  style: TextStyle(
                                    fontFamily: 'PANAllure',
                                    fontSize: 14,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.05),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Icon(Icons.flag, color: Colors.pink.shade300, size: 24),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Goal Name
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF9CAD5).withOpacity(0.3),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(Icons.edit_outlined, size: 20, color: Colors.pink.shade400),
                              ),
                              const SizedBox(width: 12),
                              const Text(
                                'ชื่อเป้าหมาย',
                                style: TextStyle(
                                  fontFamily: 'PANAllure',
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.black12),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.05),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: TextField(
                              controller: goalController,
                              decoration: InputDecoration(
                                border: InputBorder.none,
                                hintText: 'เช่น อ่านหนังสือวันละ 10 หน้า',
                                hintStyle: TextStyle(
                                  fontFamily: 'PANAllure',
                                  fontSize: 14,
                                  color: Colors.grey.shade500,
                                ),
                                contentPadding: const EdgeInsets.all(18),
                                prefixIcon: Container(
                                  margin: const EdgeInsets.all(12),
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF9CAD5).withOpacity(0.3),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(Icons.track_changes, size: 16, color: Colors.pink.shade400),
                                ),
                              ),
                              style: const TextStyle(fontFamily: 'PANAllure', fontSize: 16, color: Colors.black87),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Duration Selection
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF9CAD5).withOpacity(0.3),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(Icons.schedule_outlined, size: 20, color: Colors.pink.shade400),
                              ),
                              const SizedBox(width: 12),
                              const Text(
                                'เลือกระยะเวลา',
                                style: TextStyle(
                                  fontFamily: 'PANAllure',
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Column(
                            children: options.asMap().entries.map((entry) {
                              final index = entry.key;
                              final day = entry.value;
                              final isSelected = selectedDays == day;

                              return TweenAnimationBuilder<double>(
                                duration: Duration(milliseconds: 300 + (index * 100)),
                                tween: Tween(begin: 0.0, end: 1.0),
                                builder: (context, value, child) {
                                  return Transform.translate(
                                    offset: Offset(0, 20 * (1 - value)),
                                    child: Opacity(
                                      opacity: value,
                                      child: Container(
                                        margin: const EdgeInsets.only(bottom: 12),
                                        child: GestureDetector(
                                          onTap: () => setState(() => selectedDays = day),
                                          child: AnimatedContainer(
                                            duration: const Duration(milliseconds: 300),
                                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                            decoration: BoxDecoration(
                                              gradient: isSelected
                                                  ? LinearGradient(
                                                colors: [
                                                  const Color(0xFFF9CAD5).withOpacity(0.8),
                                                  const Color(0xFFF9CAD5).withOpacity(0.6),
                                                ],
                                                begin: Alignment.topLeft,
                                                end: Alignment.bottomRight,
                                              )
                                                  : null,
                                              color: isSelected ? null : Colors.white,
                                              borderRadius: BorderRadius.circular(16),
                                              border: Border.all(
                                                color: isSelected ? Colors.pink.shade200 : Colors.black12,
                                                width: isSelected ? 2 : 1,
                                              ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: isSelected
                                                      ? Colors.pink.withOpacity(0.2)
                                                      : Colors.black.withOpacity(0.05),
                                                  blurRadius: isSelected ? 12 : 8,
                                                  offset: const Offset(0, 3),
                                                ),
                                              ],
                                            ),
                                            child: Row(
                                              children: [
                                                Container(
                                                  padding: const EdgeInsets.all(8),
                                                  decoration: BoxDecoration(
                                                    color: isSelected
                                                        ? Colors.white.withOpacity(0.8)
                                                        : const Color(0xFFF9CAD5).withOpacity(0.3),
                                                    borderRadius: BorderRadius.circular(10),
                                                  ),
                                                  child: Icon(
                                                    Icons.calendar_today_outlined,
                                                    size: 18,
                                                    color: isSelected ? Colors.pink.shade400 : Colors.grey.shade600,
                                                  ),
                                                ),
                                                const SizedBox(width: 12),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text(
                                                        "$day วัน",
                                                        style: const TextStyle(
                                                          fontFamily: 'PANAllure',
                                                          fontSize: 16,
                                                          fontWeight: FontWeight.w600,
                                                          color: Colors.black87,
                                                        ),
                                                      ),
                                                      Text(
                                                        _getDurationDescription(day),
                                                        style: TextStyle(
                                                          fontFamily: 'PANAllure',
                                                          fontSize: 13,
                                                          color: isSelected ? Colors.black54 : Colors.grey.shade600,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                AnimatedContainer(
                                                  duration: const Duration(milliseconds: 300),
                                                  padding: const EdgeInsets.all(4),
                                                  decoration: BoxDecoration(
                                                    color: isSelected ? Colors.green.shade100 : Colors.grey.shade100,
                                                    borderRadius: BorderRadius.circular(20),
                                                  ),
                                                  child: Icon(
                                                    isSelected ? Icons.check_circle : Icons.circle_outlined,
                                                    color: isSelected ? Colors.green.shade600 : Colors.grey.shade400,
                                                    size: 20,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),

                    // Save Button
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        children: [
                          Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFF9CAD5), Color(0xFFF9CAD5)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.pink.withOpacity(0.3),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: ElevatedButton.icon(
                              onPressed: _saving ? null : _saveGoalForUser,
                              icon: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.8),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(Icons.save_alt, size: 18, color: Colors.black87),
                              ),
                              label: const Text(
                                'บันทึกเป้าหมาย',
                                style: TextStyle(
                                  fontFamily: 'PANAllure',
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black87,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                foregroundColor: Colors.black87,
                                elevation: 0,
                                shadowColor: Colors.transparent,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _getDurationDescription(int days) {
    switch (days) {
      case 7:
        return 'เป้าหมายระยะสั้น';
      case 15:
        return 'เป้าหมายระยะกลาง';
      case 30:
        return 'เป้าหมายระยะยาว';
      default:
        return 'เป้าหมายของคุณ';
    }
  }
}
