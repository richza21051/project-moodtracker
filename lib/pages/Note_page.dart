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
  List<String> selectedGoals = [];
  bool isGoalExpanded = false;
  String selectedMood = '';
  final noteController = TextEditingController();
  final titleController = TextEditingController();

  List<String> goals = [];
  final emojis = [
    {'path': 'assets/images/happyemoji.png', 'value': 'สุข'},
    {'path': 'assets/images/normalemoji.png', 'value': 'ปกติ'},
    {'path': 'assets/images/depressemoji.png', 'value': 'เศร้า'},
    {'path': 'assets/images/adnormalemoji.png', 'value': 'เครียด'},
  ];

  @override
  void initState() {
    super.initState();
    loadGoals();
  }

  Future<void> loadGoals() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString('goals');
    if (data != null) {
      final decoded = jsonDecode(data) as List;
      final loadedGoals = decoded.map((g) => g['title'].toString()).toList();
      setState(() {
        goals = loadedGoals;
        if (goals.isNotEmpty) {
          selectedGoals = [goals.first];
        }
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
    if (picked != null && picked != selectedDate) {
      setState(() {
        selectedDate = picked;
      });
    }
  }

  String _monthName(int month) {
    const thaiMonths = [
      'มกราคม', 'กุมภาพันธ์', 'มีนาคม', 'เมษายน', 'พฤษภาคม', 'มิถุนายน',
      'กรกฎาคม', 'สิงหาคม', 'กันยายน', 'ตุลาคม', 'พฤศจิกายน', 'ธันวาคม'
    ];
    return thaiMonths[month - 1];
  }

  @override
  Widget build(BuildContext context) {
    final thaiDate = "${selectedDate.day} ${_monthName(selectedDate.month)} ${selectedDate.year + 543}";
    final time = DateFormat('HH:mm').format(DateTime.now());

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset('assets/images/dashboard_bg.png', fit: BoxFit.cover),
          ),
          SafeArea(
            child: SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: MediaQuery.of(context).size.height,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.arrow_back),
                            onPressed: () => Navigator.pop(context),
                          ),
                          const Expanded(
                            child: Text(
                              "วันนี้เป็นยังไงบ้าง?",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'panallure_regular',
                              ),
                            ),
                          ),
                          const SizedBox(width: 48),
                        ],
                      ),
                      const SizedBox(height: 8),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.calendar_month, size: 20),
                          const SizedBox(width: 6),
                          Text(
                            "วันนี้ , $thaiDate",
                            style: const TextStyle(fontSize: 16, fontFamily: 'panallure_regular'),
                          ),
                          IconButton(
                            icon: const Icon(Icons.arrow_drop_down),
                            onPressed: _pickDate,
                          ),
                        ],
                      ),
                      Center(
                        child: Text(
                          time,
                          style: const TextStyle(fontSize: 16, fontFamily: 'panallure_regular'),
                        ),
                      ),
                      const SizedBox(height: 16),

                      const Text("เป้าหมาย", style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'panallure_regular')),
                      const SizedBox(height: 8),

                      if (goals.isEmpty)
                        const Text("ยังไม่มีเป้าหมาย", style: TextStyle(fontFamily: 'panallure_regular'))
                      else ...[
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              isGoalExpanded = !isGoalExpanded;
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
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
                                    selectedGoals.isEmpty ? 'เลือกเป้าหมาย' : selectedGoals.join(', '),
                                    style: const TextStyle(fontFamily: 'panallure_regular', fontSize: 16),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Icon(isGoalExpanded ? Icons.arrow_drop_up : Icons.arrow_drop_down),
                              ],
                            ),
                          ),
                        ),
                        if (isGoalExpanded)
                          Column(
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
                                  margin: const EdgeInsets.only(top: 8),
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.9),
                                    border: Border.all(color: Colors.black),
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(goal, style: const TextStyle(fontFamily: 'panallure_regular')),
                                      Icon(
                                        isSelected ? Icons.check_circle : Icons.circle_outlined,
                                        color: isSelected ? Colors.green : Colors.grey,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                      ],

                      const SizedBox(height: 20),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: emojis.map((emoji) {
                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                selectedMood = emoji['value']!;
                              });
                            },
                            child: Opacity(
                              opacity: selectedMood == emoji['value'] ? 1.0 : 0.4,
                              child: Image.asset(emoji['path']!, height: 50),
                            ),
                          );
                        }).toList(),
                      ),

                      const SizedBox(height: 20),

                      const Text("โนดหน่อยมั้ย?", style: TextStyle(fontWeight: FontWeight.bold, fontFamily: 'panallure_regular')),
                      const SizedBox(height: 8),

                      Container(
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
                            hintStyle: TextStyle(fontFamily: 'panallure_regular'),
                          ),
                          style: const TextStyle(fontFamily: 'panallure_regular'),
                        ),
                      ),

                      const SizedBox(height: 12),

                      Container(
                        height: 160,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.black),
                          borderRadius: BorderRadius.circular(16),
                          color: Colors.pink[100],
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: TextField(
                          controller: noteController,
                          maxLines: null,
                          expands: true,
                          textAlignVertical: TextAlignVertical.top,
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            hintText: "เขียนตรงนี้...",
                            hintStyle: TextStyle(fontFamily: 'panallure_regular'),
                          ),
                          style: const TextStyle(fontFamily: 'panallure_regular'),
                        ),
                      ),

                      const SizedBox(height: 20),

                      Align(
                        alignment: Alignment.centerRight,
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            final prefs = await SharedPreferences.getInstance();

                            // เพิ่ม progress เป้าหมาย
                            final goalsData = prefs.getString('goals');
                            if (goalsData != null) {
                              final decoded = jsonDecode(goalsData);
                              final updatedGoals = List<Map<String, dynamic>>.from(decoded);

                              for (var goal in updatedGoals) {
                                if (selectedGoals.contains(goal['title'])) {
                                  goal['progress'] = (goal['progress'] ?? 0) + 1;
                                  if (goal['progress'] > goal['total']) {
                                    goal['progress'] = goal['total'];
                                  }
                                }
                              }

                              await prefs.setString('goals', jsonEncode(updatedGoals));
                            }

                            // บันทึก note
                            final now = DateTime.now();
                            final noteData = {
                              'date': DateFormat('yyyy-MM-dd').format(selectedDate),
                              'title': titleController.text,
                              'note': noteController.text,
                              'mood': selectedMood,
                              'emojiPath': emojis.firstWhere((e) => e['value'] == selectedMood)['path'],
                              'time': DateFormat('HH:mm').format(now),
                              'goals': selectedGoals,
                            };

                            final allNotes = prefs.getStringList('notes') ?? [];
                            allNotes.add(jsonEncode(noteData));
                            await prefs.setStringList('notes', allNotes);

                            // แจ้งเตือน + กลับหน้า Dashboard
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('บันทึกสำเร็จ')),
                            );

                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(builder: (_) => const DashboardPage()),
                            );
                          },
                          icon: const Icon(Icons.edit),
                          label: const Text("บันทึก", style: TextStyle(fontFamily: 'panallure_regular')),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFE9A2A3),
                            foregroundColor: Colors.black,
                            shadowColor: Colors.black45,
                            elevation: 5,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                              side: const BorderSide(color: Colors.black),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}