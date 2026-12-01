import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_snackbar.dart';
import '../../../domain/academic_calendar/academic_calendar_repository.dart';
import '../../../infrastructure/database/app_database.dart';
import 'academic_calendar_providers.dart';

class AcademicYearTab extends ConsumerWidget {
  const AcademicYearTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final yearsAsync = ref.watch(academicYearsProvider);

    return Scaffold(
      body: yearsAsync.when(
        data: (years) {
          if (years.isEmpty) {
            return _EmptyState(onCreate: () => _showForm(context, ref));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: years.length,
            itemBuilder: (context, index) {
              return _YearCard(year: years[index]);
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showForm(context, ref),
        backgroundColor: Colors.teal,
        icon: const Icon(Icons.add),
        label: const Text('Tahun'),
      ),
    );
  }

  static void _showForm(
    BuildContext context,
    WidgetRef ref, [
    AcademicYear? existing,
  ]) {
    final labelController = TextEditingController(text: existing?.label ?? '');
    DateTime startDate =
        existing?.startDate ?? DateTime(DateTime.now().year, 7, 1);
    DateTime endDate =
        existing?.endDate ?? DateTime(DateTime.now().year + 1, 6, 30);
    bool isActive = existing?.isActive ?? false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(
            existing == null ? 'Tambah Tahun Akademik' : 'Edit Tahun',
          ),
          content: SingleChildScrollView(
            child: SizedBox(
              width: 400,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: labelController,
                    decoration: const InputDecoration(
                      labelText: 'Label',
                      hintText: 'Contoh: 2026/2027',
                      border: OutlineInputBorder(),
                    ),
                    autofocus: true,
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    leading: const Icon(
                      Icons.calendar_today,
                      color: Colors.teal,
                    ),
                    title: const Text('Tanggal Mulai'),
                    subtitle: Text(_formatDate(startDate)),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: startDate,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null) setState(() => startDate = picked);
                    },
                  ),
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    leading: const Icon(
                      Icons.calendar_today,
                      color: Colors.teal,
                    ),
                    title: const Text('Tanggal Selesai'),
                    subtitle: Text(_formatDate(endDate)),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: endDate,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null) setState(() => endDate = picked);
                    },
                  ),
                  if (existing == null)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Jadikan Tahun Aktif'),
                      value: isActive,
                      activeThumbColor: Colors.teal,
                      onChanged: (v) => setState(() => isActive = v),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () async {
                final label = labelController.text.trim();
                if (label.isEmpty) {
                  AppSnackbar.error(context, 'Label wajib diisi');
                  return;
                }
                try {
                  if (existing == null) {
                    await ref
                        .read(academicCalendarRepositoryProvider)
                        .createYear(
                          label: label,
                          startDate: startDate,
                          endDate: endDate,
                          isActive: isActive,
                        );
                  } else {
                    await ref
                        .read(academicCalendarRepositoryProvider)
                        .updateYear(
                          id: existing.id,
                          label: label,
                          startDate: startDate,
                          endDate: endDate,
                        );
                  }
                  if (ctx.mounted) Navigator.pop(ctx);
                } on AcademicCalendarException catch (e) {
                  if (context.mounted) {
                    AppSnackbar.error(context, e.message);
                  }
                } catch (e) {
                  if (context.mounted) {
                    AppSnackbar.error(context, 'Gagal: $e');
                  }
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  static String _formatDate(DateTime dt) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onCreate;
  const _EmptyState({required this.onCreate});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.teal.shade50,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.calendar_month,
                size: 64,
                color: Colors.teal,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Belum Ada Tahun Akademik',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Tambahkan tahun akademik sebagai wadah data kelas, siswa, '
              'dan aktivitas pembelajaran.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, height: 1.5),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add),
              label: const Text('Tambah Tahun Pertama'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.teal,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _YearCard extends ConsumerWidget {
  final AcademicYear year;
  const _YearCard({required this.year});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.calendar_month, color: Colors.teal, size: 28),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            year.label,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (year.isActive) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.green.shade50,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                'Aktif',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.green.shade800,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${AcademicYearTab._formatDate(year.startDate)} — '
                        '${AcademicYearTab._formatDate(year.endDate)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) async {
                    if (value == 'active') {
                      await ref
                          .read(academicCalendarRepositoryProvider)
                          .setActiveYear(year.id);
                    } else if (value == 'edit') {
                      AcademicYearTab._showForm(context, ref, year);
                    } else if (value == 'delete') {
                      await _confirmDelete(context, ref);
                    }
                  },
                  itemBuilder: (_) => [
                    if (!year.isActive)
                      const PopupMenuItem(
                        value: 'active',
                        child: ListTile(
                          leading: Icon(
                            Icons.check_circle,
                            color: Colors.green,
                          ),
                          title: Text('Jadikan Aktif'),
                        ),
                      ),
                    const PopupMenuItem(
                      value: 'edit',
                      child: ListTile(
                        leading: Icon(Icons.edit, color: Colors.blue),
                        title: Text('Edit'),
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: ListTile(
                        leading: Icon(Icons.delete, color: Colors.red),
                        title: Text('Hapus'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Tahun Akademik?'),
        content: Text('"${year.label}" akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(academicCalendarRepositoryProvider).deleteYear(year.id);
    }
  }
}
