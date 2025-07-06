import 'package:flutter/material.dart';
import 'Note_page.dart';
import 'Goal_page.dart';
import 'bar_chart_page.dart';
import 'Dashboard_page.dart';
import 'Diary_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool _isDarkMode = false;

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.of(context).size;
    final scaleW = screen.width / 412;
    final scaleH = screen.height / 917;
    final fontScale = (scaleW + scaleH) / 2;

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/profile_bg.png',
              fit: BoxFit.cover,
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.only(top: 40 * scaleH, bottom: 32 * scaleH),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildBox(
                    child: Row(
                      children: [
                        const Icon(Icons.person, size: 40),
                        SizedBox(width: 20 * scaleW),
                        Text("gram", style: TextStyle(fontSize: 28 * fontScale, fontFamily: 'panallure_regular')),
                        const Spacer(),
                        const Icon(Icons.arrow_forward_ios, size: 16),
                      ],
                    ),
                    padding: EdgeInsets.all(30 * scaleW),
                    margin: EdgeInsets.symmetric(horizontal: 30 * scaleW),
                  ),
                  SizedBox(height: 28 * scaleH),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 24 * scaleW),
                    child: Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const DiaryPage()),
                              );
                            },
                            child: _buildBox(
                              child: _buildIconCard(Icons.edit_note, "ไดอารี่ของฉัน", scaleW, fontScale),
                              padding: EdgeInsets.symmetric(vertical: 20 * scaleW),
                            ),
                          ),
                        ),
                        SizedBox(width: 6 * scaleW),
                        Expanded(
                          child: _buildBox(
                            child: _buildIconCard(Icons.track_changes, "เป้าหมายที่ทำสำเร็จ", scaleW, fontScale),
                            padding: EdgeInsets.symmetric(vertical: 16 * scaleW),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 28 * scaleH),
                  _buildBox(
                    child: _buildSettingRow(Icons.emoji_events_outlined, "Goal Streak", fontScale, trailing: const Icon(Icons.emoji_events_outlined)),
                    padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12),
                  ),
                  _buildBox(
                    child: _buildSettingRow(Icons.lock_outline, "PIN Lock", fontScale, trailing: const Text("OFF")),
                    padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12),
                  ),
                  _buildBox(
                    child: _buildSettingRow(
                      Icons.dark_mode_outlined,
                      "Dark mode",
                      fontScale,
                      trailing: Switch(
                        value: _isDarkMode,
                        onChanged: (value) {
                          setState(() {
                            _isDarkMode = value;
                          });
                        },
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12),
                  ),
                  SizedBox(height: 80 * scaleH),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const NotePage()));
        },
        backgroundColor: Colors.white,
        shape: const CircleBorder(side: BorderSide(width: 2, color: Colors.black)),
        child: const Icon(Icons.add, color: Colors.black),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        color: Colors.lightBlue[100],
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.calendar_today_outlined),
                onPressed: () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const DashboardPage()));
                },
              ),
              IconButton(
                icon: const Icon(Icons.bar_chart),
                onPressed: () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const BarChartPage()));
                },
              ),
              const SizedBox(width: 48),
              IconButton(
                icon: const Icon(Icons.sticky_note_2_outlined),
                onPressed: () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const GoalPage()));
                },
              ),
              IconButton(
                icon: const Icon(Icons.person_outline),
                onPressed: () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfilePage()));
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBox({
    required Widget child,
    EdgeInsetsGeometry? padding,
    EdgeInsetsGeometry? margin,
    double? width,
    double? height,
    Color backgroundColor = Colors.white,
    BorderRadius? borderRadius,
  }) {
    return Container(
      margin: margin ?? const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      padding: padding ?? const EdgeInsets.all(12),
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border.all(color: Colors.redAccent, width: 1.5),
        borderRadius: borderRadius ?? BorderRadius.circular(12),
      ),
      child: child,
    );
  }

  Widget _buildIconCard(IconData icon, String label, double scaleW, double fontScale) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 36),
        const SizedBox(height: 8),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 18 * fontScale,
            fontFamily: 'panallure_regular',
          ),
        ),
      ],
    );
  }

  Widget _buildSettingRow(IconData icon, String label, double fontScale, {Widget? trailing}) {
    return Row(
      children: [
        Icon(icon),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: TextStyle(fontSize: 20 * fontScale, fontFamily: 'panallure_regular'),
          ),
        ),
        if (trailing != null) trailing,
      ],
    );
  }
}
