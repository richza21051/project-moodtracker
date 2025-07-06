import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:intl/intl.dart';

import 'bar_chart_page.dart';
import 'Dashboard_page.dart';
import 'Profile_page.dart';
import 'Goal_page.dart';
import 'Note_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  DateTime selectedDay = DateTime.now();
  DateTime focusedDay = DateTime.now();
  List<Map<String, dynamic>> notesForSelectedDay = [];
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    loadNotesForDay(selectedDay);
  }

  void _onDaySelected(DateTime day, DateTime focus) {
    setState(() {
      selectedDay = day;
      focusedDay = focus;
    });
    loadNotesForDay(day);
  }

  Future<void> loadNotesForDay(DateTime day) async {
    final prefs = await SharedPreferences.getInstance();
    final allNotes = prefs.getStringList('notes') ?? [];
    final selectedDateStr = DateFormat('yyyy-MM-dd').format(day);

    final filtered = allNotes
        .map((e) => jsonDecode(e) as Map<String, dynamic>)
        .where((note) => note['date'] == selectedDateStr)
        .toList();

    setState(() {
      notesForSelectedDay = filtered;
    });
  }

  Future<void> _confirmDeleteNote(int index) async {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('ยืนยันการลบ', style: TextStyle(fontFamily: 'panallure_regular', fontSize: 22)),
        content: const Text('คุณต้องการลบบันทึกนี้หรือไม่?', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'panallure_regular')),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 100,
                height: 40,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.deepPurple),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('ยกเลิก', style: TextStyle(fontFamily: 'panallure_regular', fontSize: 16, color: Colors.deepPurple)),
                ),
              ),
              const SizedBox(width: 16),
              SizedBox(
                width: 100,
                height: 40,
                child: OutlinedButton(
                  onPressed: () async {
                    final prefs = await SharedPreferences.getInstance();
                    final allNotes = prefs.getStringList('notes') ?? [];
                    final selectedDateStr = DateFormat('yyyy-MM-dd').format(selectedDay);
                    allNotes.removeWhere((e) {
                      final note = jsonDecode(e);
                      return note['date'] == selectedDateStr && note['title'] == notesForSelectedDay[index]['title'];
                    });
                    await prefs.setStringList('notes', allNotes);
                    Navigator.pop(context);
                    loadNotesForDay(selectedDay);
                  },
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.red),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('ลบ', style: TextStyle(fontFamily: 'panallure_regular', fontSize: 16, color: Colors.red)),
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
        fit: StackFit.expand,
        children: [
          Image.asset('assets/images/dashboard_bg.png', fit: BoxFit.cover),
          SafeArea(
            child: ListView(
              controller: _scrollController,
              padding: EdgeInsets.zero,
              children: [
                SizedBox(height: 16 * scaleH),
                Center(
                  child: OutlinedButton(
                    onPressed: () {},
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      side: const BorderSide(width: 2, color: Colors.black),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      padding: EdgeInsets.symmetric(horizontal: 40 * scaleW, vertical: 10 * scaleH),
                    ),
                    child: Text("ช่วงนี้เป็นยังไงบ้าง", style: TextStyle(fontSize: 20 * fontScale, fontFamily: 'panallure_regular', color: Colors.black)),
                  ),
                ),
                SizedBox(height: 20 * scaleH),
                Container(
                  margin: EdgeInsets.symmetric(horizontal: 16 * scaleW),
                  padding: EdgeInsets.all(8 * scaleW),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(width: 2, color: Colors.black),
                  ),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onVerticalDragUpdate: (details) {
                      _scrollController.jumpTo(
                        _scrollController.offset - details.delta.dy,
                      );
                    },
                    child: NotificationListener<ScrollNotification>(
                      onNotification: (_) => true,
                      child: TableCalendar(
                        locale: 'th_TH',
                        firstDay: DateTime.utc(2020, 1, 1),
                        lastDay: DateTime.utc(2030, 12, 31),
                        focusedDay: focusedDay,
                        selectedDayPredicate: (day) => isSameDay(day, selectedDay),
                        onDaySelected: _onDaySelected,
                        headerStyle: HeaderStyle(
                          titleCentered: true,
                          formatButtonVisible: false,
                          titleTextStyle: TextStyle(fontFamily: 'panallure_regular', fontSize: 20, color: Colors.black),
                          leftChevronIcon: const Icon(Icons.chevron_left, color: Colors.black),
                          rightChevronIcon: const Icon(Icons.chevron_right, color: Colors.black),
                        ),
                        calendarStyle: CalendarStyle(
                          todayDecoration: const BoxDecoration(color: Colors.orange, shape: BoxShape.circle),
                          selectedDecoration: const BoxDecoration(color: Colors.pink, shape: BoxShape.circle),
                          defaultTextStyle: const TextStyle(fontFamily: 'panallure_regular', color: Colors.black),
                          weekendTextStyle: const TextStyle(color: Colors.red),
                        ),
                        daysOfWeekStyle: const DaysOfWeekStyle(
                          weekdayStyle: TextStyle(fontFamily: 'panallure_regular', color: Colors.black),
                          weekendStyle: TextStyle(fontFamily: 'panallure_regular', color: Colors.red),
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 20 * scaleH),
                Container(
                  margin: EdgeInsets.symmetric(horizontal: 32 * scaleW),
                  padding: EdgeInsets.all(16 * scaleW),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(width: 1.5, color: Colors.pinkAccent),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("🗓️ วันที่ ${_thaiDate(selectedDay)}", style: TextStyle(fontFamily: 'panallure_regular', fontSize: 16 * fontScale)),
                      const SizedBox(height: 8),
                      if (notesForSelectedDay.isEmpty)
                        const Text("ยังไม่มีบันทึกในวันนี้", style: TextStyle(fontFamily: 'panallure_regular'))
                      else
                        ...notesForSelectedDay.asMap().entries.map((entry) {
                          final index = entry.key;
                          final note = entry.value;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      if (note['emojiPath'] != null)
                                        Padding(
                                          padding: const EdgeInsets.only(right: 6),
                                          child: Image.asset(note['emojiPath'], height: 24),
                                        ),
                                      Text("อารมณ์: ${note['mood']}", style: TextStyle(fontFamily: 'panallure_regular', fontSize: 16 * fontScale)),
                                    ],
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                                    onPressed: () => _confirmDeleteNote(index),
                                  ),
                                ],
                              ),
                              Text("🎯 เป้าหมาย: ${(note['goals'] as List).join(', ')}", style: TextStyle(fontFamily: 'panallure_regular', fontSize: 16 * fontScale)),
                              Text("📝 หัวข้อ: ${note['title']}", style: TextStyle(fontFamily: 'panallure_regular', fontSize: 16 * fontScale)),
                              Text("⏰ เวลา: ${note['time']}", style: TextStyle(fontFamily: 'panallure_regular', fontSize: 16 * fontScale)),
                              const SizedBox(height: 12),
                            ],
                          );
                        }),
                    ],
                  ),
                ),
                SizedBox(height: 70 * scaleH),
              ],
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

  String _thaiDate(DateTime date) {
    const months = [
      'มกราคม', 'กุมภาพันธ์', 'มีนาคม', 'เมษายน', 'พฤษภาคม', 'มิถุนายน',
      'กรกฎาคม', 'สิงหาคม', 'กันยายน', 'ตุลาคม', 'พฤศจิกายน', 'ธันวาคม'
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year + 543}';
  }
}
