import 'package:flutter/material.dart';

import 'widgets/profile_tab.dart';
import 'widgets/emergency_tab.dart';
import 'widgets/stats_tab.dart';

class AppScaffold extends StatelessWidget {
  const AppScaffold({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('الإعدادات'),
          centerTitle: true,
          backgroundColor: Colors.red.shade700,
          elevation: 0,
          bottom: const TabBar(
            indicatorColor: Colors.white,
            tabs: [
              Tab(text: 'الملف الشخصي', icon: Icon(Icons.person)),
              Tab(text: 'الطوارئ', icon: Icon(Icons.sos)),
              Tab(text: 'الإحصائيات', icon: Icon(Icons.analytics)),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            ProfileTab(),
            EmergencyTab(),
            StatsTab(),
          ],
        ),
      ),
    );
  }
}
