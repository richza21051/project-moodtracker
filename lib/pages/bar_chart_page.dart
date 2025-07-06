import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

import 'Dashboard_page.dart';
import 'Profile_page.dart';
import 'Goal_page.dart';
import 'Note_page.dart';

class BarChartPage extends StatefulWidget {
  const BarChartPage({super.key});

  @override
  State<BarChartPage> createState() => _BarChartPageState();
}

class _BarChartPageState extends State<BarChartPage> {
  bool isWeekly = true;
  bool isLineChart = false;
  DateTime selectedDate = DateTime.now();
  Map<String, int> moodCounts = {
    'assets/images/happyemoji.png': 0,
    'assets/images/normalemoji.png': 0,
    'assets/images/depressemoji.png': 0,
    'assets/images/adnormalemoji.png': 0,
  };

  @override
  void initState() {
    super.initState();
    loadMoodData();
  }

  Future<void> loadMoodData() async {
    final prefs = await SharedPreferences.getInstance();
    final allNotes = prefs.getStringList('notes') ?? [];
    final now = selectedDate;
    final start = isWeekly ? now.subtract(Duration(days: now.weekday - 1)) : DateTime(now.year, now.month, 1);
    final end = isWeekly ? start.add(const Duration(days: 6)) : DateTime(now.year, now.month + 1, 0);

    final filteredNotes = allNotes
        .map((e) => jsonDecode(e) as Map<String, dynamic>)
        .where((note) {
      final date = DateTime.tryParse(note['date'] ?? '') ?? now;
      return date.isAfter(start.subtract(const Duration(days: 1))) && date.isBefore(end.add(const Duration(days: 1)));
    }).toList();

    final counts = {
      'assets/images/happyemoji.png': 0,
      'assets/images/normalemoji.png': 0,
      'assets/images/depressemoji.png': 0,
      'assets/images/adnormalemoji.png': 0,
    };

    for (var note in filteredNotes) {
      final path = note['emojiPath'];
      if (counts.containsKey(path)) {
        counts[path] = (counts[path] ?? 0) + 1;
      }
    }

    setState(() {
      moodCounts = counts;
    });
  }

  void _selectMonthYear(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      locale: const Locale('th', 'TH'),
    );
    if (picked != null) {
      setState(() {
        selectedDate = picked;
      });
      loadMoodData();
    }
  }

  Widget buildBarChart() {
    final moods = moodCounts.keys.toList();
    return BarChart(
      key: const ValueKey('bar'),
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: (moodCounts.values.reduce((a, b) => a > b ? a : b)).toDouble() + 1,
        barTouchData: BarTouchData(enabled: true),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, _) {
                final index = value.toInt();
                final label = {
                  'assets/images/happyemoji.png': 'สุข',
                  'assets/images/normalemoji.png': 'ปกติ',
                  'assets/images/depressemoji.png': 'เศร้า',
                  'assets/images/adnormalemoji.png': 'เครียด',
                }[moodCounts.keys.toList()[index]];
                return Text(label ?? '');
              },
            ),
          ),
        ),
        barGroups: List.generate(moodCounts.length, (index) {
          final count = moodCounts.values.toList()[index];
          return BarChartGroupData(
            x: index,
            barRods: [
              BarChartRodData(
                toY: count.toDouble(),
                width: 20,
                color: Colors.pinkAccent,
                borderRadius: BorderRadius.circular(4),
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget buildLineChart() {
    final moods = moodCounts.keys.toList();
    return LineChart(
      key: const ValueKey('line'),
      LineChartData(
        minY: 0,
        maxY: (moodCounts.values.reduce((a, b) => a > b ? a : b)).toDouble() + 1,
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, _) {
                final index = value.toInt();
                final path = index < moods.length ? moods[index] : null;
                final label = {
                  'assets/images/happyemoji.png': 'สุข',
                  'assets/images/normalemoji.png': 'ปกติ',
                  'assets/images/depressemoji.png': 'เศร้า',
                  'assets/images/adnormalemoji.png': 'เครียด',
                }[path];
                return Text(label ?? '');
              },
            ),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            isCurved: true,
            barWidth: 4,
            color: Colors.pinkAccent,
            dotData: FlDotData(show: true),
            spots: List.generate(moods.length, (index) {
              final count = moodCounts[moods[index]]!;
              return FlSpot(index.toDouble(), count.toDouble());
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildIconButton({
    required IconData icon,
    required bool isActive,
    VoidCallback? onTap,
    bool isEnabled = true,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: GestureDetector(
        onTap: isEnabled ? onTap : null,
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: isActive ? Colors.grey[300] : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            color: isEnabled ? Colors.black : Colors.grey[400],
          ),
        ),
      ),
    );
  }

  Widget buildChartTypeToggle() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      margin: const EdgeInsets.only(top: 16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.9),
        border: Border.all(color: Colors.black),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Text(
                DateFormat('d MMMM yyyy', 'th_TH')
                    .format(selectedDate)
                    .replaceAll('${selectedDate.year}', '${selectedDate.year + 543}'),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => _selectMonthYear(context),
                child: const Icon(Icons.calendar_today, size: 20),
              ),
            ],
          ),
          Row(
            children: [
              _buildIconButton(
                icon: Icons.show_chart,
                isActive: isLineChart,
                onTap: () => setState(() => isLineChart = true),
              ),
              _buildIconButton(
                icon: Icons.bar_chart,
                isActive: !isLineChart,
                onTap: () => setState(() => isLineChart = false),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = moodCounts.values.fold<int>(0, (a, b) => a + b);
    final moodPercent = moodCounts.map((k, v) => MapEntry(k, total == 0 ? 0 : (v * 100 ~/ total)));

    return Scaffold(
      backgroundColor: const Color(0xFFFDEBE4),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 240,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(40),
                      border: Border.all(color: Colors.black),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              setState(() => isWeekly = true);
                              loadMoodData();
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                color: isWeekly ? const Color(0xFFF9CAD5) : Colors.transparent,
                                borderRadius: BorderRadius.circular(40),
                              ),
                              child: const Center(child: Text("Weekly", style: TextStyle(fontWeight: FontWeight.bold))),
                            ),
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              setState(() => isWeekly = false);
                              loadMoodData();
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                color: !isWeekly ? const Color(0xFFF9CAD5) : Colors.transparent,
                                borderRadius: BorderRadius.circular(40),
                              ),
                              child: const Center(child: Text("Monthly", style: TextStyle(fontWeight: FontWeight.bold))),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              buildChartTypeToggle(),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.red),
                  borderRadius: BorderRadius.circular(16),
                  color: Colors.white,
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: moodCounts.keys.map((path) => Image.asset(path, height: 50)).toList(),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: moodPercent.values.map((p) => Text("$p%", style: const TextStyle(fontSize: 16))).toList(),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(flex: moodPercent.values.elementAt(0), child: Container(height: 12, color: Colors.green)),
                        Expanded(flex: moodPercent.values.elementAt(1), child: Container(height: 12, color: Colors.orange)),
                        Expanded(flex: moodPercent.values.elementAt(2), child: Container(height: 12, color: Colors.blue)),
                        Expanded(flex: moodPercent.values.elementAt(3), child: Container(height: 12, color: Colors.purple)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      '"ช่วงนี้คุณดูตื่นเต้นนะ อย่าลืมหาเวลาดูแลตัวเองล่ะ"',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Container(
                height: 240,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.black),
                  borderRadius: BorderRadius.circular(16),
                  color: Colors.white,
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 500),
                  child: isLineChart ? buildLineChart() : buildBarChart(),
                ),
              ),
            ],
          ),
        ),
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
                onPressed: () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const GoalPage()));
                },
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
