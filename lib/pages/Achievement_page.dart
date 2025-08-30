// lib/pages/Achievement_page.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

class AchievementPage extends StatefulWidget {
  const AchievementPage({super.key});
  @override
  State<AchievementPage> createState() => _AchievementPageState();
}

class _AchievementPageState extends State<AchievementPage> {
  // ===== per-user helpers =====
  static const _kUserEmail = 'user_email';
  static const _kIsGuest   = 'isGuest';

  String _normalize(String s) => s.trim().toLowerCase();
  Future<String> _emailOrGuest() async {
    final p = await SharedPreferences.getInstance();
    final isGuest = p.getBool(_kIsGuest) ?? true;
    final email   = p.getString(_kUserEmail);
    return isGuest ? 'guest' : _normalize(email ?? 'guest');
  }

  String _notesKey(String id)            => 'notes_${_normalize(id)}';
  String _goalsKey(String id)            => 'goals_${_normalize(id)}';
  String _completedGoalsKey(String id)   => 'completed_goals_${_normalize(id)}';

  // ===== data for UI =====
  final int itemsPerPage = 6;
  int currentPage = 0;

  // achievements (computed)
  late List<_Ach> _achs = [];

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final id = await _emailOrGuest();
    final p  = await SharedPreferences.getInstance();

    // --- load notes ---
    final rawNotes = p.getStringList(_notesKey(id)) ?? const [];
    final notes = rawNotes
        .map((s) => jsonDecode(s) as Map<String, dynamic>)
        .toList();

    // --- load current goals (active) ---
    final rawGoals = p.getString(_goalsKey(id));
    final goals = (rawGoals == null || rawGoals.isEmpty)
        ? <Map<String, dynamic>>[]
        : (jsonDecode(rawGoals) as List)
        .map<Map<String, dynamic>>((e) => Map<String, dynamic>.from(e))
        .toList();

    // --- load completed goals ---
    final rawCompleted = p.getString(_completedGoalsKey(id)) ?? p.getString('completed_goals'); // fallback legacy
    final completed = (rawCompleted == null || rawCompleted.isEmpty)
        ? <Map<String, dynamic>>[]
        : (jsonDecode(rawCompleted) as List)
        .map<Map<String, dynamic>>((e) => Map<String, dynamic>.from(e))
        .toList();

    // ===== stats we need =====
    final int noteCount              = notes.length;
    final int completedGoalsCount    = completed.length;
    final int totalGoalsEverCreated  = goals.length + completed.length;
    final int notesWithGoalsCount    = notes.where((n) => n['goals'] is List && (n['goals'] as List).isNotEmpty).length;
    final _StreakResult streak       = _calcStreak(notes);

    // (optional) เป้าหมายที่ทำคืบหน้า >= 50% จาก goals ปัจจุบัน
    int halfDone = 0;
    for (final g in goals) {
      final int prog  = (g['progress'] is int) ? g['progress'] : int.tryParse('${g['progress']}') ?? 0;
      final int total = (g['total']    is int) ? g['total']    : int.tryParse('${g['total']}')    ?? 1;
      if (total > 0 && prog / total >= 0.5) halfDone++;
    }

    // ===== define achievements =====
    final a = <_Ach>[
      _Ach('บันทึกครบ 5 ครั้ง',          noteCount, 5),
      _Ach('บันทึกครบ 20 ครั้ง',         noteCount, 20),
      _Ach('บันทึกครบ 50 ครั้ง',         noteCount, 50),
      _Ach('บันทึกครบ 100 ครั้ง',        noteCount, 100),

      _Ach('ทำเป้าหมายสำเร็จ 1 อัน',     completedGoalsCount, 1),
      _Ach('ทำเป้าหมายสำเร็จ 5 อัน',     completedGoalsCount, 5),
      _Ach('ทำเป้าหมายสำเร็จ 10 อัน',    completedGoalsCount, 10),
      _Ach('ทำเป้าหมายสำเร็จ 20 อัน',    completedGoalsCount, 20),

      _Ach('สร้างเป้าหมายรวม 5 อัน',     totalGoalsEverCreated, 5),
      _Ach('บันทึกต่อเนื่อง 3 วัน',       streak.max >= 3 ? 3 : streak.max, 3),
      _Ach('บันทึกต่อเนื่อง 7 วัน',       streak.max >= 7 ? 7 : streak.max, 7),
      _Ach('บันทึกที่ผูกกับเป้าหมาย 20 ครั้ง', notesWithGoalsCount, 20),
      // _Ach('มีเป้าหมายคืบหน้า ≥ 50% จำนวน 3 อัน', halfDone, 3),
    ];

    if (!mounted) return;
    setState(() => _achs = a);
  }

  // ======= streak calculator (max consecutive days with any note) =======
  _StreakResult _calcStreak(List<Map<String, dynamic>> notes) {
    final fmt = DateFormat('yyyy-MM-dd');
    final set = <String>{};
    for (final n in notes) {
      final s = (n['date'] ?? '').toString();
      DateTime? d;
      try { d = DateTime.parse(s); } catch (_) {}
      if (d != null) set.add(fmt.format(DateTime(d.year, d.month, d.day)));
    }
    if (set.isEmpty) return _StreakResult(0);

    final all = set.map((s) => DateTime.parse(s)).toList()..sort();
    int maxRun = 1, run = 1;
    for (int i = 1; i < all.length; i++) {
      final prev = all[i - 1];
      final cur  = all[i];
      if (cur.difference(prev).inDays == 1) {
        run++;
      } else if (cur != prev) {
        if (run > maxRun) maxRun = run;
        run = 1;
      }
    }
    if (run > maxRun) maxRun = run;
    return _StreakResult(maxRun);
  }

  @override
  Widget build(BuildContext context) {
    final totalPages = (_achs.length / itemsPerPage).ceil();
    final pageItems  = _achs.skip(currentPage * itemsPerPage).take(itemsPerPage).toList();

    return Scaffold(
      // ไม่ใส่พื้นหลัง: ใช้พื้นหลังขาวล้วน
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.black87),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Spacer(),
                  const Text(
                    "Goals Streak",
                    style: TextStyle(
                      fontSize: 20,
                      fontFamily: 'PANAllure',
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const Spacer(flex: 2),
                ],
              ),
            ),

            // Grid
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: GridView.builder(
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: pageItems.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 1,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                  ),
                  itemBuilder: (context, i) => _buildCard(ach: pageItems[i]),
                ),
              ),
            ),

            // Pager
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _circleBtn(
                    icon: Icons.arrow_back_ios,
                    onTap: currentPage > 0 ? () => setState(() => currentPage--) : null,
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                    decoration: BoxDecoration(
                      color: Colors.pink[300],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Image.asset('assets/images/trophy_gold.png', height: 20, width: 20),
                        const SizedBox(width: 6),
                        Text('หน้า ${currentPage + 1} / $totalPages',
                            style: const TextStyle(color: Colors.white, fontFamily: 'PANAllure', fontSize: 14)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  _circleBtn(
                    icon: Icons.arrow_forward_ios,
                    onTap: currentPage < totalPages - 1 ? () => setState(() => currentPage++) : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _circleBtn({required IconData icon, VoidCallback? onTap}) {
    return Container(
      decoration: BoxDecoration(
        color: onTap == null ? Colors.black12 : Colors.black26,
        shape: BoxShape.circle,
      ),
      child: IconButton(icon: Icon(icon, size: 16, color: Colors.black87), onPressed: onTap),
    );
  }

  Widget _buildCard({required _Ach ach}) {
    // ใช้ค่าที่ clamp แล้วเสมอเพื่อไม่ให้เกิน 100%
    final double pRaw = ach.progress;
    final double p = pRaw.clamp(0.0, 1.0);

    // เลื่อนเกณฑ์เหรียญ: Bronze <50%, Silver ≥50%, Gold =100%
    String badge; Color progressColor; String img;
    if (p >= 1) {
      badge = 'Gold'; progressColor = Colors.amber;
      img = 'assets/images/trophy_gold.png';
    } else if (p >= 0.5) {
      badge = 'Silver'; progressColor = Colors.grey;
      img = 'assets/images/trophy_silver.png';
    } else {
      badge = 'Bronze'; progressColor = Colors.brown;
      img = 'assets/images/trophy_bronze.png';
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black12),
        boxShadow: const [
          BoxShadow(blurRadius: 6, spreadRadius: 0, offset: Offset(0, 2), color: Color(0x14000000)),
        ],
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Image.asset(img, height: 40),
          Text(
            ach.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'PANAllure',
              fontSize: 13,
              color: Colors.black87,
              fontWeight: FontWeight.w600,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(color: progressColor.withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
            child: Text(badge, style: TextStyle(color: progressColor, fontSize: 11, fontWeight: FontWeight.bold)),
          ),
          Column(
            children: [
              LinearProgressIndicator(
                value: p, // ค่าที่ clamp แล้ว
                minHeight: 4,
                backgroundColor: Colors.black12,
                color: progressColor,
              ),
              const SizedBox(height: 4),
              Text(
                '${(p * 100).toStringAsFixed(0)}%', // แสดงผลไม่เกิน 100%
                style: const TextStyle(color: Colors.black54, fontSize: 11, fontFamily: 'PANAllure'),
              ),
              // (ถ้าอยากแสดงค่าแท้ๆ ไว้ debug)
              // Text('raw=${(pRaw*100).toStringAsFixed(1)}%', style: const TextStyle(fontSize: 10)),
            ],
          ),
        ],
      ),
    );
  }
}

// ===== helpers =====
class _Ach {
  final String title;
  final int current;
  final int target;
  _Ach(this.title, this.current, this.target);

  // อนุญาตให้เกินได้ในเชิงคำนวณ แต่ไป clamp ตอนแสดงผล
  double get progress => target <= 0 ? 0 : (current / target);
}

class _StreakResult {
  final int max; // max consecutive days
  _StreakResult(this.max);
}
