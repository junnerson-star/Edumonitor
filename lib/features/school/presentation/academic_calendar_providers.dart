import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/academic_calendar/academic_calendar_repository.dart';
import '../../../infrastructure/database/app_database.dart';
import '../../../infrastructure/database/repositories/academic_calendar_repository_impl.dart';
import '../../students/presentation/student_providers.dart';

final academicCalendarRepositoryProvider = Provider<AcademicCalendarRepository>(
  (ref) {
    final db = ref.watch(databaseProvider);
    return AcademicCalendarRepositoryImpl(db);
  },
);

final academicYearsProvider = StreamProvider<List<AcademicYear>>((ref) {
  return ref.watch(academicCalendarRepositoryProvider).watchYears();
});

final academicPeriodsProvider =
    StreamProvider.family<List<AcademicPeriod>, String>((ref, yearId) {
      return ref.watch(academicCalendarRepositoryProvider).watchPeriods(yearId);
    });
