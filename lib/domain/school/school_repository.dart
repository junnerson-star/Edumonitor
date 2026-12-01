import '../../infrastructure/database/app_database.dart';

abstract interface class SchoolRepository {
  /// Mengembalikan profil sekolah (single-row). Null jika belum dibuat.
  Future<School?> getSchool();

  Stream<School?> watchSchool();

  /// Membuat atau memperbarui profil sekolah (single-row).
  Future<void> upsertSchool({
    required String name,
    String? npsn,
    String? address,
    String? contact,
    String? logoPath,
    String? headmasterName,
  });
}
