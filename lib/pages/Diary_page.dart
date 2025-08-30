import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'Note_page.dart';

enum ViewMode { week, month }

// ===== คีย์และตัวช่วยแยกข้อมูลตามผู้ใช้ =====
const _kUserEmail = 'user_email';
const _kIsGuest   = 'isGuest';

String _normalize(String s) => s.trim().toLowerCase();

Future<String> _getCurrentEmailOrGuest() async {
  final prefs = await SharedPreferences.getInstance();
  final isGuest = prefs.getBool(_kIsGuest) ?? true;
  final email = prefs.getString(_kUserEmail);
  return isGuest ? 'guest' : _normalize(email ?? 'guest');
}

String _notesKeyForUser(String emailOrGuest) {
  final key = _normalize(emailOrGuest.isEmpty ? 'guest' : emailOrGuest);
  return 'notes_$key';
}

/// ย้ายข้อมูลจากคีย์เก่า 'notes' → คีย์ใหม่ต่อผู้ใช้ (ครั้งเดียว)
Future<void> _migrateOldNotesIfNeeded(SharedPreferences prefs, String notesKey) async {
  final oldList = prefs.getStringList('notes');            // legacy
  final current = prefs.getStringList(notesKey) ?? [];
  if (oldList != null && oldList.isNotEmpty && current.isEmpty) {
    await prefs.setStringList(notesKey, oldList);
    // ไม่ลบคีย์เก่าเพื่อความเข้ากันได้
  }
}

class DiaryPage extends StatefulWidget {
  const DiaryPage({super.key});

  @override
  State<DiaryPage> createState() => _DiaryPageState();
}

class _DiaryPageState extends State<DiaryPage> {
  List<Map<String, dynamic>> allNotes = [];
  ViewMode selectedView = ViewMode.week;
  DateTime selectedDate = DateTime.now();

  // cache identity เพื่อใช้ซ้ำ
  String _identity = 'guest';

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    _identity = await _getCurrentEmailOrGuest();
    await loadNotes();
  }

  Future<void> loadNotes() async {
    final prefs = await SharedPreferences.getInstance();
    final notesKey = _notesKeyForUser(_identity);

    // migrate ครั้งแรกถ้าจำเป็น
    await _migrateOldNotesIfNeeded(prefs, notesKey);

    final storedNotes = prefs.getStringList(notesKey) ?? [];
    final decodedNotes = <Map<String, dynamic>>[];

    for (final s in storedNotes) {
      try {
        final m = jsonDecode(s) as Map<String, dynamic>;
        // กรองให้แสดงเฉพาะที่มีข้อความ หรือมีรูป
        final hasText = (m['note']?.toString().trim().isNotEmpty ?? false);
        final hasImage = (m['imagePath']?.toString().isNotEmpty ?? false);
        if (hasText || hasImage) decodedNotes.add(m);
      } catch (_) {}
    }

    // เรียงใหม่ล่าสุดก่อน
    decodedNotes.sort((a, b) {
      final ad = DateTime.tryParse(a['date']?.toString() ?? '') ?? DateTime(1970);
      final bd = DateTime.tryParse(b['date']?.toString() ?? '') ?? DateTime(1970);
      return bd.compareTo(ad);
    });

    if (!mounted) return;
    setState(() => allNotes = decodedNotes);
  }

  List<Map<String, dynamic>> get filteredNotes {
    return allNotes.where((note) {
      final noteDate = DateTime.tryParse(note['date'] ?? '') ?? DateTime(1970);

      if (selectedView == ViewMode.week) {
        final startOfWeek = selectedDate.subtract(Duration(days: selectedDate.weekday - 1));
        final endOfWeek = startOfWeek.add(const Duration(days: 6));
        return !noteDate.isBefore(startOfWeek) && !noteDate.isAfter(endOfWeek);
      } else {
        return noteDate.year == selectedDate.year && noteDate.month == selectedDate.month;
      }
    }).toList();
  }

  String formatTime(String dateStr) {
    final dt = DateTime.tryParse(dateStr) ?? DateTime.now();
    return DateFormat('HH:mm').format(dt);
  }

  String formatDate(String dateStr) {
    final dt = DateTime.tryParse(dateStr) ?? DateTime.now();
    return DateFormat('d MMMM yyyy', 'th').format(dt);
  }

  void _showNoteDialog(Map<String, dynamic> note) {
    final cs = Theme.of(context).colorScheme;
    final titleController = TextEditingController(text: note['title'] ?? '');
    final noteController  = TextEditingController(text: note['note'] ?? '');
    DateTime dateTime     = DateTime.tryParse(note['date'] ?? '') ?? DateTime.now();
    final originalDateStr = note['date']?.toString() ?? '';
    bool isEditing = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return Dialog(
          backgroundColor: cs.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
          child: StatefulBuilder(
            builder: (context, setState) {
              return Padding(
                padding: const EdgeInsets.all(16),
                child: SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.8),
                    child: IntrinsicHeight(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // header
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  if (note['emojiPath'] != null && note['emojiPath'].toString().isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(right: 8),
                                      child: Image.asset(note['emojiPath'], height: 28),
                                    ),
                                  if ((note['mood'] ?? '').toString().isNotEmpty)
                                    Text(
                                      note['mood'],
                                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: cs.onSurface),
                                    ),
                                ],
                              ),
                              IconButton(
                                icon: Icon(Icons.close, color: cs.onSurfaceVariant),
                                onPressed: () => Navigator.pop(context),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(formatDate(note['date'] ?? ''), style: TextStyle(fontSize: 14, color: cs.onSurface)),
                          Text('เวลา ${formatTime(note['date'] ?? '')}', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),

                          const SizedBox(height: 12),
                          TextField(controller: titleController, readOnly: !isEditing, decoration: const InputDecoration(labelText: 'หัวข้อ')),
                          const SizedBox(height: 8),
                          TextField(controller: noteController,  readOnly: !isEditing, decoration: const InputDecoration(labelText: 'เนื้อหา'), maxLines: null),

                          const SizedBox(height: 12),
                          Row(
                            children: [
                              if (isEditing)
                                ElevatedButton(
                                  onPressed: () async {
                                    final pickedDate = await showDatePicker(
                                      context: context,
                                      initialDate: dateTime,
                                      firstDate: DateTime(2000),
                                      lastDate: DateTime(2100),
                                      locale: const Locale('th', 'TH'),
                                    );
                                    if (pickedDate != null) {
                                      final pickedTime = await showTimePicker(
                                        context: context,
                                        initialTime: TimeOfDay.fromDateTime(dateTime),
                                      );
                                      if (pickedTime != null) {
                                        setState(() {
                                          dateTime = DateTime(
                                            pickedDate.year, pickedDate.month, pickedDate.day,
                                            pickedTime.hour, pickedTime.minute,
                                          );
                                        });
                                      }
                                    }
                                  },
                                  child: const Text('แก้ไขวันที่เวลา'),
                                )
                              else
                                const Spacer(),
                              const Spacer(),
                              ElevatedButton(
                                onPressed: () async {
                                  final prefs = await SharedPreferences.getInstance();
                                  final notesKey = _notesKeyForUser(_identity);
                                  final list = prefs.getStringList(notesKey) ?? [];

                                  if (isEditing) {
                                    // บันทึก
                                    note['title'] = titleController.text;
                                    note['note']  = noteController.text;
                                    note['date']  = dateTime.toIso8601String();

                                    // หาแล้วแทนที่จาก originalDateStr
                                    final idx = list.indexWhere((s) {
                                      try {
                                        final m = jsonDecode(s) as Map<String, dynamic>;
                                        return (m['date']?.toString() ?? '') == originalDateStr;
                                      } catch (_) { return false; }
                                    });
                                    if (idx >= 0) {
                                      list[idx] = jsonEncode(note);
                                    } else {
                                      list.add(jsonEncode(note));
                                    }
                                    await prefs.setStringList(notesKey, list);

                                    if (context.mounted) Navigator.pop(context);
                                    await loadNotes();
                                  } else {
                                    // สลับเป็นโหมดแก้ไข
                                    setState(() => isEditing = true);
                                  }
                                },
                                style: ElevatedButton.styleFrom(backgroundColor: Colors.amber, foregroundColor: Colors.black),
                                child: Text(isEditing ? 'บันทึก' : 'แก้ไข'),
                              ),
                              const SizedBox(width: 8),
                              if (!isEditing)
                                ElevatedButton(
                                  onPressed: () async {
                                    final prefs = await SharedPreferences.getInstance();
                                    final notesKey = _notesKeyForUser(_identity);
                                    final list = prefs.getStringList(notesKey) ?? [];
                                    list.removeWhere((s) {
                                      try {
                                        final m = jsonDecode(s) as Map<String, dynamic>;
                                        return (m['date']?.toString() ?? '') == originalDateStr;
                                      } catch (_) { return false; }
                                    });
                                    await prefs.setStringList(notesKey, list);
                                    if (context.mounted) Navigator.pop(context);
                                    await loadNotes();
                                  },
                                  style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
                                  child: const Text('ลบ'),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    // จัดกลุ่มตามวัน (thai)
    final Map<String, List<Map<String, dynamic>>> groupedByDate = {};
    for (var note in filteredNotes) {
      final key = DateFormat('d MMM y', 'th').format(DateTime.tryParse(note['date'] ?? '') ?? DateTime.now());
      groupedByDate.putIfAbsent(key, () => []).add(note);
    }

    return Scaffold(
      backgroundColor: cs.background,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: cs.surface,
        centerTitle: false,
        title: Text('ไดอารี่ของฉัน', style: text.headlineSmall?.copyWith(fontWeight: FontWeight.bold, color: cs.onSurface)),
        actions: [
          IconButton(
            icon: Icon(Icons.add_circle_outline, color: cs.primary),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const NotePage()))
                  .then((_) async {
                // อัปเดต identity เผื่อผู้ใช้สลับบัญชีระหว่างทาง
                _identity = await _getCurrentEmailOrGuest();
                await loadNotes();
              });
            },
          ),
        ],
      ),

      body: Column(
        children: [
          // Toggle Weekly/Monthly
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Builder(builder: (context) {
                  final isSel = selectedView == ViewMode.week;
                  return ChoiceChip(
                    label: Text('รายสัปดาห์', style: TextStyle(fontWeight: FontWeight.w600, color: isSel ? cs.onSecondaryContainer : cs.onSurface)),
                    selected: isSel,
                    backgroundColor: cs.surface,
                    selectedColor: cs.secondaryContainer,
                    side: BorderSide(color: cs.outlineVariant),
                    onSelected: (_) => setState(() => selectedView = ViewMode.week),
                  );
                }),
                const SizedBox(width: 12),
                Builder(builder: (context) {
                  final isSel = selectedView == ViewMode.month;
                  return ChoiceChip(
                    label: Text('รายเดือน', style: TextStyle(fontWeight: FontWeight.w600, color: isSel ? cs.onSecondaryContainer : cs.onSurface)),
                    selected: isSel,
                    backgroundColor: cs.surface,
                    selectedColor: cs.secondaryContainer,
                    side: BorderSide(color: cs.outlineVariant),
                    onSelected: (_) => setState(() => selectedView = ViewMode.month),
                  );
                }),
              ],
            ),
          ),

          // Month picker row
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: Icon(Icons.calendar_today_outlined, color: cs.primary),
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: selectedDate,
                      firstDate: DateTime(2000),
                      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
                      helpText: 'เลือกเดือนและปี',
                      fieldHintText: 'วัน/เดือน/ปี',
                      locale: const Locale('th', 'TH'),
                    );
                    if (picked != null) setState(() => selectedDate = picked);
                  },
                ),
                const SizedBox(width: 8),
                Text(
                  DateFormat('MMMM yyyy', 'th').format(selectedDate),
                  style: text.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: cs.onSurface),
                ),
              ],
            ),
          ),

          // Notes list
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: groupedByDate.entries.expand((entry) {
                final notes = entry.value;
                return notes.map((note) {
                  final hasImage = note['imagePath'] != null && note['imagePath'].toString().isNotEmpty;
                  final hasEmoji = note['emojiPath'] != null && note['emojiPath'].toString().isNotEmpty;

                  // รองรับทั้ง asset path และ file path
                  Widget? imageWidget;
                  if (hasImage) {
                    final path = note['imagePath'].toString();
                    if (path.startsWith('assets/')) {
                      imageWidget = Image.asset(path, fit: BoxFit.cover);
                    } else {
                      final file = File(path);
                      if (file.existsSync()) imageWidget = Image.file(file, fit: BoxFit.cover);
                    }
                  }

                  return GestureDetector(
                    onTap: () => _showNoteDialog(note),
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: cs.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: cs.outlineVariant),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (hasEmoji || (note['mood']?.toString().isNotEmpty ?? false))
                            Row(
                              children: [
                                if (hasEmoji)
                                  Padding(padding: const EdgeInsets.only(right: 8), child: Image.asset(note['emojiPath'], height: 28)),
                                if (note['mood'] != null)
                                  Text(note['mood'], style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: cs.onSurface)),
                              ],
                            ),
                          if ((note['title'] ?? '').toString().isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(note['title'], style: text.titleSmall?.copyWith(fontWeight: FontWeight.bold, color: cs.onSurface)),
                            ),
                          if ((note['note'] ?? '').toString().isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(note['note'], style: text.bodyMedium?.copyWith(color: cs.onSurface)),
                            ),
                          if (imageWidget != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: ClipRRect(borderRadius: BorderRadius.circular(12), child: imageWidget),
                            ),
                          Align(
                            alignment: Alignment.bottomRight,
                            child: Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                formatTime(note['date'] ?? ''),
                                style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                });
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
