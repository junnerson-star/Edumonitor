import 'dart:io';

import 'package:drift/native.dart';
import 'package:edumonitor/infrastructure/database/app_database.dart';
import 'package:edumonitor/infrastructure/database/repositories/school_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tempDir;
  late AppDatabase db;
  late SchoolRepositoryImpl repo;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('edumonitor_school_');
    db = AppDatabase(NativeDatabase(File(p.join(tempDir.path, 'test.sqlite'))));
    repo = SchoolRepositoryImpl(db);
  });

  tearDown(() async {
    await db.close();
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  test('getSchool returns null on empty DB', () async {
    expect(await repo.getSchool(), isNull);
  });

  test('upsertSchool creates new profile', () async {
    await repo.upsertSchool(
      name: 'SMA Negeri 1',
      npsn: '12345678',
      address: 'Jl. Pendidikan',
    );
    final school = await repo.getSchool();
    expect(school, isNotNull);
    expect(school!.name, 'SMA Negeri 1');
    expect(school.npsn, '12345678');
  });

  test('upsertSchool updates existing profile (single-row)', () async {
    await repo.upsertSchool(name: 'SMA Lama');
    await repo.upsertSchool(name: 'SMA Baru', contact: '021-1234');

    final all = await db.select(db.schools).get();
    expect(all.length, 1);
    expect(all.first.name, 'SMA Baru');
    expect(all.first.contact, '021-1234');
    expect(all.first.revision, greaterThan(1));
  });
}
