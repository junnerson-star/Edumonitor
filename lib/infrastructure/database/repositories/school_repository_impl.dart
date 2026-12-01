import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../domain/school/school_repository.dart';
import '../app_database.dart';

class SchoolRepositoryImpl implements SchoolRepository {
  SchoolRepositoryImpl(this._db);
  final AppDatabase _db;
  final _uuid = const Uuid();

  @override
  Future<School?> getSchool() async {
    final row =
        await (_db.select(_db.schools)
              ..where((t) => t.deletedAt.isNull())
              ..limit(1))
            .getSingleOrNull();
    return row;
  }

  @override
  Stream<School?> watchSchool() {
    return (_db.select(_db.schools)
          ..where((t) => t.deletedAt.isNull())
          ..limit(1))
        .watchSingleOrNull();
  }

  @override
  Future<void> upsertSchool({
    required String name,
    String? npsn,
    String? address,
    String? contact,
    String? logoPath,
    String? headmasterName,
  }) async {
    await _db.transaction(() async {
      final existing = await getSchool();

      if (existing == null) {
        // Create
        await _db
            .into(_db.schools)
            .insert(
              SchoolsCompanion.insert(
                id: _uuid.v4(),
                name: name,
                npsn: Value(npsn),
                address: Value(address),
                contact: Value(contact),
                logoPath: Value(logoPath),
                headmasterName: Value(headmasterName),
              ),
            );
      } else {
        // Update
        await (_db.update(
          _db.schools,
        )..where((t) => t.id.equals(existing.id))).write(
          SchoolsCompanion(
            name: Value(name),
            npsn: Value(npsn),
            address: Value(address),
            contact: Value(contact),
            logoPath: Value(logoPath),
            headmasterName: Value(headmasterName),
            updatedAt: Value(DateTime.now()),
            revision: Value(existing.revision + 1),
          ),
        );
      }
    });
  }
}
