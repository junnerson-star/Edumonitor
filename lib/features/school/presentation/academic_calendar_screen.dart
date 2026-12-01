import 'package:flutter/material.dart';

import 'academic_period_tab.dart';
import 'academic_year_tab.dart';

class AcademicCalendarScreen extends StatelessWidget {
  const AcademicCalendarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Kalender Akademik'),
          backgroundColor: Colors.teal,
          foregroundColor: Colors.white,
          bottom: const TabBar(
            indicatorColor: Colors.white,
            tabs: [
              Tab(text: 'Tahun Akademik', icon: Icon(Icons.calendar_month)),
              Tab(text: 'Periode', icon: Icon(Icons.event)),
            ],
          ),
        ),
        body: const TabBarView(
          children: [AcademicYearTab(), AcademicPeriodTab()],
        ),
      ),
    );
  }
}
