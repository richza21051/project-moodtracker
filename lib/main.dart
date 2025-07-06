import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'pages/welcome_page.dart';
import 'pages/Register_page.dart';
import 'pages/Login_page.dart';
import 'pages/Resetpassword_page.dart';
import 'pages/Dashboard_page.dart';
import 'pages/bar_chart_page.dart';



void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mood Tracker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'panallure_regular', // ✅ ใช้ฟอนต์ของคุณ
      ),
      home: const WelcomePage(),
      routes: {
        '/register': (context) => const RegisterPage(),
        '/login': (context) => const LoginPage(),
        '/reset-password': (context) => const ResetPasswordPage(),
        '/dashboard': (context) => const DashboardPage(),
        '/chart': (context) => const BarChartPage(),
      },

      // ✅ เพิ่ม Localizations เพื่อให้ DatePicker ทำงาน
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('th', 'TH'),
        Locale('en', 'US'),
      ],
    );
  }
}
