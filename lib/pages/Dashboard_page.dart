import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:intl/intl.dart';

import 'PinLockPage.dart';
import 'welcome_page.dart';

import '../widgets/app_bottom_bar.dart';

import 'bar_chart_page.dart';
import 'Goal_page.dart';
import 'Note_page.dart';
import 'Profile_page.dart';

const _kPin       = 'user_pin';
const _kAskPinNow = 'ask_pin_now';
const _kUserEmail = 'user_email';
const _kIsGuest   = 'isGuest';
const bool kKeepLegacyNotesKey = true;

String _notesKeyForUser(String emailOrGuest) {
  final key = (emailOrGuest.isEmpty ? 'guest' : emailOrGuest).toLowerCase();
  return 'notes_$key';
}

Future<String> _getCurrentEmailOrGuest() async {
  final prefs = await SharedPreferences.getInstance();
  final isGuest = prefs.getBool(_kIsGuest) ?? true;
  final email = prefs.getString(_kUserEmail);
  return isGuest ? 'guest' : (email ?? 'guest');
}

Future<void> _migrateOldNotesIfNeeded(SharedPreferences prefs, String notesKey) async {
  final old = prefs.getStringList('notes');
  final current = prefs.getStringList(notesKey) ?? [];
  if (old != null && old.isNotEmpty && current.isEmpty) {
    await prefs.setStringList(notesKey, old);
    // 🔵 ADD-ONLY: คงคีย์เก่าไว้ (เปลี่ยนเป็น false ถ้าต้องการลบในอนาคต)
    if (!kKeepLegacyNotesKey) {
      await prefs.remove('notes');
    }
  }
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  DateTime selectedDay = DateTime.now();
  DateTime focusedDay = DateTime.now();
  List<Map<String, dynamic>> notesForSelectedDay = [];
  Map<String, List<Map<String, dynamic>>> allNotesMap = {};
  String _currentEmailOrGuest = 'guest';

  @override
  void initState() {
    super.initState();
    _initAndLoad();
    _maybeAskPinNow();
  }

  Future<void> _initAndLoad() async {
    _currentEmailOrGuest = await _getCurrentEmailOrGuest();
    await _loadAllNotes();
    await _loadNotesForDay(selectedDay);
  }

  Future<void> _maybeAskPinNow() async {
    final prefs = await SharedPreferences.getInstance();
    final ask   = prefs.getBool(_kAskPinNow) ?? false;
    final pin   = prefs.getString(_kPin);

    if (!ask || pin == null || pin.isEmpty) return;

    await prefs.setBool(_kAskPinNow, false);

    if (!mounted) return;
    final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const PinLockPage()));
    if (!mounted) return;

    if (ok != true) {
      Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const WelcomePage()), (r) => false);
    }
  }

  String _dateKeyOf(dynamic v) {
    final s = v?.toString() ?? '';
    if (s.isEmpty) return '';
    try {
      final dt = DateTime.parse(s);
      return DateFormat('yyyy-MM-dd').format(dt);
    } catch (_) {
      return s.length >= 10 ? s.substring(0, 10) : s;
    }
  }

  DateTime _noteDateTime(Map<String, dynamic> note) {
    DateTime base;
    try {
      base = DateTime.parse(note['date']?.toString() ?? '');
    } catch (_) {
      base = DateTime.now();
    }
    final timeStr = note['time']?.toString();
    if (timeStr != null && timeStr.contains(':')) {
      final parts = timeStr.split(':');
      final hh = int.tryParse(parts[0]) ?? 0;
      final mm = int.tryParse(parts[1]) ?? 0;
      base = DateTime(base.year, base.month, base.day, hh, mm);
    }
    return base;
  }

  Future<void> _loadAllNotes() async {
    final prefs = await SharedPreferences.getInstance();
    final notesKey = _notesKeyForUser(_currentEmailOrGuest);

    await _migrateOldNotesIfNeeded(prefs, notesKey);

    final list = prefs.getStringList(notesKey) ?? [];
    final map = <String, List<Map<String, dynamic>>>{};

    for (var jsonStr in list) {
      final note = jsonDecode(jsonStr) as Map<String, dynamic>;
      final key = _dateKeyOf(note['date']);
      map.putIfAbsent(key, () => []).add(note);
    }

    for (final key in map.keys) {
      map[key]!.sort((a, b) => _noteDateTime(b).compareTo(_noteDateTime(a)));
    }

    if (!mounted) return;
    setState(() => allNotesMap = map);
  }

  Future<void> _loadNotesForDay(DateTime day) async {
    final prefs = await SharedPreferences.getInstance();
    final notesKey = _notesKeyForUser(_currentEmailOrGuest);

    final list = prefs.getStringList(notesKey) ?? [];
    final wanted = DateFormat('yyyy-MM-dd').format(day);

    final filtered = list
        .map((s) => jsonDecode(s) as Map<String, dynamic>)
        .where((n) => _dateKeyOf(n['date']) == wanted)
        .toList();

    filtered.sort((a, b) => _noteDateTime(b).compareTo(_noteDateTime(a)));

    if (!mounted) return;
    setState(() => notesForSelectedDay = filtered);
    await _loadAllNotes();
  }

  void _onDaySelected(DateTime day, DateTime focus) {
    setState(() {
      selectedDay = day;
      focusedDay = focus;
    });
    _loadNotesForDay(day);
  }

  // ===== NEW: ลบแบบ match-by-fields เพื่อกันปัญหา json order =====
  bool _sameNote(Map<String, dynamic> a, Map<String, dynamic> b) {
    bool listEq(List? x, List? y) {
      if (x == null && y == null) return true;
      if (x == null || y == null) return false;
      if (x.length != y.length) return false;
      for (int i = 0; i < x.length; i++) {
        if (x[i].toString() != y[i].toString()) return false;
      }
      return true;
    }

    return (a['date']?.toString() ?? '') == (b['date']?.toString() ?? '') &&
        (a['time']?.toString() ?? '') == (b['time']?.toString() ?? '') &&
        (a['title']?.toString() ?? '') == (b['title']?.toString() ?? '') &&
        (a['note']?.toString() ?? '')  == (b['note']?.toString() ?? '') &&
        (a['mood']?.toString() ?? '')  == (b['mood']?.toString() ?? '') &&
        listEq(
          (a['goals'] is List) ? List<String>.from(a['goals'].map((e) => e.toString())) : null,
          (b['goals'] is List) ? List<String>.from(b['goals'].map((e) => e.toString())) : null,
        );
  }

  int _findIndexInPrefsList(List<String> rawList, Map<String, dynamic> target) {
    for (int i = 0; i < rawList.length; i++) {
      try {
        final candidate = jsonDecode(rawList[i]) as Map<String, dynamic>;
        if (_sameNote(candidate, target)) return i;
      } catch (_) {}
    }
    return -1;
  }

  Future<void> _deleteNote(int idx) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final cs = Theme.of(ctx).colorScheme;
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('ยืนยันการลบ', style: TextStyle(fontFamily: 'PANAllure')),
          content: const Text('คุณต้องการลบบันทึกนี้หรือไม่?', style: TextStyle(fontFamily: 'PANAllure')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('ยกเลิก', style: TextStyle(fontFamily: 'PANAllure'))),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: TextButton.styleFrom(foregroundColor: cs.error),
              child: const Text('ลบ', style: TextStyle(fontFamily: 'PANAllure')),
            ),
          ],
        );
      },
    );
    if (ok == true) {
      final prefs = await SharedPreferences.getInstance();
      final notesKey = _notesKeyForUser(_currentEmailOrGuest);
      final list = prefs.getStringList(notesKey) ?? [];

      if (idx >= 0 && idx < notesForSelectedDay.length) {
        final target = notesForSelectedDay[idx];
        final rmIndex = _findIndexInPrefsList(list, target);
        if (rmIndex >= 0) {
          list.removeAt(rmIndex);
          await prefs.setStringList(notesKey, list);
          await _loadNotesForDay(selectedDay);
        }
      }
    }
  }

  Future<void> _deleteNoteInDialog({
    required int idx,
    required BuildContext dialogCtx,
    required void Function(void Function()) refreshDialog,
  }) async {
    final ok = await showDialog<bool>(
      context: dialogCtx,
      builder: (confirmCtx) {
        final cs = Theme.of(confirmCtx).colorScheme;
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('ยืนยันการลบ', style: TextStyle(fontFamily: 'PANAllure')),
          content: const Text('คุณต้องการลบบันทึกนี้หรือไม่?', style: TextStyle(fontFamily: 'PANAllure')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(confirmCtx, false), child: const Text('ยกเลิก', style: TextStyle(fontFamily: 'PANAllure'))),
            TextButton(
              onPressed: () => Navigator.pop(confirmCtx, true),
              style: TextButton.styleFrom(foregroundColor: cs.error),
              child: const Text('ลบ', style: TextStyle(fontFamily: 'PANAllure')),
            ),
          ],
        );
      },
    );

    if (ok == true) {
      final prefs = await SharedPreferences.getInstance();
      final notesKey = _notesKeyForUser(_currentEmailOrGuest);
      final list = prefs.getStringList(notesKey) ?? [];

      if (idx >= 0 && idx < notesForSelectedDay.length) {
        final target = notesForSelectedDay[idx];
        final rmIndex = _findIndexInPrefsList(list, target);
        if (rmIndex >= 0) {
          list.removeAt(rmIndex);
          await prefs.setStringList(notesKey, list);
          await _loadNotesForDay(selectedDay);
        }
      }

      if (notesForSelectedDay.isEmpty) {
        if (Navigator.canPop(dialogCtx)) Navigator.pop(dialogCtx);
        return;
      }
      refreshDialog(() {});
    }
  }

  void _showAllNotesDialog() {
    showDialog(
      context: context,
      builder: (ctx) {
        final cs = Theme.of(ctx).colorScheme;
        final text = Theme.of(ctx).textTheme;

        return StatefulBuilder(
          builder: (dialogCtx, setStateDialog) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Text('📋 บันทึกทั้งหมด', style: TextStyle(fontFamily: 'PANAllure', fontSize: 16)),
              content: SizedBox(
                width: double.maxFinite,
                height: 400,
                child: notesForSelectedDay.isEmpty
                    ? const Center(child: Text('ยังไม่มีบันทึกในวันนี้', style: TextStyle(fontFamily: 'PANAllure')))
                    : ListView.separated(
                  itemCount: notesForSelectedDay.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) => Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: cs.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: cs.outlineVariant),
                    ),
                    child: Stack(
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(right: 40),
                          child: _buildNoteCard(notesForSelectedDay[i], text),
                        ),
                        Positioned(
                          top: 0,
                          right: 0,
                          child: IconButton(
                            icon: Icon(Icons.delete_outline, color: cs.error, size: 20),
                            onPressed: () => _deleteNoteInDialog(
                              idx: i,
                              dialogCtx: dialogCtx,
                              refreshDialog: setStateDialog,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('ปิด', style: TextStyle(fontFamily: 'PANAllure'))),
              ],
            );
          },
        );
      },
    );
  }

  String _thaiDate(DateTime d) {
    const mths = ['มกราคม','กุมภาพันธ์','มีนาคม','เมษายน','พฤษภาคม','มิถุนายน','กรกฎาคม','สิงหาคม','กันยายน','ตุลาคม','พฤศจิกายน','ธันวาคม'];
    return '${d.day} ${mths[d.month - 1]} ${d.year + 543}';
  }

  Widget _buildCalendarDay(BuildContext ctx, DateTime day, {required bool isToday, required bool isSelected}) {
    final cs = Theme.of(ctx).colorScheme;
    final isWeekend = day.weekday >= 6;
    final key = DateFormat('yyyy-MM-dd').format(day);
    final list = allNotesMap[key] ?? const [];

    Color textColor;
    if (isSelected)      textColor = cs.onPrimary;
    else if (isToday)    textColor = cs.onSecondaryContainer;
    else                 textColor = isWeekend ? cs.error : cs.onSurface;

    Widget child;
    if (list.isNotEmpty) {
      final latest = list.first;
      final emoji = latest['emojiPath']?.toString() ?? '';
      child = emoji.isNotEmpty ? Image.asset(emoji, height: 20, width: 20)
          : Text('${day.day}', style: TextStyle(fontFamily: 'PANAllure', color: textColor));
    } else {
      child = Text('${day.day}', style: TextStyle(fontFamily: 'PANAllure', color: textColor));
    }

    Color? bg;
    if (isSelected)      bg = cs.primary;
    else if (isToday)    bg = cs.secondaryContainer;
    else                 bg = Colors.transparent;

    return Container(
      margin: const EdgeInsets.all(2),
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: Center(child: child),
    );
  }

  Widget _buildNoteCard(Map<String, dynamic> note, TextTheme text) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if ((note['emojiPath']?.toString() ?? '').isNotEmpty) Image.asset(note['emojiPath'], height: 24),
            const SizedBox(width: 6),
            Expanded(
              child: Text("อารมณ์: ${note['mood'] ?? '-'}",
                  style: text.titleSmall?.copyWith(fontFamily: 'PANAllure', fontWeight: FontWeight.w600)),
            ),
          ],
        ),
        const SizedBox(height: 4),
        if (note['goals'] is List && (note['goals'] as List).isNotEmpty)
          Text("🎯 เป้าหมาย: ${(note['goals'] as List).join(', ')}",
              overflow: TextOverflow.ellipsis, style: text.bodyMedium?.copyWith(fontFamily: 'PANAllure')),
        if ((note['title']?.toString() ?? '').isNotEmpty) ...[
          const SizedBox(height: 4),
          Text("📝 หัวข้อ: ${note['title']}", overflow: TextOverflow.ellipsis,
              style: text.bodyMedium?.copyWith(fontFamily: 'PANAllure')),
        ],
        if ((note['time']?.toString() ?? '').isNotEmpty) ...[
          const SizedBox(height: 4),
          Text("⏰ เวลา: ${note['time']}", style: text.bodyMedium?.copyWith(fontFamily: 'PANAllure')),
        ],
        if ((note['description']?.toString() ?? '').isNotEmpty) ...[
          const SizedBox(height: 4),
          Text("💭 รายละเอียด: ${note['description']}",
              overflow: TextOverflow.ellipsis, maxLines: 2, style: text.bodyMedium?.copyWith(fontFamily: 'PANAllure')),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    final screen = MediaQuery.of(context).size;
    final scaleW = screen.width / 412;
    final scaleH = screen.height / 917;
    final fontScale = (scaleW + scaleH) / 2;

    return Scaffold(
      backgroundColor: cs.background,
      resizeToAvoidBottomInset: false,
      extendBody: true,

      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.only(bottom: 16 * scaleH),
          child: Column(
            children: [
              SizedBox(height: 8 * scaleH),
              OutlinedButton(
                onPressed: () {},
                style: OutlinedButton.styleFrom(
                  backgroundColor: cs.surface,
                  foregroundColor: cs.onSurface,
                  side: BorderSide(width: 1.5, color: cs.outline),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  padding: EdgeInsets.symmetric(horizontal: 24 * scaleW, vertical: 6 * scaleH),
                ),
                child: Text("ช่วงนี้เป็นยังไงบ้าง", style: TextStyle(fontSize: 18 * fontScale, fontFamily: 'PANAllure')),
              ),
              SizedBox(height: 8 * scaleH),
              Container(
                height: 275,
                margin: EdgeInsets.symmetric(horizontal: 12 * scaleW),
                decoration: BoxDecoration(
                  color: cs.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(width: 1.5, color: cs.outlineVariant),
                ),
                child: TableCalendar(
                  locale: 'th_TH',
                  firstDay: DateTime.utc(2020, 1, 1),
                  lastDay: DateTime.utc(2030, 12, 31),
                  focusedDay: focusedDay,
                  selectedDayPredicate: (d) => isSameDay(d, selectedDay),
                  onDaySelected: _onDaySelected,
                  rowHeight: 30,
                  daysOfWeekHeight: 28,
                  calendarBuilders: CalendarBuilders(
                    defaultBuilder:   (ctx, d, __) => _buildCalendarDay(ctx, d, isToday: false, isSelected: false),
                    todayBuilder:     (ctx, d, __) => _buildCalendarDay(ctx, d, isToday: true,  isSelected: false),
                    selectedBuilder:  (ctx, d, __) => _buildCalendarDay(ctx, d, isToday: false, isSelected: true),
                  ),
                  headerStyle: HeaderStyle(
                    titleCentered: true,
                    formatButtonVisible: false,
                    titleTextStyle: text.titleMedium?.copyWith(fontFamily: 'PANAllure', color: cs.onSurface)
                        ?? const TextStyle(fontFamily: 'PANAllure', fontSize: 16),
                    leftChevronIcon:  Icon(Icons.chevron_left,  color: cs.onSurface, size: 20),
                    rightChevronIcon: Icon(Icons.chevron_right, color: cs.onSurface, size: 20),
                  ),
                  calendarStyle: CalendarStyle(
                    todayDecoration: BoxDecoration(color: cs.secondaryContainer, shape: BoxShape.circle),
                    selectedDecoration: BoxDecoration(color: cs.primary, shape: BoxShape.circle),
                    defaultTextStyle: TextStyle(fontFamily: 'PANAllure', color: cs.onSurface),
                    weekendTextStyle: TextStyle(fontFamily: 'PANAllure', color: cs.error),
                  ),
                  daysOfWeekStyle: DaysOfWeekStyle(
                    weekdayStyle: TextStyle(fontFamily: 'PANAllure', color: cs.onSurfaceVariant),
                    weekendStyle: TextStyle(fontFamily: 'PANAllure', color: cs.error),
                  ),
                ),
              ),
              SizedBox(height: 8 * scaleH),
              Container(
                margin: EdgeInsets.symmetric(horizontal: 12 * scaleW),
                padding: EdgeInsets.all(10 * scaleW),
                decoration: BoxDecoration(
                  color: cs.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(width: 1.5, color: cs.outlineVariant),
                ),
                child: notesForSelectedDay.isEmpty
                    ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text("🗓️ วันที่ ${_thaiDate(selectedDay)}",
                          style: text.titleMedium?.copyWith(fontFamily: 'PANAllure', fontSize: 16 * fontScale)),
                      const SizedBox(height: 8),
                      Text("ยังไม่มีบันทึกในวันนี้", style: text.bodyMedium?.copyWith(fontFamily: 'PANAllure')),
                    ],
                  ),
                )
                    : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("🗓️ วันที่ ${_thaiDate(selectedDay)}",
                        style: text.titleMedium?.copyWith(fontFamily: 'PANAllure', fontSize: 16 * fontScale)),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 120,
                      child: Stack(
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(right: 40),
                            child: _buildNoteCard(notesForSelectedDay.first, text),
                          ),
                          Positioned(
                            top: 0,
                            right: 0,
                            child: IconButton(
                              icon: Icon(Icons.delete_outline, color: cs.error, size: 20),
                              onPressed: () => _deleteNote(0),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (notesForSelectedDay.length > 1)
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _showAllNotesDialog,
                          style: TextButton.styleFrom(foregroundColor: cs.primary),
                          child: Text('ดูทั้งหมด (${notesForSelectedDay.length} รายการ)',
                              style: const TextStyle(fontFamily: 'PANAllure')),
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(height: 16 * scaleH),
            ],
          ),
        ),
      ),

      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => const NotePage()));
          _currentEmailOrGuest = await _getCurrentEmailOrGuest();
          await _loadNotesForDay(selectedDay);
        },
        backgroundColor: cs.surface,
        foregroundColor: cs.onSurface,
        shape: StadiumBorder(side: BorderSide(width: 1.5, color: cs.outline)),
        child: const Icon(Icons.add, size: 24),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,

      bottomNavigationBar: AppBottomBar(
        currentIndex: 0,
        onDashboard: () {},
        onChart:   () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const BarChartPage())),
        onGoal:    () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const GoalPage())),
        onProfile: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const ProfilePage())),
      ),
    );
  }
}
