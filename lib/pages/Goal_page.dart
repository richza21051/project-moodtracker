import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import 'Dashboard_page.dart';
import 'Bar_chart_page.dart';
import 'Note_page.dart';
import 'Profile_page.dart';
import 'AddGoal_page.dart';

class GoalPage extends StatefulWidget {
  const GoalPage({super.key});

  @override
  State<GoalPage> createState() => _GoalPageState();
}

class _GoalPageState extends State<GoalPage> {
  final List<Map<String, dynamic>> goals = [];

  @override
  void initState() {
    super.initState();
    loadGoalsFromPrefs();
  }

  Future<void> loadGoalsFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString('goals');
    if (data != null) {
      final decoded = jsonDecode(data) as List;
      setState(() {
        goals.clear();
        goals.addAll(decoded.cast<Map<String, dynamic>>());
      });
    }
  }

  Future<void> saveGoalsToPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(goals);
    await prefs.setString('goals', encoded);
  }

  Future<void> _goToAddGoal() async {
    final newGoal = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(builder: (_) => const AddGoalPage()),
    );

    if (newGoal != null) {
      setState(() {
        goals.add(newGoal);
      });
      saveGoalsToPrefs();
    }
  }

  void _removeGoalWithConfirm(int index) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text(
          'ยืนยันการลบ',
          style: TextStyle(fontFamily: 'panallure_regular', fontSize: 22),
        ),
        content: Text(
          'คุณต้องการลบ "${goals[index]['title']}" ใช่หรือไม่?',
          style: TextStyle(fontFamily: 'panallure_regular', fontSize: 18),
          textAlign: TextAlign.center,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 100,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.deepPurple),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'ยกเลิก',
                    style: TextStyle(fontFamily: 'panallure_regular', fontSize: 16, color: Colors.deepPurple),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              SizedBox(
                width: 100,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.red),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  onPressed: () {
                    setState(() {
                      goals.removeAt(index);
                    });
                    saveGoalsToPrefs();
                    Navigator.pop(context);
                  },
                  child: const Text(
                    'ลบ',
                    style: TextStyle(fontFamily: 'panallure_regular', fontSize: 16, color: Colors.red),
                  ),
                ),
              ),
            ],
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
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset('assets/images/dashboard_bg.png', fit: BoxFit.cover),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      GestureDetector(
                        onTap: _goToAddGoal,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.9),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.black, width: 1.5),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          child: Row(
                            children: const [
                              Text('ตั้งเป้าหมาย', style: TextStyle(fontFamily: 'panallure_regular', fontSize: 18)),
                              SizedBox(width: 8),
                              Icon(Icons.add, size: 20),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  Expanded(
                    child: goals.isEmpty
                        ? const Center(
                      child: Text(
                        'ยังไม่มีเป้าหมาย',
                        style: TextStyle(fontFamily: 'panallure_regular', fontSize: 18),
                      ),
                    )
                        : ListView.separated(
                      itemCount: goals.length,
                      separatorBuilder: (_, __) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Divider(color: Colors.black, thickness: 1.5, indent: 30, endIndent: 30),
                      ),
                      itemBuilder: (context, index) {
                        final goal = goals[index];
                        final progress = goal['progress'] as int;
                        final total = goal['total'] as int;
                        final percent = (progress / total * 100).clamp(0, 100).toStringAsFixed(0);

                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    goal['title'].toString(),
                                    style: TextStyle(fontFamily: 'panallure_regular', fontSize: 18 * fontScale),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                                    onPressed: () => _removeGoalWithConfirm(index),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Stack(
                                alignment: Alignment.center,
                                children: [
                                  Container(
                                    height: 26,
                                    decoration: BoxDecoration(
                                      border: Border.all(color: Colors.red, width: 2),
                                      borderRadius: BorderRadius.circular(40),
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(40),
                                      child: LinearProgressIndicator(
                                        value: progress / total,
                                        backgroundColor: Colors.white,
                                        valueColor: AlwaysStoppedAnimation(Colors.green),
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '$percent%',
                                    style: const TextStyle(fontFamily: 'panallure_regular', color: Colors.black),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '$progress/$total',
                                style: TextStyle(fontFamily: 'panallure_regular', fontSize: 14 * fontScale),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 80),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const NotePage()));
        },
        backgroundColor: Colors.white,
        shape: const CircleBorder(side: BorderSide(width: 2, color: Colors.black)),
        child: const Icon(Icons.add, color: Colors.black),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        color: Colors.lightBlue[100],
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.calendar_today_outlined),
                onPressed: () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const DashboardPage()));
                },
              ),
              IconButton(
                icon: const Icon(Icons.bar_chart),
                onPressed: () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const BarChartPage()));
                },
              ),
              const SizedBox(width: 48),
              IconButton(
                icon: const Icon(Icons.sticky_note_2_outlined),
                onPressed: () {}, // หน้านี้
              ),
              IconButton(
                icon: const Icon(Icons.person_outline),
                onPressed: () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfilePage()));
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
