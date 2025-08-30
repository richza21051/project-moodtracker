import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import '../providers/ui_settings_provider.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});
  @override
  State<SplashPage> createState() => _SplashPageState();
}

const _kIsGuest   = 'isGuest';
const _kLoggedIn  = 'logged_in';
const _kUserEmail = 'user_email';

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  Future<void> _bootstrap() async {
    try {
      final prefs   = await SharedPreferences.getInstance();
      final guest   = prefs.getBool(_kIsGuest) ?? true;   // default true
      final logged  = prefs.getBool(_kLoggedIn) ?? false;

      // โหลดธีม/สีของ identity ปัจจุบันก่อนเสมอ
      await context.read<UiSettingsProvider>().reloadFromStorage();

      if (guest) {
        _goAndClear('/dashboard');
        return;
      }
      if (!logged) {
        _goAndClear('/welcome');
        return;
      }

      // (ถ้ามี PIN flow ให้คำนวน route ตรงนี้)
      _goAndClear('/dashboard');
    } catch (_) {
      _goAndClear('/welcome');
    }
  }

  void _goAndClear(String route) {
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil(route, (r) => false);
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
