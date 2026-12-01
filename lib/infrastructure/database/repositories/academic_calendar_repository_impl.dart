import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../domain/academic_calendar/academic_calendar_repository.dart';
import '../app_database.dart';

class AcademicCalendarRepositoryImpl implements AcademicCalendarRepository {
  AcademicCalendarRepositoryImpl(this._db);
  final AppDatabase _db;
  final _uuid = const Uuid();

  // ==========================================
  // HELPERS
  // ==========================================

  void _validateInterval(DateTime start, DateTime end, {String context = ''}) {
    if (!start.isBefore(end)) {
      throw AcademicCalendarException(
        'Tanggal mulai harus lebih awal dari tanggal selesai'
        '${context.isEmpty ? '' : ' ($context)'}.',
      );
    }
  }

  bool _overlaps(
    DateTime aStart,
    DateTime aEnd,
    DateTime bStart,
    DateTime bEnd,
  ) {
    // Interval [aStart, aEnd) vs [bStart, bEnd)
    return aStart.isBefore(bEnd) && bStart.isBefore(aEnd);
  }

  // ==========================================
  // ACADEMIC YEARS
  // ==========================================

  @override
  Stream<List<AcademicYear>> watchYears() {
    return (_db.select(_db.academicYears)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([
            (t) =>
                OrderingTerm(expression: t.startDate, mode: OrderingMode.desc),
          ]))
        .watch();
  }

  @override
  Future<List<AcademicYear>> getYears() async {
    return await (_db.select(_db.academicYears)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([
            (t) =>
                OrderingTerm(expression: t.startDate, mode: OrderingMode.desc),
          ]))
        .get();
  }

  @override
  Future<AcademicYear?> getActiveYear() async {
    return await (_db.select(_db.academicYears)
          ..where((t) => t.deletedAt.isNull())
          ..where((t) => t.isActive.equals(true))
          ..limit(1))
        .getSingleOrNull();
  }

  @override
  Future<AcademicYear> createYear({
    required String label,
    required DateTime startDate,
    required DateTime endDate,
    bool isActive = false,
  }) async {
    _validateInterval(startDate, endDate, context: 'tahun akademik');

    return await _db.transaction(() async {
      if (isActive) {
        // Nonaktifkan tahun lain dulu
        await _db
            .update(_db.academicYears)
            .write(const AcademicYearsCompanion(isActive: Value(false)));
      }

      final id = _uuid.v4();
      await _db
          .into(_db.academicYears)
          .insert(
            AcademicYearsCompanion.insert(
              id: id,
              label: label,
              startDate: startDate,
              endDate: endDate,
              isActive: Value(isActive),
            ),
          );

      return (await (_db.select(
        _db.academicYears,
      )..where((t) => t.id.equals(id))).getSingle());
    });
  }

  @override
  Future<void> updateYear({
    required String id,
    required String label,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    _validateInterval(startDate, endDate, context: 'tahun akademik');

    await (_db.update(_db.academicYears)..where((t) => t.id.equals(id))).write(
      AcademicYearsCompanion(
        label: Value(label),
        startDate: Value(startDate),
        endDate: Value(endDate),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  @override
  Future<void> setActiveYear(String id) async {
    await _db.transaction(() async {
      // Nonaktifkan semua
      await _db
          .update(_db.academicYears)
          .write(const AcademicYearsCompanion(isActive: Value(false)));
      // Aktifkan yang dipilih
      await (_db.update(
        _db.academicYears,
      )..where((t) => t.id.equals(id))).write(
        AcademicYearsCompanion(
          isActive: const Value(true),
          updatedAt: Value(DateTime.now()),
        ),
      );
    });
  }

  @override
  Future<void> deleteYear(String id) async {
    await (_db.update(_db.academicYears)..where((t) => t.id.equals(id))).write(
      AcademicYearsCompanion(
        deletedAt: Value(DateTime.now()),
        isActive: const Value(false),
      ),
    );
  }

  // ==========================================
  // ACADEMIC PERIODS
  // ==========================================

  @override
  Stream<List<AcademicPeriod>> watchPeriods(String academicYearId) {
    return (_db.select(_db.academicPeriods)
          ..where(
            (t) =>
                t.academicYearId.equals(academicYearId) & t.deletedAt.isNull(),
          )
          ..orderBy([
            (t) =>
                OrderingTerm(expression: t.startDate, mode: OrderingMode.asc),
          ]))
        .watch();
  }

  @override
  Future<List<AcademicPeriod>> getPeriods(String academicYearId) async {
    return await (_db.select(_db.academicPeriods)
          ..where(
            (t) =>
                t.academicYearId.equals(academicYearId) & t.deletedAt.isNull(),
          )
          ..orderBy([
            (t) =>
                OrderingTerm(expression: t.startDate, mode: OrderingMode.asc),
          ]))
        .get();
  }

  @override
  Future<AcademicPeriod?> getActivePeriod(String academicYearId) async {
    return await (_db.select(_db.academicPeriods)
          ..where((t) => t.deletedAt.isNull())
          ..where((t) => t.academicYearId.equals(academicYearId))
          ..where((t) => t.isActive.equals(true))
          ..limit(1))
        .getSingleOrNull();
  }

  Future<List<AcademicPeriod>> _siblingPeriods(
    String academicYearId, {
    String? excludeId,
  }) async {
    final query = _db.select(_db.academicPeriods)
      ..where((t) => t.academicYearId.equals(academicYearId))
      ..where((t) => t.deletedAt.isNull());
    if (excludeId != null) {
      query.where((t) => t.id.equals(excludeId).not());
    }
    return await query.get();
  }

  @override
  Future<AcademicPeriod> createPeriod({
    required String academicYearId,
    required String label,
    required DateTime startDate,
    required DateTime endDate,
    bool isActive = false,
  }) async {
    _validateInterval(startDate, endDate, context: 'periode akademik');

    return await _db.transaction(() async {
      // Cek parent year ada
      final parent =
          await (_db.select(_db.academicYears)
                ..where((t) => t.id.equals(academicYearId))
                ..where((t) => t.deletedAt.isNull()))
              .getSingleOrNull();
      if (parent == null) {
        throw const AcademicCalendarException(
          'Tahun akademik induk tidak ditemukan atau sudah dihapus.',
        );
      }

      // Cek periode harus berada di dalam tahun
      if (startDate.isBefore(parent.startDate) ||
          endDate.isAfter(parent.endDate)) {
        throw const AcademicCalendarException(
          'Periode harus berada di dalam rentang tahun akademik induk.',
        );
      }

      // Cek overlap dengan periode lain di tahun yang sama
      final siblings = await _siblingPeriods(academicYearId);
      for (final sibling in siblings) {
        if (_overlaps(startDate, endDate, sibling.startDate, sibling.endDate)) {
          throw AcademicCalendarException(
            'Periode baru tumpang tindih dengan periode "${sibling.label}".',
          );
        }
      }

      if (isActive) {
        // Nonaktifkan periode lain di tahun ini
        await (_db.update(_db.academicPeriods)
              ..where((t) => t.academicYearId.equals(academicYearId)))
            .write(const AcademicPeriodsCompanion(isActive: Value(false)));
      }

      final id = _uuid.v4();
      await _db
          .into(_db.academicPeriods)
          .insert(
            AcademicPeriodsCompanion.insert(
              id: id,
              academicYearId: academicYearId,
              label: label,
              startDate: startDate,
              endDate: endDate,
              isActive: Value(isActive),
            ),
          );

      return (await (_db.select(
        _db.academicPeriods,
      )..where((t) => t.id.equals(id))).getSingle());
    });
  }

  @override
  Future<void> updatePeriod({
    required String id,
    required String label,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    _validateInterval(startDate, endDate, context: 'periode akademik');

    await _db.transaction(() async {
      final current = await (_db.select(
        _db.academicPeriods,
      )..where((t) => t.id.equals(id))).getSingleOrNull();
      if (current == null) {
        throw const AcademicCalendarException('Periode tidak ditemukan.');
      }

      final parent = await (_db.select(
        _db.academicYears,
      )..where((t) => t.id.equals(current.academicYearId))).getSingleOrNull();
      if (parent != null) {
        if (startDate.isBefore(parent.startDate) ||
            endDate.isAfter(parent.endDate)) {
          throw const AcademicCalendarException(
            'Periode harus berada di dalam rentang tahun akademik induk.',
          );
        }
      }

      final siblings = await _siblingPeriods(
        current.academicYearId,
        excludeId: id,
      );
      for (final sibling in siblings) {
        if (_overlaps(startDate, endDate, sibling.startDate, sibling.endDate)) {
          throw AcademicCalendarException(
            'Periode tumpang tindih dengan periode "${sibling.label}".',
          );
        }
      }

      await (_db.update(
        _db.academicPeriods,
      )..where((t) => t.id.equals(id))).write(
        AcademicPeriodsCompanion(
          label: Value(label),
          startDate: Value(startDate),
          endDate: Value(endDate),
          updatedAt: Value(DateTime.now()),
        ),
      );
    });
  }

  @override
  Future<void> setActivePeriod(String academicYearId, String periodId) async {
    await _db.transaction(() async {
      await (_db.update(_db.academicPeriods)
            ..where((t) => t.academicYearId.equals(academicYearId)))
          .write(const AcademicPeriodsCompanion(isActive: Value(false)));
      await (_db.update(
        _db.academicPeriods,
      )..where((t) => t.id.equals(periodId))).write(
        AcademicPeriodsCompanion(
          isActive: const Value(true),
          updatedAt: Value(DateTime.now()),
        ),
      );
    });
  }

  @override
  Future<void> deletePeriod(String id) async {
    await (_db.update(
      _db.academicPeriods,
    )..where((t) => t.id.equals(id))).write(
      AcademicPeriodsCompanion(
        deletedAt: Value(DateTime.now()),
        isActive: const Value(false),
      ),
    );
  }
}
