import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PinLockPage extends StatefulWidget {
  const PinLockPage({super.key, this.title});

  /// ถ้าไม่ส่ง title จะขึ้นอัตโนมัติว่า "ตั้งค่า PIN" / "ยืนยัน PIN" / "กรอก PIN"
  final String? title;

  @override
  State<PinLockPage> createState() => _PinLockPageState();
}

// ===== คีย์สถานะทั่วไป =====
const String _kIsGuest   = 'isGuest';
const String _kUserEmail = 'user_email';

// ===== ตัวช่วย: key ของ PIN/สถานะ PIN ต่อบัญชี =====
String _pinKeyFor(String emailOrGuest)    => 'user_pin_${emailOrGuest.toLowerCase()}';
String _hasPinKeyFor(String emailOrGuest) => 'hasPin_${emailOrGuest.toLowerCase()}';

Future<String> _currentEmailOrGuest() async {
  final prefs = await SharedPreferences.getInstance();
  final isGuest = prefs.getBool(_kIsGuest) ?? true;
  final email = prefs.getString(_kUserEmail);
  return isGuest ? 'guest' : (email ?? 'guest');
}

class _PinLockPageState extends State<PinLockPage> {
  static const int pinLength = 4; // เปลี่ยนเป็น 6 ได้ถ้าต้องการ

  String? _savedPin;         // PIN ที่เคยบันทึกไว้ของ "บัญชีปัจจุบัน"
  bool _isSettingPin = true; // true=ตั้งใหม่, false=กรอกเพื่อปลดล็อก
  String _firstEntry = '';   // ครั้งแรกที่ตั้ง PIN
  String _currentInput = ''; // ค่าที่กำลังพิมพ์
  late String _emailOrGuest; // ตัวระบุบัญชี (email หรือ 'guest')

  @override
  void initState() {
    super.initState();
    _guardGuest();  // กัน guest ก่อน
    _initAndLoad(); // โหลดอีเมลและ PIN ตามบัญชี
  }

  Future<void> _guardGuest() async {
    final prefs = await SharedPreferences.getInstance();
    final isGuest = prefs.getBool(_kIsGuest) ?? false;
    if (isGuest && mounted) {
      // โหมดผู้เยี่ยมชมไม่ต้องใช้ PIN → เด้งกลับ Dashboard
      Navigator.pushReplacementNamed(context, '/dashboard');
    }
  }

  Future<void> _initAndLoad() async {
    final prefs = await SharedPreferences.getInstance();
    _emailOrGuest = await _currentEmailOrGuest();

    final pin = prefs.getString(_pinKeyFor(_emailOrGuest));
    setState(() {
      _savedPin = pin;
      _isSettingPin = (pin == null || pin.isEmpty);
    });
  }

  Future<void> _savePin(String pin) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pinKeyFor(_emailOrGuest), pin);
    await prefs.setBool(_hasPinKeyFor(_emailOrGuest), true);
  }

  Future<void> _removePin() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_pinKeyFor(_emailOrGuest));
    await prefs.setBool(_hasPinKeyFor(_emailOrGuest), false);
  }

  void _finishUnlocked() {
    // ถ้าหน้านี้ถูก push มาจากที่อื่น → pop กลับพร้อมผลลัพธ์
    if (Navigator.canPop(context)) {
      Navigator.pop(context, true);
    } else {
      // ถ้าหน้านี้เป็น root (เช่น เปิดจาก Splash) → ไป Dashboard แทน
      Navigator.pushNamedAndRemoveUntil(context, '/dashboard', (_) => false);
    }
  }

  void _onKeyTap(String key) {
    if (_currentInput.length >= pinLength) return;
    setState(() => _currentInput += key);

    if (_currentInput.length == pinLength) {
      Future.delayed(const Duration(milliseconds: 120), _handleComplete);
    }
  }

  void _onBackspace() {
    if (_currentInput.isEmpty) return;
    setState(() => _currentInput = _currentInput.substring(0, _currentInput.length - 1));
  }

  void _onClear() {
    setState(() => _currentInput = '');
  }

  void _handleComplete() async {
    if (_isSettingPin) {
      if (_firstEntry.isEmpty) {
        setState(() {
          _firstEntry = _currentInput;
          _currentInput = '';
        });
        _showSnack('กรุณากรอก PIN อีกครั้งเพื่อยืนยัน');
      } else {
        if (_currentInput == _firstEntry) {
          await _savePin(_currentInput);
          _showSnack('ตั้งค่า PIN สำเร็จ');
          if (!mounted) return;
          _finishUnlocked();
        } else {
          setState(() {
            _firstEntry = '';
            _currentInput = '';
          });
          _showSnack('PIN ไม่ตรงกัน ลองใหม่อีกครั้ง');
        }
      }
    } else {
      if (_currentInput == _savedPin) {
        _showSnack('ปลดล็อกสำเร็จ');
        if (!mounted) return;
        _finishUnlocked();
      } else {
        setState(() => _currentInput = '');
        _showSnack('PIN ไม่ถูกต้อง');
      }
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _confirmRemovePin() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('ลบ PIN'),
        content: const Text('ต้องการปิดการใช้ PIN สำหรับบัญชีนี้หรือไม่?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('ยกเลิก')),
          TextButton(onPressed: () => Navigator.pop(context, true),  child: const Text('ตกลง')),
        ],
      ),
    );

    if (ok == true) {
      await _removePin();
      setState(() {
        _savedPin = null;
        _isSettingPin = true;
        _firstEntry = '';
        _currentInput = '';
      });
      _showSnack('ปิดการใช้ PIN แล้ว');
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    final bool isConfirmStep = _isSettingPin && _firstEntry.isNotEmpty;
    final String titleText = widget.title ??
        (_isSettingPin ? (isConfirmStep ? 'ยืนยัน PIN' : 'ตั้งค่า PIN') : 'กรอก PIN');
    final String subtitleText = _isSettingPin
        ? (isConfirmStep ? 'กรอก PIN อีกครั้งให้ตรงกับครั้งแรก' : 'ตั้ง PIN ความยาว $pinLength หลัก')
        : 'กรอก PIN เพื่อปลดล็อก';

    return Scaffold(
      backgroundColor: cs.background,
      appBar: AppBar(
        title: Text(titleText),
        centerTitle: true,
        actions: [
          if (_savedPin != null && _savedPin!.isNotEmpty && !_isSettingPin)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'ลบ PIN',
              onPressed: _confirmRemovePin,
            ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
          child: Column(
            children: [
              const SizedBox(height: 12),
              Text(subtitleText, style: text.bodyMedium?.copyWith(color: cs.onSurfaceVariant), textAlign: TextAlign.center),
              const SizedBox(height: 28),
              _PinDots(length: pinLength, filled: _currentInput.length),
              const Spacer(),
              _Numpad(
                onKeyTap: _onKeyTap,
                onBackspace: _onBackspace,
                onClear: _onClear,
                enableClear: _currentInput.isNotEmpty,
                primaryColor: cs.primary,
                iconColor: cs.onSurface,
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

/// วิดเจ็ตแสดงจุด PIN
class _PinDots extends StatelessWidget {
  const _PinDots({required this.length, required this.filled});

  final int length;
  final int filled;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(length, (i) {
        final bool isFilled = i < filled;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          margin: const EdgeInsets.symmetric(horizontal: 8),
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isFilled ? cs.primary : cs.surfaceVariant,
            border: Border.all(color: cs.outlineVariant),
          ),
        );
      }),
    );
  }
}

/// แป้นตัวเลข
class _Numpad extends StatelessWidget {
  const _Numpad({
    required this.onKeyTap,
    required this.onBackspace,
    required this.onClear,
    required this.enableClear,
    required this.primaryColor,
    required this.iconColor,
  });

  final void Function(String) onKeyTap;
  final VoidCallback onBackspace;
  final VoidCallback onClear;
  final bool enableClear;
  final Color primaryColor;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    Widget keyButton(String label) {
      return _NumKey(
        child: Text(label, style: TextStyle(fontSize: 22, color: cs.onSurface)),
        onTap: () => onKeyTap(label),
      );
    }

    return Column(
      children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: ['1','2','3'].map(keyButton).toList()),
        const SizedBox(height: 12),
        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: ['4','5','6'].map(keyButton).toList()),
        const SizedBox(height: 12),
        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: ['7','8','9'].map(keyButton).toList()),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _NumKey(
              onTap: enableClear ? onClear : null,
              child: Icon(Icons.close, color: enableClear ? iconColor : cs.outlineVariant),
            ),
            keyButton('0'),
            _NumKey(
              onTap: onBackspace,
              child: Icon(Icons.backspace_outlined, color: iconColor),
            ),
          ],
        ),
      ],
    );
  }
}

class _NumKey extends StatelessWidget {
  const _NumKey({required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 78,
        height: 56,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: cs.outlineVariant),
        ),
        child: child,
      ),
    );
  }
}
