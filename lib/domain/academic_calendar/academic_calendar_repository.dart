import '../../infrastructure/database/app_database.dart';

/// Exception khusus domain kalender akademik.
class AcademicCalendarException implements Exception {
  const AcademicCalendarException(this.message);
  final String message;

  @override
  String toString() => 'AcademicCalendarException: $message';
}

abstract interface class AcademicCalendarRepository {
  // --- ACADEMIC YEARS ---
  Stream<List<AcademicYear>> watchYears();
  Future<List<AcademicYear>> getYears();
  Future<AcademicYear?> getActiveYear();

  Future<AcademicYear> createYear({
    required String label,
    required DateTime startDate,
    required DateTime endDate,
    bool isActive = false,
  });

  Future<void> updateYear({
    required String id,
    required String label,
    required DateTime startDate,
    required DateTime endDate,
  });

  /// Set hanya satu tahun menjadi aktif. Otomatis menonaktifkan tahun lain.
  Future<void> setActiveYear(String id);

  Future<void> deleteYear(String id);

  // --- ACADEMIC PERIODS ---
  Stream<List<AcademicPeriod>> watchPeriods(String academicYearId);
  Future<List<AcademicPeriod>> getPeriods(String academicYearId);
  Future<AcademicPeriod?> getActivePeriod(String academicYearId);

  Future<AcademicPeriod> createPeriod({
    required String academicYearId,
    required String label,
    required DateTime startDate,
    required DateTime endDate,
    bool isActive = false,
  });

  Future<void> updatePeriod({
    required String id,
    required String label,
    required DateTime startDate,
    required DateTime endDate,
  });

  Future<void> setActivePeriod(String academicYearId, String periodId);

  Future<void> deletePeriod(String id);
}
