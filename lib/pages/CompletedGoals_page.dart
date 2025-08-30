import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CompletedGoalsPage extends StatefulWidget {
  const CompletedGoalsPage({super.key});

  @override
  State<CompletedGoalsPage> createState() => _CompletedGoalsPageState();
}

class _CompletedGoalsPageState extends State<CompletedGoalsPage>
    with TickerProviderStateMixin {
  final List<Map<String, dynamic>> completedGoals = [];
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  // Pagination
  int currentPage = 0;
  int itemsPerPage = 4;

  // ===================== User scope helpers =====================
  static const _kUserEmail = 'user_email';
  static const _kIsGuest   = 'isGuest';

  String _normalize(String s) => s.trim().toLowerCase();

  /// อ่านอีเมลปัจจุบัน (หรือ 'guest' ถ้าเป็นโหมดผู้เยี่ยมชม)
  Future<String> _getCurrentEmailOrGuest() async {
    final prefs = await SharedPreferences.getInstance();
    // ตั้งค่าเริ่มต้นของ isGuest = false เพื่อกันพลาดตกไป guest โดยไม่ตั้งใจ
    final isGuest = prefs.getBool(_kIsGuest) ?? false;
    final email = prefs.getString(_kUserEmail);
    return isGuest ? 'guest' : _normalize(email ?? 'guest');
  }

  /// คีย์สำหรับบันทึก completed goals ของผู้ใช้
  String _completedKeyForUser(String emailOrGuest) {
    final key = _normalize(emailOrGuest.isEmpty ? 'guest' : emailOrGuest);
    return 'completed_goals_$key';
  }
  // ===================== /User scope helpers =====================

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.elasticOut),
    );

    loadCompletedGoalsFromPrefs();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  /// โหลด Completed Goals เฉพาะของผู้ใช้ปัจจุบัน (ไม่มี fallback ไปคีย์รวม)
  Future<void> loadCompletedGoalsFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final emailOrGuest = await _getCurrentEmailOrGuest();
    final userKey = _completedKeyForUser(emailOrGuest);

    final data = prefs.getString(userKey);

    completedGoals.clear();

    if (data != null && data.isNotEmpty) {
      final decoded = jsonDecode(data);
      if (decoded is List) {
        completedGoals.addAll(
          decoded.whereType<Map>().map<Map<String, dynamic>>(
                (e) => Map<String, dynamic>.from(e),
          ),
        );
      }
    }

    // รีเซ็ตหน้าหลังสลับผู้ใช้ (กันหน้าเกิน)
    setState(() {
      currentPage = 0;
    });

    _animationController.forward();
  }

  /// บันทึก Completed Goals ลงคีย์ของผู้ใช้เท่านั้น
  Future<void> saveCompletedGoalsToPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final emailOrGuest = await _getCurrentEmailOrGuest();
    final userKey = _completedKeyForUser(emailOrGuest);
    await prefs.setString(userKey, jsonEncode(completedGoals));
  }

  void _deleteCompletedGoal(int globalIndex) {
    final cs = Theme.of(context).colorScheme;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: cs.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: cs.errorContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.delete_outline, color: cs.onErrorContainer),
            ),
            const SizedBox(width: 12),
            Text(
              'ลบเป้าหมายที่สำเร็จ',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: cs.onSurface,
              ),
            ),
          ],
        ),
        content: Text(
          'ต้องการลบ "${completedGoals[globalIndex]['title']}" ใช่หรือไม่?',
          style: TextStyle(color: cs.onSurfaceVariant),
          textAlign: TextAlign.center,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          FilledButton.tonal(
            onPressed: () => Navigator.pop(context),
            child: const Text('ยกเลิก'),
          ),
          const SizedBox(width: 8),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: cs.error),
            onPressed: () {
              setState(() {
                completedGoals.removeAt(globalIndex);
                final totalPages =
                (completedGoals.length / itemsPerPage).ceil();
                if (totalPages == 0) {
                  currentPage = 0;
                } else if (currentPage >= totalPages) {
                  currentPage = totalPages - 1;
                }
              });
              saveCompletedGoalsToPrefs();
              Navigator.pop(context);
            },
            child: Text('ลบ', style: TextStyle(color: cs.onError)),
          ),
        ],
      ),
    );
  }

  Widget _buildCompletedGoalCard(Map<String, dynamic> goal, int globalIndex) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    final progress = (goal['progress'] is int)
        ? goal['progress'] as int
        : int.tryParse('${goal['progress'] ?? 0}') ?? 0;
    final total = (goal['total'] is int)
        ? goal['total'] as int
        : int.tryParse('${goal['total'] ?? 1}') ?? 1;

    // รองรับชื่อฟิลด์วันที่ที่ต่างกัน (completedAt / completedDate)
    final completedIso = (goal['completedAt'] ??
        goal['completedDate'] ??
        DateTime.now().toIso8601String())
        .toString();
    final completed = DateTime.tryParse(completedIso) ?? DateTime.now();
    final dateLabel = '${completed.day}/${completed.month}/${completed.year}';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: cs.shadow.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: cs.secondaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child:
                  Icon(Icons.celebration, color: cs.onSecondaryContainer),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        goal['title'].toString(),
                        style: text.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: cs.onSurface,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'สำเร็จแล้ว: $dateLabel',
                        style: text.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  style: IconButton.styleFrom(
                    backgroundColor: cs.errorContainer,
                  ),
                  onPressed: () => _deleteCompletedGoal(globalIndex),
                  icon: Icon(Icons.delete_outline,
                      color: cs.onErrorContainer),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Progress 100%
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: cs.surfaceVariant.withOpacity(0.5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: cs.outlineVariant),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('ความคืบหน้า',
                          style: text.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          )),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: cs.secondaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '100%',
                          style: text.labelLarge?.copyWith(
                            color: cs.onSecondaryContainer,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: 8,
                    decoration: BoxDecoration(
                      color: cs.surface,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: 1.0,
                        backgroundColor: Colors.transparent,
                        valueColor: AlwaysStoppedAnimation(cs.primary),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('$progress/$total',
                          style: text.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          )),
                      Row(
                        children: [
                          Icon(Icons.check_circle,
                              color: cs.primary, size: 14),
                          const SizedBox(width: 4),
                          Text('สำเร็จ',
                              style: text.bodySmall?.copyWith(
                                color: cs.primary,
                                fontWeight: FontWeight.w600,
                              )),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaginationControls() {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    final totalPages = (completedGoals.length / itemsPerPage).ceil();
    if (totalPages <= 1) return const SizedBox.shrink();

    final canPrev = currentPage > 0;
    final canNext = currentPage < totalPages - 1;

    Widget _navButton({
      required IconData icon,
      required bool enabled,
      required VoidCallback? onTap,
    }) {
      return Container(
        decoration: BoxDecoration(
          color: enabled ? cs.surface : cs.surfaceVariant,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: cs.outlineVariant),
          boxShadow: enabled
              ? [
            BoxShadow(
                color: cs.shadow.withOpacity(0.05),
                blurRadius: 8,
                offset: const Offset(0, 4))
          ]
              : [],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: enabled ? onTap : null,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Icon(icon,
                  color: enabled ? cs.primary : cs.onSurfaceVariant),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _navButton(
            icon: Icons.chevron_left_rounded,
            enabled: canPrev,
            onTap: () => setState(() => currentPage--),
          ),
          const SizedBox(width: 20),
          Container(
            padding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: cs.secondaryContainer,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: cs.outlineVariant),
              boxShadow: [
                BoxShadow(
                    color: cs.shadow.withOpacity(0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 4)),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.emoji_events,
                    color: cs.onSecondaryContainer, size: 16),
                const SizedBox(width: 8),
                Text(
                  'หน้า ${currentPage + 1} จาก $totalPages',
                  style: text.titleSmall?.copyWith(
                      color: cs.onSecondaryContainer,
                      fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          const SizedBox(width: 20),
          _navButton(
            icon: Icons.chevron_right_rounded,
            enabled: canNext,
            onTap: () => setState(() => currentPage++),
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
            decoration: BoxDecoration(
              color: cs.secondaryContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.emoji_events,
                size: 48, color: cs.onSecondaryContainer),
          ),
          const SizedBox(height: 24),
          Text(
            'ยังไม่มีเป้าหมายที่สำเร็จ',
            style: text.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: cs.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'เมื่อคุณทำเป้าหมายสำเร็จจะแสดงที่นี่',
            style: text.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    // page slice
    final startIndex = currentPage * itemsPerPage;
    final endIndex =
    (startIndex + itemsPerPage).clamp(0, completedGoals.length);
    final currentPageGoals = completedGoals.sublist(startIndex, endIndex);

    return Scaffold(
      backgroundColor: cs.background,
      appBar: AppBar(
        backgroundColor: cs.surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios, color: cs.onSurface),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: cs.secondaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child:
              Icon(Icons.emoji_events, color: cs.onSecondaryContainer),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'เป้าหมายที่สำเร็จ',
                style: text.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: cs.onSurface,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: cs.secondaryContainer,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: cs.outlineVariant),
            ),
            child: Text(
              '${completedGoals.length} เป้าหมาย',
              style: text.labelLarge?.copyWith(
                color: cs.onSecondaryContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: completedGoals.isEmpty
                ? _buildEmptyState()
                : Column(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: ListView.builder(
                      itemCount: currentPageGoals.length,
                      itemBuilder: (context, index) {
                        final goal = currentPageGoals[index];
                        final globalIndex = startIndex + index;
                        return _buildCompletedGoalCard(
                            goal, globalIndex);
                      },
                    ),
                  ),
                ),
                _buildPaginationControls(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
