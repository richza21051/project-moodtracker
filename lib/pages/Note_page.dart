import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'Dashboard_page.dart';

class NotePage extends StatefulWidget {
  const NotePage({super.key});

  @override
  State<NotePage> createState() => _NotePageState();
}

class _NotePageState extends State<NotePage> {
  DateTime selectedDate = DateTime.now();
  TimeOfDay selectedTime = TimeOfDay.now();
  List<String> selectedGoals = [];
  bool isGoalExpanded = false;
  String selectedMood = '';
  final noteController = TextEditingController();
  final titleController = TextEditingController();

  List<String> goals = [];

  final emojis = [
    {'path': 'assets/images/normalemoji.png', 'value': 'ปกติ'},
    {'path': 'assets/images/happyemoji.png', 'value': 'สุข'},
    {'path': 'assets/images/adnormalemoji.png', 'value': 'เศร้า'},
    {'path': 'assets/images/depressemoji.png', 'value': 'เครียด'},
  ];

  // ====== session keys กลาง (ตั้งค่าในหน้า Login/Guest) ======
  static const _kUserEmail = 'user_email';
  static const _kIsGuest   = 'isGuest';

  String _normalize(String s) => s.trim().toLowerCase();

  // ====== สร้างคีย์ต่อผู้ใช้ ======
  String _notesKeyForUser(String emailOrGuest) {
    final key = (emailOrGuest.isEmpty ? 'guest' : emailOrGuest).toLowerCase();
    return 'notes_$key'; // เก็บเป็น StringList ของ JSON string (หนึ่งรายการต่อหนึ่งโน้ต)
  }

  String _goalsKeyForUser(String emailOrGuest) {
    final key = (emailOrGuest.isEmpty ? 'guest' : emailOrGuest).toLowerCase();
    return 'goals_$key'; // เก็บเป็น String (JSON array ของ goals)
  }

  Future<String> _getCurrentEmailOrGuest() async {
    final prefs = await SharedPreferences.getInstance();
    final isGuest = prefs.getBool(_kIsGuest) ?? true;
    final email = prefs.getString(_kUserEmail);
    return isGuest ? 'guest' : _normalize(email ?? 'guest');
  }

  // ====== migrate คีย์เก่า -> คีย์ผู้ใช้ ======
  Future<void> _migrateOldGoalsIfNeeded(SharedPreferences prefs, String goalsKey) async {
    final old = prefs.getString('goals'); // เดิมเก็บรวมแบบ String(JSON)
    final cur = prefs.getString(goalsKey);
    if (old != null && old.isNotEmpty && (cur == null || cur.isEmpty)) {
      await prefs.setString(goalsKey, old);
      await prefs.remove('goals');
    }
  }

  Future<void> _migrateOldNotesIfNeeded(SharedPreferences prefs, String notesKey) async {
    // เดิมบางโปรเจกต์เก็บ notes รวมแบบ StringList('notes') โดยแต่ละ item เป็น JSON ของ note
    final legacyList = prefs.getStringList('notes');
    final curList = prefs.getStringList(notesKey);

    if (legacyList != null && legacyList.isNotEmpty && (curList == null || curList.isEmpty)) {
      await prefs.setStringList(notesKey, legacyList);
      await prefs.remove('notes');
    }
  }

  @override
  void initState() {
    super.initState();
    _initLoad();
  }

  Future<void> _initLoad() async {
    // โหลด goals (ของผู้ใช้ปัจจุบัน) + migrate ถ้ามีของเก่า
    await loadGoals();
    // ไม่มีการโหลด notes ที่นี่เพราะหน้านี้เป็นหน้า "สร้างบันทึก" (ไม่ได้แสดงรายการโน้ต)
  }

  Future<void> loadGoals() async {
    final prefs = await SharedPreferences.getInstance();
    final emailOrGuest = await _getCurrentEmailOrGuest();
    final goalsKey = _goalsKeyForUser(emailOrGuest);

    // migrate จากคีย์รวมเก่า ถ้ายังมี
    await _migrateOldGoalsIfNeeded(prefs, goalsKey);

    final data = prefs.getString(goalsKey);
    if (data != null && data.isNotEmpty) {
      final decoded = jsonDecode(data) as List;
      final loadedGoals = decoded
          .map<Map<String, dynamic>>((e) => Map<String, dynamic>.from(e))
          .map((g) => (g['title'] ?? g['goal'] ?? '').toString())
          .where((t) => t.isNotEmpty)
          .toList();
      setState(() {
        goals = loadedGoals;
        selectedGoals = [];
      });
    } else {
      setState(() {
        goals = [];
        selectedGoals = [];
      });
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2023),
      lastDate: DateTime(2030),
      locale: const Locale('th', 'TH'),
    );
    if (picked != null) {
      setState(() { selectedDate = picked; });
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: selectedTime);
    if (picked != null) {
      setState(() { selectedTime = picked; });
    }
  }

  String _monthName(int month) {
    const thaiMonths = ['มกราคม','กุมภาพันธ์','มีนาคม','เมษายน','พฤษภาคม','มิถุนายน','กรกฎาคม','สิงหาคม','กันยายน','ตุลาคม','พฤศจิกายน','ธันวาคม'];
    return thaiMonths[month - 1];
  }

  Future<void> _saveNote() async {
    if (selectedMood.isEmpty) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('ยังไม่ได้เลือกอารมณ์'),
          content: const Text('ไหนช่วยบอกหน่อยอารมณ์ของคุณวันนี้เป็นยังไง?'),
          actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('ตกลง'))],
        ),
      );
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final emailOrGuest = await _getCurrentEmailOrGuest();

    // (1) อัปเดต progress ของ goals ของผู้ใช้ปัจจุบัน
    final goalsKey = _goalsKeyForUser(emailOrGuest);
    final goalsData = prefs.getString(goalsKey);
    if (goalsData != null && goalsData.isNotEmpty && selectedGoals.isNotEmpty) {
      final updatedGoals = (jsonDecode(goalsData) as List)
          .map<Map<String, dynamic>>((e) => Map<String, dynamic>.from(e))
          .toList();

      for (var goal in updatedGoals) {
        final title = (goal['title'] ?? goal['goal'] ?? '').toString();
        if (selectedGoals.contains(title)) {
          final cur = (goal['progress'] is int)
              ? goal['progress'] as int
              : int.tryParse('${goal['progress'] ?? 0}') ?? 0;
          final total = (goal['total'] is int)
              ? goal['total'] as int
              : int.tryParse('${goal['total'] ?? 0}') ?? 0;
          final next = cur + 1;
          goal['progress'] = (total > 0 && next > total) ? total : next;
        }
      }
      await prefs.setString(goalsKey, jsonEncode(updatedGoals));
    }

    // (2) รวมวัน-เวลา
    final noteDateTime = DateTime(
      selectedDate.year, selectedDate.month, selectedDate.day,
      selectedTime.hour, selectedTime.minute,
    );

    // (3) หา emoji path แบบปลอดภัย (มี default)
    final emojiMap = emojis.firstWhere(
          (e) => e['value'] == selectedMood,
      orElse: () => {'path': 'assets/images/normalemoji.png'},
    );
    final String emojiPath = emojiMap['path'] as String;

    // (4) payload ของโน้ต
    final Map<String, dynamic> noteData = {
      'date'     : noteDateTime.toIso8601String(),
      'title'    : titleController.text,
      'note'     : noteController.text,
      'mood'     : selectedMood,
      'emojiPath': emojiPath,
      'time'     : DateFormat('HH:mm').format(noteDateTime),
      'goals'    : selectedGoals,
    };

    // (5) บันทึกโน้ตลงคีย์ของผู้ใช้
    final notesKey = _notesKeyForUser(emailOrGuest);
    await _migrateOldNotesIfNeeded(prefs, notesKey); // migrate คีย์เก่า → คีย์ผู้ใช้
    final allNotes = prefs.getStringList(notesKey) ?? [];
    allNotes.add(jsonEncode(noteData));
    await prefs.setStringList(notesKey, allNotes);

    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const DashboardPage()));
  }



  @override
  Widget build(BuildContext context) {
    final thaiDate = "${selectedDate.day} ${_monthName(selectedDate.month)} ${selectedDate.year + 543}";
    final time = selectedTime.format(context);

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(child: Image.asset('assets/images/dashboard_bg.png', fit: BoxFit.cover)),
          SafeArea(
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context)),
                          const Expanded(
                            child: Text(
                              "วันนี้เป็นยังไงบ้าง?",
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'PANAllure'),
                            ),
                          ),
                          const SizedBox(width: 48),
                        ],
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.calendar_month, size: 16),
                          const SizedBox(width: 4),
                          Text(
                            "วันนี้, $thaiDate $time",
                            style: const TextStyle(fontSize: 12, fontFamily: 'PANAllure'),
                          ),
                          IconButton(
                            icon: const Icon(Icons.arrow_drop_down, size: 20),
                            onPressed: () async { await _pickDate(); await _pickTime(); },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("เป้าหมาย", style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'PANAllure')),
                        const SizedBox(height: 8),

                        if (goals.isEmpty)
                          const Text("ยังไม่มีเป้าหมาย", style: TextStyle(fontFamily: 'PANAllure'))
                        else ...[
                          GestureDetector(
                            onTap: () => setState(() => isGoalExpanded = !isGoalExpanded),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.9),
                                border: Border.all(color: Colors.black),
                                borderRadius: BorderRadius.circular(24),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      selectedGoals.isEmpty ? 'วันนี้คุณทำอะไรไปบ้าง' : selectedGoals.join(', '),
                                      style: const TextStyle(fontFamily: 'PANAllure', fontSize: 14),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Icon(isGoalExpanded ? Icons.arrow_drop_up : Icons.arrow_drop_down),
                                ],
                              ),
                            ),
                          ),
                          if (isGoalExpanded)
                            Container(
                              constraints: const BoxConstraints(maxHeight: 150),
                              margin: const EdgeInsets.only(top: 8),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.9),
                                border: Border.all(color: Colors.black),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.all(8),
                                child: Column(
                                  children: goals.map((goal) {
                                    final isSelected = selectedGoals.contains(goal);
                                    return GestureDetector(
                                      onTap: () {
                                        setState(() {
                                          if (isSelected) {
                                            selectedGoals.remove(goal);
                                          } else {
                                            selectedGoals.add(goal);
                                          }
                                        });
                                      },
                                      child: Container(
                                        margin: const EdgeInsets.only(bottom: 4),
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: isSelected ? Colors.green.withOpacity(0.2) : Colors.transparent,
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                goal,
                                                style: const TextStyle(fontFamily: 'PANAllure', fontSize: 14),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            Icon(
                                              isSelected ? Icons.check_circle : Icons.circle_outlined,
                                              color: isSelected ? Colors.green : Colors.grey,
                                              size: 20,
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ),
                            ),
                        ],

                        const SizedBox(height: 16),

                        SizedBox(
                          height: 50,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: emojis.map((emoji) {
                              return Flexible(
                                child: GestureDetector(
                                  onTap: () => setState(() => selectedMood = emoji['value']!),
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    child: Opacity(
                                      opacity: selectedMood == emoji['value'] ? 1.0 : 0.4,
                                      child: Image.asset(emoji['path']!, height: 40, width: 40, fit: BoxFit.contain),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),

                        const SizedBox(height: 16),

                        const Text("โนดหน่อยมั้ย?", style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'PANAllure')),
                        const SizedBox(height: 8),

                        Container(
                          height: 45,
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.black),
                            borderRadius: BorderRadius.circular(16),
                            color: Colors.pink[100],
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: TextField(
                            controller: titleController,
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              hintText: "หัวข้อ...",
                              hintStyle: TextStyle(fontFamily: 'PANAllure'),
                            ),
                            style: const TextStyle(fontFamily: 'PANAllure'),
                          ),
                        ),

                        const SizedBox(height: 12),

                        Container(
                          height: MediaQuery.of(context).size.height * 0.25,
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.black),
                            borderRadius: BorderRadius.circular(16),
                            color: Colors.pink[100],
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          child: TextField(
                            controller: noteController,
                            maxLines: null,
                            expands: true,
                            textAlignVertical: TextAlignVertical.top,
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              hintText: "เขียนตรงนี้...",
                              hintStyle: TextStyle(fontFamily: 'PANAllure'),
                            ),
                            style: const TextStyle(fontFamily: 'PANAllure'),
                          ),
                        ),

                        const SizedBox(height: 16),

                        Align(
                          alignment: Alignment.centerRight,
                          child: ElevatedButton.icon(
                            onPressed: _saveNote,
                            icon: const Icon(Icons.edit, size: 18),
                            label: const Text("บันทึก", style: TextStyle(fontFamily: 'PANAllure')),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFE9A2A3),
                              foregroundColor: Colors.black,
                              shadowColor: Colors.black45,
                              elevation: 5,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                                side: const BorderSide(color: Colors.black),
                              ),
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
