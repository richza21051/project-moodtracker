import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

// ใช้ BottomBar กลาง
import '../widgets/app_bottom_bar.dart';

import 'Dashboard_page.dart';
import 'bar_chart_page.dart';
import 'Note_page.dart';
import 'Profile_page.dart';
import 'AddGoal_page.dart';

/// ===== Session keys กลาง (ต้องตั้งให้ตรงตอน Login/Guest) =====
const _kUserEmail = 'user_email';
const _kIsGuest   = 'isGuest';

/// ===== ตัวช่วยแยกคีย์ตามผู้ใช้ =====
String _normalize(String s) => s.trim().toLowerCase();

Future<String> _getCurrentEmailOrGuest() async {
  final prefs = await SharedPreferences.getInstance();
  // ⚠️ ค่าเริ่มต้นของ isGuest = false กันพลาดตกไป guest โดยไม่ตั้งใจ
  final isGuest = prefs.getBool(_kIsGuest) ?? false;
  final email = prefs.getString(_kUserEmail);
  return isGuest ? 'guest' : _normalize(email ?? 'guest');
}

String _goalsKeyForUser(String emailOrGuest) {
  final key = _normalize(emailOrGuest.isEmpty ? 'guest' : emailOrGuest);
  return 'goals_$key';                  // เก็บเป็น JSON String (List<Map>)
}

String _completedGoalsKeyForUser(String emailOrGuest) {
  final key = _normalize(emailOrGuest.isEmpty ? 'guest' : emailOrGuest);
  return 'completed_goals_$key';        // เก็บเป็น JSON String (List<Map>)
}

class GoalPage extends StatefulWidget {
  const GoalPage({super.key});

  @override
  State<GoalPage> createState() => _GoalPageState();
}

class _GoalPageState extends State<GoalPage> with TickerProviderStateMixin {
  final List<Map<String, dynamic>> goals = [];
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  // Pagination variables
  int currentPage = 0;
  final int itemsPerPage = 3; // จำนวนเป้าหมายต่อหน้า (แน่นอน 3 อัน)

  String _emailOrGuest = 'guest';

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _initAndLoad();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _initAndLoad() async {
    _emailOrGuest = await _getCurrentEmailOrGuest();
    await loadGoalsFromPrefs();
    _animationController.forward();
  }

  // ===== โหลด/บันทึก goals ต่อผู้ใช้ (ไม่มี migrate/fallback) =====
  Future<void> loadGoalsFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final goalsKey = _goalsKeyForUser(_emailOrGuest);

    final data = prefs.getString(goalsKey);
    if (data != null && data.isNotEmpty) {
      final decoded = jsonDecode(data);
      if (decoded is List) {
        final loaded = decoded
            .whereType<Map>()
            .map<Map<String, dynamic>>((e) => Map<String, dynamic>.from(e))
            .map((g) => {
          // ปรับค่าเผื่อข้อมูลเก่าไม่มีบาง field
          'title'    : (g['title'] ?? g['goal'] ?? '').toString(),
          'total'    : (g['total'] is int) ? g['total'] : int.tryParse('${g['total'] ?? 7}') ?? 7,
          'progress' : (g['progress'] is int) ? g['progress'] : int.tryParse('${g['progress'] ?? 0}') ?? 0,
          'createdAt': g['createdAt'] ?? DateTime.now().toIso8601String(),
        })
            .toList();

        setState(() {
          goals
            ..clear()
            ..addAll(loaded);
          // ถ้าหน้าปัจจุบันเกินเพจสุดท้าย ให้ถอยกลับ 1
          final totalPages = (goals.length / itemsPerPage).ceil();
          if (totalPages == 0) {
            currentPage = 0;
          } else if (currentPage >= totalPages) {
            currentPage = totalPages - 1;
          }
        });
      } else {
        // format ไม่ใช่ List → เคลียร์กัน error
        setState(() {
          goals.clear();
          currentPage = 0;
        });
      }
    } else {
      setState(() {
        goals.clear();
        currentPage = 0;
      });
    }
  }

  Future<void> saveGoalsToPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final goalsKey = _goalsKeyForUser(_emailOrGuest);
    await prefs.setString(goalsKey, jsonEncode(goals));
  }

  // ===== เพิ่มเป้าหมาย =====
  Future<void> _goToAddGoal() async {
    final newGoal = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(builder: (_) => const AddGoalPage()),
    );

    if (newGoal != null) {
      // ปรับค่าปลอดภัย
      final map = {
        'title'    : (newGoal['title'] ?? '').toString(),
        'total'    : (newGoal['total'] is int) ? newGoal['total'] : int.tryParse('${newGoal['total'] ?? 7}') ?? 7,
        'progress' : 0,
        'createdAt': newGoal['createdAt'] ?? DateTime.now().toIso8601String(),
      };

      setState(() {
        goals.add(map);
        // ไปที่หน้าสุดท้ายที่มีเป้าหมายใหม่
        currentPage = ((goals.length - 1) / itemsPerPage).floor();
      });
      await saveGoalsToPrefs();
    }
  }

  // ===== บันทึกเป้าหมายที่สำเร็จ (ต่อผู้ใช้) =====
  Future<void> saveCompletedGoal(Map<String, dynamic> completedGoal) async {
    final prefs = await SharedPreferences.getInstance();
    final completedKey = _completedGoalsKeyForUser(_emailOrGuest);

    List<Map<String, dynamic>> completedGoals = [];
    final data = prefs.getString(completedKey);
    if (data != null && data.isNotEmpty) {
      final decoded = jsonDecode(data);
      if (decoded is List) {
        completedGoals = decoded
            .whereType<Map>()
            .map<Map<String, dynamic>>((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    }

    final toAdd = Map<String, dynamic>.from(completedGoal);
    toAdd['completedAt'] = DateTime.now().toIso8601String();
    // เผื่อบางอัน progress>total ให้ lock 100% เลย
    toAdd['progress'] = toAdd['total'] ?? toAdd['progress'] ?? 0;

    completedGoals.add(toAdd);
    await prefs.setString(completedKey, jsonEncode(completedGoals));
  }

  // ===== ลบเป้าหมายพร้อมยืนยัน =====
  void _removeGoalWithConfirm(int globalIndex) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: cs.surface,
        elevation: 10,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: cs.errorContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.warning_outlined, color: cs.onErrorContainer, size: 24),
            ),
            const SizedBox(width: 12),
            Text('ยืนยันการลบ', style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
          ],
        ),
        content: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: text.bodyLarge,
              children: [
                const TextSpan(text: 'คุณต้องการลบเป้าหมาย\n'),
                TextSpan(
                  text: '"${goals[globalIndex]['title']}"',
                  style: TextStyle(fontWeight: FontWeight.bold, color: cs.error),
                ),
                const TextSpan(text: ' ใช่หรือไม่?'),
              ],
            ),
          ),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: cs.onSurface,
                  side: BorderSide(color: cs.outline),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
                onPressed: () => Navigator.pop(context),
                child: const Text('ยกเลิก'),
              ),
              const SizedBox(width: 16),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: cs.error,
                  foregroundColor: cs.onError,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
                onPressed: () async {
                  setState(() {
                    goals.removeAt(globalIndex);
                    final totalPages = (goals.length / itemsPerPage).ceil();
                    if (totalPages == 0) {
                      currentPage = 0;
                    } else if (currentPage >= totalPages) {
                      currentPage = totalPages - 1;
                    }
                  });
                  await saveGoalsToPrefs();
                  if (mounted) Navigator.pop(context);
                },
                child: const Text('ลบ'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ===== การ์ดแสดงเป้าหมาย =====
  Widget _buildGoalCard(Map<String, dynamic> goal, int globalIndex) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    final progress = ((goal['progress'] ?? 0) as num).toInt();
    final totalRaw = goal['total'];
    final total = (totalRaw is int) ? totalRaw : int.tryParse('$totalRaw') ?? 1; // กัน null/format + กันหารศูนย์
    final safeTotal = total <= 0 ? 1 : total;

    final percent = (progress / safeTotal * 100).clamp(0, 100);
    final percentString = percent.toStringAsFixed(0);

    Color progressColor;
    if (percent >= 100) {
      progressColor = cs.tertiary; // สำเร็จ
    } else if (percent >= 50) {
      progressColor = cs.primary;  // กลาง ๆ
    } else {
      progressColor = cs.error;    // น้อย
    }

    // เมื่อสำเร็จ: ย้ายไป completed_goals_<user> แล้วลบจากรายการ
    if (progress >= safeTotal) {
      Future.microtask(() async {
        await saveCompletedGoal(goal);
        if (!mounted) return;
        setState(() {
          goals.removeAt(globalIndex);
          final totalPages = (goals.length / itemsPerPage).ceil();
          currentPage = (currentPage >= totalPages && currentPage > 0)
              ? currentPage - 1
              : currentPage;
        });
        await saveGoalsToPrefs();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('ย้ายไป "เป้าหมายที่สำเร็จ" แล้ว')),
          );
        }
      });
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: cs.outlineVariant, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.secondaryContainer,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            goal['title'].toString(),
                            style: text.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: cs.onSecondaryContainer,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      if (percent >= 100) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: cs.tertiaryContainer,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: cs.outlineVariant),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.celebration, color: cs.onTertiaryContainer, size: 12),
                              const SizedBox(width: 4),
                              Text(
                                'สำเร็จแล้ว!',
                                style: text.labelSmall?.copyWith(
                                  color: cs.onTertiaryContainer,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 5),
                Container(
                  decoration: BoxDecoration(
                    color: cs.errorContainer,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: IconButton(
                    icon: Icon(Icons.delete_outline, color: cs.onErrorContainer, size: 16),
                    onPressed: () => _removeGoalWithConfirm(globalIndex),
                    constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                    padding: const EdgeInsets.all(2),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: progressColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Icon(
                    percent >= 100 ? Icons.check_circle : Icons.trending_up,
                    color: progressColor,
                    size: 14,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('ความคืบหน้า',
                              style: text.bodySmall?.copyWith(
                                color: cs.onSurfaceVariant,
                              )),
                          Text('$percentString%',
                              style: text.bodyMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: progressColor,
                              )),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Container(
                        height: 6,
                        decoration: BoxDecoration(
                          color: cs.surfaceVariant,
                          borderRadius: BorderRadius.circular(3),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: LinearProgressIndicator(
                            value: progress / safeTotal,
                            backgroundColor: Colors.transparent,
                            valueColor: AlwaysStoppedAnimation(progressColor),
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text('$progress/$safeTotal',
                          style: text.labelSmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          )),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaginationControls() {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final totalPages = (goals.length / itemsPerPage).ceil();

    if (totalPages <= 1) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      margin: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Previous button
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: cs.outline),
              foregroundColor: cs.onSurface,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              padding: const EdgeInsets.all(12),
            ),
            onPressed: currentPage > 0
                ? () => setState(() => currentPage--)
                : null,
            child: Icon(Icons.chevron_left_rounded,
                color: currentPage > 0 ? cs.primary : cs.onSurfaceVariant, size: 24),
          ),

          const SizedBox(width: 20),

          // Page indicator
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: cs.secondaryContainer,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: cs.outlineVariant, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: cs.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: cs.outlineVariant),
                  ),
                  child: Icon(Icons.auto_stories_rounded, color: cs.primary, size: 16),
                ),
                const SizedBox(width: 8),
                Text(
                  'หน้า ${currentPage + 1} จาก $totalPages',
                  style: text.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: cs.onSecondaryContainer,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 20),

          // Next button
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: cs.outline),
              foregroundColor: cs.onSurface,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              padding: const EdgeInsets.all(12),
            ),
            onPressed: currentPage < totalPages - 1
                ? () => setState(() => currentPage++)
                : null,
            child: Icon(Icons.chevron_right_rounded,
                color: currentPage < totalPages - 1 ? cs.primary : cs.onSurfaceVariant, size: 24),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: cs.surfaceVariant, shape: BoxShape.circle),
            child: Icon(Icons.flag_outlined, size: 48, color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 24),
          Text('ยังไม่มีเป้าหมาย',
              style: text.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
                color: cs.onSurface,
              )),
          const SizedBox(height: 8),
          Text('เริ่มต้นสร้างเป้าหมายแรกของคุณ',
              style: text.bodyLarge?.copyWith(
                color: cs.onSurfaceVariant,
              )),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _goToAddGoal,
            icon: const Icon(Icons.add),
            label: const Text('ตั้งเป้าหมาย'),
            style: FilledButton.styleFrom(
              backgroundColor: cs.secondaryContainer,
              foregroundColor: cs.onSecondaryContainer,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    // คำนวณเป้าหมายของหน้าปัจจุบัน
    final startIndex = currentPage * itemsPerPage;
    final endIndex = (startIndex + itemsPerPage).clamp(0, goals.length);
    final currentPageGoals = goals.sublist(startIndex, endIndex);

    return Scaffold(
      backgroundColor: cs.background,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: cs.secondaryContainer,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: cs.outlineVariant),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.06),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(Icons.flag, color: cs.onSecondaryContainer, size: 24),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      'เป้าหมายของฉัน',
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: cs.onSurface,
                      ),
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: cs.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: cs.outlineVariant),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.06),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: InkWell(
                      onTap: _goToAddGoal,
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('ตั้งเป้าหมาย',
                                style: text.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w500,
                                  color: cs.onSurface,
                                )),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: cs.secondaryContainer,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(Icons.add, size: 16, color: cs.onSecondaryContainer),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Goals Content - ไม่ให้เลื่อนได้
            Expanded(
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: goals.isEmpty
                    ? _buildEmptyState()
                    : Column(
                  children: [
                    // Goals List (คง 3 รายการ/หน้า)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ...currentPageGoals.asMap().entries.map((entry) {
                              final localIndex = entry.key;
                              final goal = entry.value;
                              final globalIndex = startIndex + localIndex;
                              return _buildGoalCard(goal, globalIndex);
                            }).toList(),
                          ],
                        ),
                      ),
                    ),

                    // Pagination controls
                    _buildPaginationControls(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),

      // FAB
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const NotePage()));
        },
        backgroundColor: cs.surface,
        foregroundColor: cs.onSurface,
        shape: StadiumBorder(side: BorderSide(width: 1.5, color: cs.outline)),
        child: const Icon(Icons.edit_note, size: 24),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,

      // ใช้ AppBottomBar กลาง
      bottomNavigationBar: AppBottomBar(
        currentIndex: 2, // Goal tab
        onDashboard: () => Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const DashboardPage()),
        ),
        onChart: () => Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const BarChartPage()),
        ),
        onGoal: () {}, // หน้าปัจจุบัน
        onProfile: () => Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const ProfilePage()),
        ),
      ),
    );
  }
}
