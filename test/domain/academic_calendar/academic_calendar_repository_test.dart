import 'dart:io';

import 'package:drift/native.dart';
import 'package:edumonitor/domain/academic_calendar/academic_calendar_repository.dart';
import 'package:edumonitor/infrastructure/database/app_database.dart';
import 'package:edumonitor/infrastructure/database/repositories/academic_calendar_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tempDir;
  late AppDatabase db;
  late AcademicCalendarRepositoryImpl repo;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('edumonitor_cal_');
    db = AppDatabase(NativeDatabase(File(p.join(tempDir.path, 'test.sqlite'))));
    repo = AcademicCalendarRepositoryImpl(db);
  });

  tearDown(() async {
    await db.close();
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  // ==========================================
  // ACADEMIC YEAR
  // ==========================================

  test('createYear validates interval (start < end)', () async {
    expect(
      () => repo.createYear(
        label: '2026/2027',
        startDate: DateTime(2027, 7, 1),
        endDate: DateTime(2026, 7, 1),
      ),
      throwsA(isA<AcademicCalendarException>()),
    );
  });

  test('createYear with isActive deactivates other years', () async {
    await repo.createYear(
      label: '2025/2026',
      startDate: DateTime(2025, 7, 1),
      endDate: DateTime(2026, 6, 30),
      isActive: true,
    );
    await repo.createYear(
      label: '2026/2027',
      startDate: DateTime(2026, 7, 1),
      endDate: DateTime(2027, 6, 30),
      isActive: true,
    );

    final all = await repo.getYears();
    expect(all.length, 2);
    final active = all.where((y) => y.isActive).toList();
    expect(active.length, 1);
    expect(active.first.label, '2026/2027');
  });

  test('setActiveYear makes only one active', () async {
    final y1 = await repo.createYear(
      label: '2025/2026',
      startDate: DateTime(2025, 7, 1),
      endDate: DateTime(2026, 6, 30),
      isActive: true,
    );
    final y2 = await repo.createYear(
      label: '2026/2027',
      startDate: DateTime(2026, 7, 1),
      endDate: DateTime(2027, 6, 30),
    );

    await repo.setActiveYear(y2.id);

    final all = await repo.getYears();
    final active = all.where((y) => y.isActive).toList();
    expect(active.length, 1);
    expect(active.first.id, y2.id);

    final y1Reloaded = all.firstWhere((y) => y.id == y1.id);
    expect(y1Reloaded.isActive, isFalse);
  });

  // ==========================================
  // ACADEMIC PERIOD
  // ==========================================

  test('createPeriod rejects period outside parent year', () async {
    final year = await repo.createYear(
      label: '2026/2027',
      startDate: DateTime(2026, 7, 1),
      endDate: DateTime(2027, 6, 30),
    );

    expect(
      () => repo.createPeriod(
        academicYearId: year.id,
        label: 'Ganjil',
        startDate: DateTime(2026, 6, 1), // before parent start
        endDate: DateTime(2026, 12, 31),
      ),
      throwsA(isA<AcademicCalendarException>()),
    );
  });

  test('createPeriod rejects overlapping with sibling', () async {
    final year = await repo.createYear(
      label: '2026/2027',
      startDate: DateTime(2026, 7, 1),
      endDate: DateTime(2027, 6, 30),
    );

    await repo.createPeriod(
      academicYearId: year.id,
      label: 'Ganjil',
      startDate: DateTime(2026, 7, 1),
      endDate: DateTime(2026, 12, 31),
    );

    expect(
      () => repo.createPeriod(
        academicYearId: year.id,
        label: 'Genap (overlap)',
        startDate: DateTime(2026, 12, 1), // overlaps with Ganjil
        endDate: DateTime(2027, 6, 30),
      ),
      throwsA(isA<AcademicCalendarException>()),
    );
  });

  test('createPeriod valid (non-overlapping, within parent)', () async {
    final year = await repo.createYear(
      label: '2026/2027',
      startDate: DateTime(2026, 7, 1),
      endDate: DateTime(2027, 6, 30),
    );

    await repo.createPeriod(
      academicYearId: year.id,
      label: 'Ganjil',
      startDate: DateTime(2026, 7, 1),
      endDate: DateTime(2026, 12, 31),
      isActive: true,
    );
    await repo.createPeriod(
      academicYearId: year.id,
      label: 'Genap',
      startDate: DateTime(2027, 1, 1),
      endDate: DateTime(2027, 6, 30),
      isActive: true,
    );

    final periods = await repo.getPeriods(year.id);
    expect(periods.length, 2);
    final active = periods.where((pp) => pp.isActive).toList();
    expect(active.length, 1);
    expect(active.first.label, 'Genap');
  });

  test('setActivePeriod makes only one active per year', () async {
    final year = await repo.createYear(
      label: '2026/2027',
      startDate: DateTime(2026, 7, 1),
      endDate: DateTime(2027, 6, 30),
    );

    final p1 = await repo.createPeriod(
      academicYearId: year.id,
      label: 'Ganjil',
      startDate: DateTime(2026, 7, 1),
      endDate: DateTime(2026, 12, 31),
      isActive: true,
    );
    final p2 = await repo.createPeriod(
      academicYearId: year.id,
      label: 'Genap',
      startDate: DateTime(2027, 1, 1),
      endDate: DateTime(2027, 6, 30),
    );

    await repo.setActivePeriod(year.id, p2.id);

    final periods = await repo.getPeriods(year.id);
    final active = periods.where((pp) => pp.isActive).toList();
    expect(active.length, 1);
    expect(active.first.id, p2.id);

    final p1Reloaded = periods.firstWhere((pp) => pp.id == p1.id);
    expect(p1Reloaded.isActive, isFalse);
  });
}
