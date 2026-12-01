import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/school/school_repository.dart';
import '../../../infrastructure/database/app_database.dart';
import '../../../infrastructure/database/repositories/school_repository_impl.dart';
import '../../students/presentation/student_providers.dart';

final schoolRepositoryProvider = Provider<SchoolRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return SchoolRepositoryImpl(db);
});

final schoolProfileProvider = StreamProvider<School?>((ref) {
  return ref.watch(schoolRepositoryProvider).watchSchool();
});
