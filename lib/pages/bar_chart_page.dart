import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

// ใช้ BottomBar กลาง
import '../widgets/app_bottom_bar.dart';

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
  bool isPieChart = false; // กราฟวงกลม
  DateTime selectedDate = DateTime.now();

  /// ---------- โมเดล & ข้อมูลอารมณ์แบบ List (คงลำดับถาวร) ----------
  /// ลำดับ: ปกติ → สุข → เศร้า → เครียด
  final List<MoodData> moods = [
    MoodData(
      key: 'normal',
      path: 'assets/images/normalemoji.png',
      label: 'ปกติ',
      color: Colors.orange,
      count: 0,
    ),
    MoodData(
      key: 'happy',
      path: 'assets/images/happyemoji.png',
      label: 'สุข',
      color: Colors.green,
      count: 0,
    ),
    MoodData(
      key: 'sad',
      path: 'assets/images/adnormalemoji.png', // ชื่อไฟล์ตามโปรเจกต์
      label: 'เศร้า',
      color: Colors.blue,
      count: 0,
    ),
    MoodData(
      key: 'stressed',
      path: 'assets/images/depressemoji.png', // ชื่อไฟล์ตามโปรเจกต์
      label: 'เครียด',
      color: Colors.purple,
      count: 0,
    ),
  ];

  /// แผนที่ชื่อไฟล์ → คีย์ / ค่าข้อความ → คีย์
  static const Map<String, String> _pathToKey = {
    'assets/images/normalemoji.png': 'normal',
    'assets/images/happyemoji.png': 'happy',
    'assets/images/adnormalemoji.png': 'sad',
    'assets/images/depressemoji.png': 'stressed',
  };

  static const Map<String, String> _valueToKey = {
    'ปกติ': 'normal',
    'สุข': 'happy',
    'เศร้า': 'sad',
    'เครียด': 'stressed',
  };

  @override
  void initState() {
    super.initState();
    loadMoodData();
  }

  /// ---------- Helpers ----------
  int indexOfMood(String key) => moods.indexWhere((m) => m.key == key);

  String? moodKeyFromPath(String path) => _pathToKey[path];

  DateTimeRange _rangeFor(DateTime base, {required bool weekly}) {
    if (weekly) {
      final start = base.subtract(Duration(days: base.weekday - 1)); // จันทร์
      final end = start.add(const Duration(days: 6)); // อาทิตย์
      return DateTimeRange(
        start: DateTime(start.year, start.month, start.day),
        end: DateTime(end.year, end.month, end.day, 23, 59, 59),
      );
    } else {
      final start = DateTime(base.year, base.month, 1);
      final end = DateTime(base.year, base.month + 1, 0, 23, 59, 59);
      return DateTimeRange(start: start, end: end);
    }
  }

  String formatThaiBuddhistDate(DateTime d) {
    final f = DateFormat('d MMM yyyy', 'th_TH');
    final s = f.format(d);
    final be = d.year + 543;
    final parts = s.split(' ');
    if (parts.isNotEmpty) parts[parts.length - 1] = be.toString();
    return parts.join(' ');
  }

  double niceMaxY(int maxCount) {
    if (maxCount <= 0) return 5.0;
    final steps = [1, 2, 5];
    double magnitude = 1;
    while (maxCount > magnitude * 5) {
      magnitude *= 10;
    }
    for (final s in steps) {
      final candidate = s * magnitude;
      if (maxCount <= candidate) return candidate.toDouble();
    }
    return (magnitude * 10).toDouble();
  }

  /// อ่าน note จากคีย์เดิม + คีย์ตามบัญชี (ถ้าใช้อยู่)
  Future<List<String>> _readAllNotes(SharedPreferences prefs) async {
    final legacy = prefs.getStringList('notes') ?? [];

    final email = (prefs.getString('user_email') ?? '').toLowerCase();
    final isGuest = prefs.getBool('isGuest') ?? false;
    final keyPerAccount =
        'notes_${isGuest ? 'guest' : (email.isEmpty ? 'guest' : email)}';
    final perAcc = prefs.getStringList(keyPerAccount) ?? [];

    final set = <String>{...legacy, ...perAcc};
    return set.toList();
  }

  /// ---------- โหลด/นับข้อมูล ----------
  Future<void> loadMoodData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final allNotes = await _readAllNotes(prefs);

      // รีเซ็ตตัวนับ
      for (final m in moods) {
        m.count = 0;
      }

      final rng = _rangeFor(selectedDate, weekly: isWeekly);

      for (final raw in allNotes) {
        Map<String, dynamic> note;
        try {
          note = jsonDecode(raw) as Map<String, dynamic>;
        } catch (_) {
          continue;
        }

        // วันที่
        final dateStr = (note['date'] as String?) ?? '';
        final date = DateTime.tryParse(dateStr);
        if (date == null) continue;

        final inRange = !date.isBefore(rng.start) && !date.isAfter(rng.end);
        if (!inRange) continue;

        // หาอารมณ์จาก emojiPath ก่อน
        String? key;
        final path = (note['emojiPath'] as String?) ?? '';
        if (path.isNotEmpty) key = moodKeyFromPath(path);

        // ถ้าไม่เจอ ลองจากข้อความ mood
        if (key == null || key.isEmpty) {
          final moodText = (note['mood'] ?? '').toString();
          if (moodText.isNotEmpty) key = _valueToKey[moodText];
        }

        if (key == null || key.isEmpty) continue;

        final idx = indexOfMood(key);
        if (idx >= 0) moods[idx].count++;
      }

      if (mounted) setState(() {});
    } catch (e) {
      // ignore: avoid_print
      print('Error loading mood data: $e');
    }
  }

  Future<void> _selectMonthYear(BuildContext context) async {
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
      await loadMoodData();
    }
  }

  /// ---------- ปุ่มไอคอน ----------
  Widget _buildIconButton({
    required IconData icon,
    required bool isActive,
    VoidCallback? onTap,
    bool isEnabled = true,
  }) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: GestureDetector(
        onTap: isEnabled ? onTap : null,
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: isActive ? cs.secondaryContainer : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: isActive ? cs.outline : cs.outlineVariant),
          ),
          child: Icon(
            icon,
            size: 18,
            color: isEnabled
                ? (isActive ? cs.onSecondaryContainer : cs.onSurfaceVariant)
                : cs.outlineVariant,
          ),
        ),
      ),
    );
  }

  /// ---------- กราฟแท่ง ----------
  Widget buildBarChart() {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    final maxCount = moods.fold<int>(0, (a, b) => a > b.count ? a : b.count);
    final maxY = niceMaxY(maxCount);
    final interval = maxY <= 5 ? 1.0 : (maxY / 5).ceilToDouble();

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: maxY,
        minY: 0,
        barTouchData: BarTouchData(
          enabled: true,
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final mood = moods[group.x.toInt()];
              return BarTooltipItem(
                '${mood.label}\n${mood.count} ครั้ง',
                (text.bodyMedium ?? const TextStyle())
                    .copyWith(color: Colors.white, fontWeight: FontWeight.bold),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: interval,
              getTitlesWidget: (value, meta) {
                if (value == value.toInt()) {
                  return Text(
                    '${value.toInt()}',
                    style: (text.bodySmall ?? const TextStyle())
                        .copyWith(color: cs.onSurface, fontWeight: FontWeight.bold),
                  );
                }
                return const SizedBox.shrink();
              },
              reservedSize: 36,
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                if (idx >= 0 && idx < moods.length) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      moods[idx].label,
                      style: (text.bodySmall ?? const TextStyle())
                          .copyWith(color: cs.onSurface, fontWeight: FontWeight.bold),
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
              reservedSize: 28,
            ),
          ),
        ),
        borderData: FlBorderData(
          show: true,
          border: Border.all(color: cs.outlineVariant),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: interval,
          getDrawingHorizontalLine: (value) {
            return FlLine(
              color: cs.outlineVariant,
              strokeWidth: 1,
            );
          },
        ),
        barGroups: List.generate(moods.length, (i) {
          final mood = moods[i];
          return BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: mood.count.toDouble(),
                width: 22,
                borderRadius: BorderRadius.circular(4),
                color: mood.color,
              ),
            ],
          );
        }),
      ),
    );
  }

  /// ---------- กราฟเส้น ----------
  Widget buildLineChart() {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    final maxCount = moods.fold<int>(0, (a, b) => a > b.count ? a : b.count);
    final maxY = niceMaxY(maxCount);
    final interval = maxY <= 5 ? 1.0 : (maxY / 5).ceilToDouble();

    return LineChart(
      LineChartData(
        minY: 0,
        maxY: maxY,
        lineTouchData: LineTouchData(
          enabled: true,
          touchTooltipData: LineTouchTooltipData(
            getTooltipItems: (touchedSpots) {
              return touchedSpots.map((spot) {
                final mood = moods[spot.x.toInt()];
                return LineTooltipItem(
                  '${mood.label}\n${mood.count} ครั้ง',
                  (text.bodyMedium ?? const TextStyle())
                      .copyWith(color: Colors.white, fontWeight: FontWeight.bold),
                );
              }).toList();
            },
          ),
        ),
        titlesData: FlTitlesData(
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: interval,
              getTitlesWidget: (value, meta) {
                if (value == value.toInt()) {
                  return Text(
                    '${value.toInt()}',
                    style: (text.bodySmall ?? const TextStyle())
                        .copyWith(color: cs.onSurface, fontWeight: FontWeight.bold),
                  );
                }
                return const SizedBox.shrink();
              },
              reservedSize: 36,
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                if (idx >= 0 && idx < moods.length) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      moods[idx].label,
                      style: (text.bodySmall ?? const TextStyle())
                          .copyWith(color: cs.onSurface, fontWeight: FontWeight.bold),
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
              reservedSize: 28,
            ),
          ),
        ),
        borderData: FlBorderData(
          show: true,
          border: Border.all(color: cs.outlineVariant),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: interval,
          getDrawingHorizontalLine: (value) {
            return FlLine(
              color: cs.outlineVariant,
              strokeWidth: 1,
            );
          },
        ),
        lineBarsData: [
          LineChartBarData(
            isCurved: true,
            barWidth: 4,
            color: cs.primary,
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, percent, barData, index) {
                final mood = moods[spot.x.toInt()];
                return FlDotCirclePainter(
                  radius: 6,
                  color: mood.color,
                  strokeWidth: 2,
                  strokeColor: cs.surface,
                );
              },
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [cs.primary.withOpacity(0.30), cs.primary.withOpacity(0.10)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            spots: List.generate(
              moods.length,
                  (i) => FlSpot(i.toDouble(), moods[i].count.toDouble()),
            ),
          ),
        ],
      ),
    );
  }

  /// ---------- กราฟวงกลม ----------
  Widget buildPieChart() {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final totalCount = moods.fold(0, (a, b) => a + b.count);

    if (totalCount == 0) {
      return Center(
        child: Text(
          'ยังไม่มีข้อมูลกราฟสำหรับช่วงนี้',
          style: (text.bodySmall ?? const TextStyle()).copyWith(color: cs.onSurfaceVariant),
        ),
      );
    }

    return PieChart(
      PieChartData(
        sections: moods.map((m) {
          final pct = totalCount == 0 ? 0 : (m.count * 100 / totalCount);
          return PieChartSectionData(
            value: m.count.toDouble(),
            color: m.color,
            title: '${pct.toStringAsFixed(0)}%',
            radius: 60,
            titleStyle: (text.bodySmall ?? const TextStyle())
                .copyWith(color: Colors.white, fontWeight: FontWeight.bold),
            badgeWidget: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 2),
                Text(
                  m.label,
                  style: (text.labelSmall ?? const TextStyle()).copyWith(color: cs.onSurface),
                ),
              ],
            ),
            badgePositionPercentageOffset: 1.2,
          );
        }).toList(),
        sectionsSpace: 2,
        centerSpaceRadius: 36,
      ),
    );
  }

  /// ---------- สลับชนิดกราฟ + แสดงวันที่เป็น พ.ศ. ----------
  Widget buildChartTypeToggle() {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: cs.surface,
        border: Border.all(color: cs.outline),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Text(
                formatThaiBuddhistDate(selectedDate),
                style: (text.bodySmall ?? const TextStyle())
                    .copyWith(fontWeight: FontWeight.bold, color: cs.onSurface),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => _selectMonthYear(context),
                child: Icon(Icons.calendar_today, size: 16, color: cs.onSurfaceVariant),
              ),
            ],
          ),
          Row(
            children: [
              // เส้น
              _buildIconButton(
                icon: Icons.show_chart,
                isActive: isLineChart && !isPieChart,
                onTap: () => setState(() {
                  isLineChart = true;
                  isPieChart = false;
                }),
              ),
              // แท่ง
              _buildIconButton(
                icon: Icons.bar_chart,
                isActive: !isLineChart && !isPieChart,
                onTap: () => setState(() {
                  isLineChart = false;
                  isPieChart = false;
                }),
              ),
              // วงกลม
              _buildIconButton(
                icon: Icons.pie_chart,
                isActive: isPieChart,
                onTap: () => setState(() {
                  isPieChart = true;
                  isLineChart = false;
                }),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    final int totalCount = moods.fold(0, (a, b) => a + b.count);
    final Map<String, int> moodPercent = {
      for (final m in moods) m.key: (totalCount == 0 ? 0 : (m.count * 100 ~/ totalCount))
    };

    return Scaffold(
      backgroundColor: cs.background,
      body: SafeArea(
        child: Column(
          children: [
            // Header Section: Weekly / Monthly
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 200,
                    height: 40,
                    decoration: BoxDecoration(
                      color: cs.surface,
                      borderRadius: BorderRadius.circular(40),
                      border: Border.all(color: cs.outline),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () async {
                              setState(() => isWeekly = true);
                              await loadMoodData();
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                color: isWeekly ? cs.secondaryContainer : Colors.transparent,
                                borderRadius: BorderRadius.circular(40),
                              ),
                              child: Center(
                                child: Text(
                                  "Weekly",
                                  style: (text.bodySmall ?? const TextStyle()).copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: isWeekly ? cs.onSecondaryContainer : cs.onSurface,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: () async {
                              setState(() => isWeekly = false);
                              await loadMoodData();
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                color: !isWeekly ? cs.secondaryContainer : Colors.transparent,
                                borderRadius: BorderRadius.circular(40),
                              ),
                              child: Center(
                                child: Text(
                                  "Monthly",
                                  style: (text.bodySmall ?? const TextStyle()).copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: !isWeekly ? cs.onSecondaryContainer : cs.onSurface,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Chart Type Toggle
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: buildChartTypeToggle(),
            ),

            // Mood Summary Section
            Padding(
              padding: const EdgeInsets.all(16),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  border: Border.all(color: cs.primary),
                  borderRadius: BorderRadius.circular(16),
                  color: cs.surface,
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: moods
                          .map((mood) => Image.asset(mood.path, height: 30))
                          .toList(),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: moods
                          .map((m) => Text(
                        "${moodPercent[m.key] ?? 0}%",
                        style: (text.bodySmall ?? const TextStyle())
                            .copyWith(color: cs.onSurface),
                      ))
                          .toList(),
                    ),
                    const SizedBox(height: 8),
                    // แถบสัดส่วนตามเปอร์เซ็นต์จริง
                    Row(
                      children: [
                        Expanded(
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final bars = <Widget>[];
                              for (final m in moods) {
                                final pct = moodPercent[m.key] ?? 0;
                                final w = totalCount == 0
                                    ? constraints.maxWidth / moods.length
                                    : constraints.maxWidth * (pct / 100);
                                bars.add(Container(
                                  width: w,
                                  height: 8,
                                  color: totalCount == 0
                                      ? Theme.of(context).colorScheme.surfaceVariant
                                      : m.color,
                                ));
                              }
                              return Row(
                                mainAxisSize: MainAxisSize.max,
                                children: bars,
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      totalCount == 0
                          ? '"ยังไม่มีข้อมูล mood ในช่วงนี้ เริ่มบันทึกกันเลย!"'
                          : '"ช่วงนี้คุณดูตื่นเต้นนะ อย่าลืมหาเวลาดูแลตัวเองล่ะ"',
                      textAlign: TextAlign.center,
                      style: (text.bodySmall ?? const TextStyle())
                          .copyWith(fontWeight: FontWeight.w600, color: cs.onSurface),
                    ),
                  ],
                ),
              ),
            ),

            // Chart Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                height: 250,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  border: Border.all(color: cs.outline),
                  borderRadius: BorderRadius.circular(16),
                  color: cs.surface,
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  transitionBuilder: (Widget child, Animation<double> animation) {
                    return FadeTransition(opacity: animation, child: child);
                  },
                  child: Container(
                    key: ValueKey(isPieChart ? 'pie' : isLineChart ? 'line' : 'bar'),
                    child: isPieChart
                        ? buildPieChart()
                        : isLineChart
                        ? buildLineChart()
                        : buildBarChart(),
                  ),
                ),
              ),
            ),

            const Spacer(),
          ],
        ),
      ),

      // FAB
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const NotePage()),
        ),
        backgroundColor: cs.surface,
        foregroundColor: cs.onSurface,
        shape: StadiumBorder(side: BorderSide(width: 1.5, color: cs.outline)),
        child: const Icon(Icons.add, size: 24),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,

      // ใช้ AppBottomBar กลาง
      bottomNavigationBar: AppBottomBar(
        currentIndex: 1, // Bar chart
        onDashboard: () => Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const DashboardPage()),
        ),
        onChart: () {}, // หน้าปัจจุบัน
        onGoal: () => Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const GoalPage()),
        ),
        onProfile: () => Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const ProfilePage()),
        ),
      ),
    );
  }
}

/// คลาสสำหรับเก็บข้อมูล mood แต่ละประเภท
class MoodData {
  final String key; // 'happy' | 'normal' | 'sad' | 'stressed'
  final String path;
  final String label;
  final Color color;
  int count;

  MoodData({
    required this.key,
    required this.path,
    required this.label,
    required this.color,
    required this.count,
  });
}
