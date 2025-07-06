import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:intl/intl.dart';
import 'Note_page.dart';

class DiaryPage extends StatefulWidget {
  const DiaryPage({super.key});

  @override
  State<DiaryPage> createState() => _DiaryPageState();
}

class _DiaryPageState extends State<DiaryPage> {
  List<Map<String, dynamic>> allNotes = [];

  @override
  void initState() {
    super.initState();
    loadNotes();
  }

  Future<void> loadNotes() async {
    final prefs = await SharedPreferences.getInstance();
    final storedNotes = prefs.getStringList('notes') ?? [];
    final decodedNotes = storedNotes.map((e) => jsonDecode(e) as Map<String, dynamic>).toList();
    setState(() => allNotes = decodedNotes);
  }

  String formatThaiDate(String dateStr) {
    final date = DateTime.parse(dateStr);
    const thaiMonths = [
      'มกราคม', 'กุมภาพันธ์', 'มีนาคม', 'เมษายน', 'พฤษภาคม', 'มิถุนายน',
      'กรกฎาคม', 'สิงหาคม', 'กันยายน', 'ตุลาคม', 'พฤศจิกายน', 'ธันวาคม'
    ];
    return '${date.day} ${thaiMonths[date.month - 1]} ${date.year + 543}';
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
            child: Image.asset(
              'assets/images/dashboard_bg.png',
              fit: BoxFit.cover,
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back),
                        onPressed: () => Navigator.pop(context),
                      ),
                      const Expanded(
                        child: Text(
                          'ไดอารี่ของฉัน',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, fontFamily: 'panallure_regular'),
                        ),
                      ),
                      const SizedBox(width: 48),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView.builder(
                    itemCount: allNotes.length,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    itemBuilder: (context, index) {
                      final note = allNotes[index];
                      return Stack(
                        children: [
                          Container(
                            margin: const EdgeInsets.symmetric(vertical: 12),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.95),
                              border: Border.all(color: Colors.black12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    if (note['emojiPath'] != null)
                                      Padding(
                                        padding: const EdgeInsets.only(right: 8),
                                        child: Image.asset(note['emojiPath'], height: 50),
                                      ),
                                    Text(note['mood'] ?? '', style: TextStyle(fontFamily: 'panallure_regular', fontSize: 20 * fontScale)),
                                    const Spacer(),
                                    Text(formatThaiDate(note['date']), style: const TextStyle(fontSize: 13, fontFamily: 'panallure_regular')),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(note['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontFamily: 'panallure_regular')),
                                const SizedBox(height: 6),
                                Text(note['note'] ?? '', style: const TextStyle(fontFamily: 'panallure_regular')),
                                const SizedBox(height: 12),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    Container(
                                      margin: const EdgeInsets.symmetric(horizontal: 4),
                                      child: OutlinedButton(
                                        onPressed: () {},
                                        style: OutlinedButton.styleFrom(
                                          backgroundColor: Colors.redAccent,
                                          foregroundColor: Colors.white,
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                                        ),
                                        child: const Text('ลบ', style: TextStyle(fontFamily: 'panallure_regular')),
                                      ),
                                    ),
                                    Container(
                                      margin: const EdgeInsets.symmetric(horizontal: 4),
                                      child: OutlinedButton(
                                        onPressed: () {},
                                        style: OutlinedButton.styleFrom(
                                          backgroundColor: Colors.yellow[600],
                                          foregroundColor: Colors.black,
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                                        ),
                                        child: const Text('แก้ไข', style: TextStyle(fontFamily: 'panallure_regular')),
                                      ),
                                    ),
                                  ],
                                )
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const NotePage()));
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('เพิ่มบันทึกใหม่', style: TextStyle(fontFamily: 'panallure_regular')),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.pink[50],
                      side: const BorderSide(color: Colors.black),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    ),
                  ),
                )
              ],
            ),
          ),
        ],
      ),
    );
  }
}
