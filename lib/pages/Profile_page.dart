// lib/pages/Profile_page.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';

import 'package:mood_tracker/providers/ui_settings_provider.dart';
import 'package:mood_tracker/widgets/app_bottom_bar.dart';
import 'welcome_page.dart'; // <— ใส่เพิ่มถ้ายังไม่ได้ import

import 'Note_page.dart';
import 'Goal_page.dart';
import 'bar_chart_page.dart';
import 'Dashboard_page.dart' as dash;   // ใช้ prefix ไปหน้า Dashboard
import 'Diary_page.dart' as diary;     // ใช้ prefix ไปหน้า Diary
import 'Achievement_page.dart';
import 'CompletedGoals_page.dart';
import 'PinLockPage.dart';

// ===== Session keys กลาง (ให้ตรงกับหน้าอื่น ๆ) =====
const _kLoggedIn  = 'logged_in';
const _kRemember  = 'remember_me';
const _kAskPinNow = 'ask_pin_now';
const _kIsGuest   = 'isGuest';
const _kHasPin    = 'hasPin';
const _kUserPin   = 'user_pin';

// ===== Helper แยกข้อมูลตามผู้ใช้/Guest (ย้ายมาไว้ในไฟล์นี้) =====
const _kUserEmail = 'user_email';

String _normalize(String s) => s.trim().toLowerCase();

Future<String> _getCurrentIdentity() async {
  final prefs = await SharedPreferences.getInstance();
  final isGuest = prefs.getBool(_kIsGuest) ?? true;
  final email = prefs.getString(_kUserEmail);
  return isGuest ? 'guest' : _normalize(email ?? 'guest');
}

// คีย์โปรไฟล์แบบ per-user
String _profileNameKey(String identity)  => 'profile_nickname_${_normalize(identity)}';
String _profileImageKey(String identity) => 'profile_image_path_${_normalize(identity)}';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  String _identity = 'guest'; // 'guest' หรืออีเมล (lowercased)

  String _nickname = 'gram';
  String? _profileImagePath;

  bool _hasPin = false;     // เปิด/ปิด PIN ปัจจุบัน
  bool _isGuest = false;    // อยู่โหมดผู้เยี่ยมชม?
  bool _isLoggedIn = false; // ล็อกอินปกติหรือไม่

  List<Color> _palette = const [
    Colors.lightBlueAccent, Colors.lightBlue,
    Colors.pinkAccent,      Colors.pink,
    Colors.greenAccent,     Colors.green,
    Colors.orangeAccent,    Colors.orange,
    Colors.purpleAccent,    Colors.purple,
    Colors.amberAccent,     Colors.amber,
    Colors.tealAccent,      Colors.teal,
  ];

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final id = await _getCurrentIdentity();
    setState(() => _identity = id);
    await Future.wait([_loadAuthFlags(), _loadProfile()]);
  }

  Future<void> _loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _nickname = prefs.getString(_profileNameKey(_identity)) ?? 'gram';
      _profileImagePath = prefs.getString(_profileImageKey(_identity));
    });
  }

  Future<void> _loadAuthFlags() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _hasPin     = prefs.getBool(_kHasPin) ?? false;
      _isGuest    = prefs.getBool(_kIsGuest) ?? false;
      _isLoggedIn = prefs.getBool(_kLoggedIn) ?? false;
    });
  }

  Future<void> _saveNickname(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profileNameKey(_identity), name);
  }

  Future<void> _saveImagePath(String path) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profileImageKey(_identity), path);
  }

  Future<void> _pickProfileImage() async {
    try {
      final picker = ImagePicker();
      final result = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
      if (result == null) return;

      final appDir = await getApplicationDocumentsDirectory();
      final fileName = 'profile_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final savedFile = await File(result.path).copy('${appDir.path}/$fileName');

      setState(() => _profileImagePath = savedFile.path);
      await _saveImagePath(savedFile.path);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('เลือกภาพไม่สำเร็จ: $e')));
    }
  }

  Future<void> _editNickname() async {
    final controller = TextEditingController(text: _nickname);
    final newName = await showDialog<String>(
      context: context,
      builder: (context) {
        final cs = Theme.of(context).colorScheme;
        return AlertDialog(
          backgroundColor: cs.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('แก้ไขชื่อเล่น'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              hintText: 'พิมพ์ชื่อเล่น',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('ยกเลิก')),
            FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('บันทึก')),
          ],
        );
      },
    );
    if (newName != null && newName.isNotEmpty) {
      setState(() => _nickname = newName);
      await _saveNickname(newName);
    }
  }

  void _openBottomBarColorPicker() {
    final ui = context.read<UiSettingsProvider>();
    final cs = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      backgroundColor: cs.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Wrap(
          runSpacing: 12, spacing: 12,
          children: _palette.map((c) {
            final selected = ui.bottomBarColor.value == c.value;
            return GestureDetector(
              onTap: () async {
                await ui.setBottomBarColor(c);
                if (context.mounted) Navigator.pop(context);
              },
              child: Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  color: c, shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? cs.primary : cs.outlineVariant,
                    width: selected ? 2 : 1,
                  ),
                ),
                child: selected ? Icon(Icons.check, size: 20, color: cs.onPrimary) : null,
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Future<bool?> _navigatePinLock({required String title}) {
    return Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => PinLockPage(title: title)),
    );
  }

  Future<void> _enablePinFlow() async {
    final result = await _navigatePinLock(title: 'ตั้งค่า PIN');
    if (result == true) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kHasPin, true);
      setState(() => _hasPin = true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('เปิดใช้ PIN แล้ว')),
      );
    } else {
      setState(() => _hasPin = false);
    }
  }

  Future<void> _disablePinFlow() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('ปิดการใช้ PIN'),
        content: const Text('ยืนยันการปิดการใช้ PIN หรือไม่?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogCtx, false), child: const Text('ยกเลิก')),
          TextButton(onPressed: () => Navigator.pop(dialogCtx, true),  child: const Text('ตกลง')),
        ],
      ),
    );
    if (ok == true) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kUserPin);
      await prefs.setBool(_kHasPin, false);
      setState(() => _hasPin = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ปิดการใช้ PIN แล้ว')),
      );
    } else {
      setState(() => _hasPin = true);
    }
  }

  Future<void> _confirmLogout() async {
    final cs = Theme.of(context).colorScheme;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('ออกจากระบบ'),
        content: const Text('คุณต้องการออกจากระบบหรือไม่?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('ยกเลิก')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: cs.error),
            child: const Text('ตกลง'),
          ),
        ],
      ),
    );

    if (ok == true) {
      final prefs = await SharedPreferences.getInstance();

      // ปิดสถานะล็อกอินและการจำฉันไว้ทั้งหมด
      await prefs.setBool(_kLoggedIn, false);
      await prefs.setBool(_kRemember, false);
      await prefs.setBool(_kAskPinNow, false);

      // บังคับไปโหมด guest และล้างอีเมลเดิม
      await prefs.setBool(_kIsGuest, true);
      await prefs.remove(_kUserEmail);

      // (ตัวเลือก) ล้าง PIN ออกด้วย เพื่อความชัดเจน
      await prefs.setBool(_kHasPin, false);
      await prefs.remove(_kUserPin);

      if (!mounted) return;

      // เคลียร์สแต็กแล้วไปหน้า Welcome ทันที (ไม่พึ่ง route name)
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const WelcomePage()),
            (route) => false,
      );
    }
  }

  Widget _buildPinLockSection() {
    final cs = Theme.of(context).colorScheme;
    if (_isGuest || !_isLoggedIn) return const SizedBox.shrink();

    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: cs.outlineVariant),
          ),
          child: SwitchListTile.adaptive(
            secondary: Icon(Icons.lock_outline, color: cs.primary),
            title: const Text('PIN Lock'),
            subtitle: Text(
              _hasPin ? 'เปิดใช้งาน PIN' : 'ปิดใช้งาน PIN',
              style: TextStyle(color: cs.onSurfaceVariant),
            ),
            value: _hasPin,
            activeColor: cs.primary,
            onChanged: (val) async {
              setState(() => _hasPin = val);
              if (val) {
                await _enablePinFlow();
              } else {
                await _disablePinFlow();
              }
            },
          ),
        ),
        const SizedBox(height: 8),
        const Divider(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final ui = context.watch<UiSettingsProvider>();
    final bool isDark = ui.themeMode == ThemeMode.dark;

    ImageProvider? avatarImage;
    if (_profileImagePath != null && File(_profileImagePath!).existsSync()) {
      avatarImage = FileImage(File(_profileImagePath!));
    }

    return Scaffold(
      backgroundColor: cs.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            children: [
              // Profile
              Column(
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        height: 110, width: 110,
                        child: CircularProgressIndicator(
                          value: 1, strokeWidth: 6,
                          valueColor: AlwaysStoppedAnimation(cs.primary),
                          backgroundColor: cs.surfaceVariant,
                        ),
                      ),
                      GestureDetector(
                        onTap: _pickProfileImage,
                        child: CircleAvatar(
                          radius: 45,
                          backgroundColor: cs.surfaceVariant,
                          backgroundImage: avatarImage,
                          child: avatarImage == null
                              ? Icon(Icons.person, color: cs.onSurfaceVariant, size: 40)
                              : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _nickname,
                        style: text.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: cs.onSurface,
                        ),
                      ),
                      const SizedBox(width: 6),
                      InkWell(
                        onTap: _editNickname,
                        borderRadius: BorderRadius.circular(16),
                        child: Padding(
                          padding: const EdgeInsets.all(4.0),
                          child: Icon(Icons.edit, size: 18, color: cs.onSurfaceVariant),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 28),

              // Quick actions
              Row(
                children: [
                  _buildQuickBox(
                    icon: Icons.edit_note,
                    label: 'ไดอารี่ของฉัน',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const diary.DiaryPage()),
                    ),
                  ),
                  const SizedBox(width: 12),
                  _buildQuickBox(
                    icon: Icons.track_changes,
                    label: 'เป้าหมายที่ทำสำเร็จ',
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CompletedGoalsPage())),
                  ),
                ],
              ),

              const SizedBox(height: 32),

              // Settings
              _buildSetting(
                title: 'Goal Streak',
                icon: Icons.emoji_events_outlined,
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AchievementPage())),
              ),
              const Divider(),

              _buildPinLockSection(),

              // โหมดมืด
              Container(
                decoration: BoxDecoration(
                  color: cs.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: cs.outlineVariant),
                ),
                child: SwitchListTile.adaptive(
                  secondary: Icon(Icons.dark_mode_outlined, color: cs.primary),
                  title: const Text('โหมดมืด'),
                  subtitle: Text(
                    isDark ? 'เปิดโหมดมืด' : 'ปิดโหมดมืด (โหมดสว่าง)',
                    style: TextStyle(color: cs.onSurfaceVariant),
                  ),
                  value: isDark,
                  activeColor: cs.primary,
                  onChanged: (val) async {
                    await ui.setThemeMode(val ? ThemeMode.dark : ThemeMode.light);
                  },
                ),
              ),
              const SizedBox(height: 8),
              const Divider(),

              // เปลี่ยนสี Bottom Bar
              _buildSetting(
                title: 'เปลี่ยนสี Bottom Bar',
                icon: Icons.palette_outlined,
                onTap: _openBottomBarColorPicker,
              ),
              const Divider(),

              // Logout
              _buildSetting(
                title: 'ออกจากระบบ',
                icon: Icons.logout,
                onTap: _confirmLogout,
                trailing: const SizedBox(),
              ),
              const Divider(),
            ],
          ),
        ),
      ),

      // FAB + Bottom bar
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotePage())),
        backgroundColor: cs.surface,
        foregroundColor: cs.onSurface,
        shape: StadiumBorder(side: BorderSide(width: 1.5, color: cs.outline)),
        child: const Icon(Icons.add, size: 24),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: AppBottomBar(
        currentIndex: 3,
        onDashboard: () => Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const dash.DashboardPage()),
        ),
        onChart:   () => Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const BarChartPage()),
        ),
        onGoal:    () => Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const GoalPage()),
        ),
        onProfile: () {}, // หน้าปัจจุบัน
      ),
    );
  }

  Widget _buildQuickBox({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 20),
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: cs.outline, width: 1.5),
          ),
          child: Column(
            children: [
              Icon(icon, size: 28, color: cs.primary),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: text.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: cs.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSetting({
    required String title,
    required IconData icon,
    VoidCallback? onTap,
    Widget? trailing,
  }) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: cs.primary),
      title: Text(
        title,
        style: text.titleSmall?.copyWith(
          color: cs.onSurface,
          fontWeight: FontWeight.w600,
        ),
      ),
      trailing: trailing ?? Icon(Icons.arrow_forward_ios, size: 16, color: cs.onSurfaceVariant),
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
    );
  }
}
