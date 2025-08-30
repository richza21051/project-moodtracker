import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'providers/ui_settings_provider.dart';

// pages
import 'pages/welcome_page.dart';
import 'pages/Register_page.dart';
import 'pages/Login_page.dart';
import 'pages/Resetpassword_page.dart';
import 'pages/Dashboard_page.dart';
import 'pages/bar_chart_page.dart';
import 'pages/Splash_page.dart';   // ✅ เพิ่ม
import 'pages/PinLockPage.dart';  // ✅ เพิ่ม

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('th_TH', null);

  runApp(
    ChangeNotifierProvider(
      create: (_) => UiSettingsProvider(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final ui = context.watch<UiSettingsProvider>();

    return MaterialApp(
      title: 'Mood Tracker',
      debugShowCheckedModeBanner: false,

      // --- Thai locale ---
      locale: const Locale('th', 'TH'),
      supportedLocales: const [Locale('th', 'TH')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],

      themeMode: ui.themeMode,
      theme: ThemeData(
        fontFamily: 'PANAllure',
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6750A4),
          brightness: Brightness.light,
        ),
      ),
      darkTheme: ThemeData(
        fontFamily: 'PANAllure',
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6750A4),
          brightness: Brightness.dark,
        ),
      ),

      // ✅ เริ่มจาก SplashPage
      home: const SplashPage(),

      routes: {
        '/welcome':        (context) => const WelcomePage(),
        '/register':       (context) => const RegisterPage(),
        '/login':          (context) => const LoginPage(),
        '/reset-password': (context) => const ResetPasswordPage(),
        '/dashboard':      (context) => const DashboardPage(),
        '/bar-chart':      (context) => const BarChartPage(),
        '/splash':         (context) => const SplashPage(),
        '/pin-lock':       (context) => const PinLockPage(),
      },
    );
  }
}
