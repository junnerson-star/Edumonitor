import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_snackbar.dart';
import '../../../domain/academic_calendar/academic_calendar_repository.dart';
import '../../../infrastructure/database/app_database.dart';
import 'academic_calendar_providers.dart';

class AcademicPeriodTab extends ConsumerStatefulWidget {
  const AcademicPeriodTab({super.key});

  @override
  ConsumerState<AcademicPeriodTab> createState() => _AcademicPeriodTabState();
}

class _AcademicPeriodTabState extends ConsumerState<AcademicPeriodTab> {
  String? _selectedYearId;

  @override
  Widget build(BuildContext context) {
    final yearsAsync = ref.watch(academicYearsProvider);

    return yearsAsync.when(
      data: (years) {
        if (years.isEmpty) {
          return const Center(
            child: Text(
              'Belum ada tahun akademik.\nTambahkan di tab "Tahun Akademik" terlebih dahulu.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, height: 1.5),
            ),
          );
        }

        // Auto-select active year or first year
        if (_selectedYearId == null ||
            !years.any((y) => y.id == _selectedYearId)) {
          final active = years.where((y) => y.isActive).toList();
          _selectedYearId = active.isNotEmpty
              ? active.first.id
              : years.first.id;
        }

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: DropdownButtonFormField<String>(
                initialValue: _selectedYearId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Tahun Akademik',
                  border: OutlineInputBorder(),
                ),
                items: years
                    .map(
                      (y) =>
                          DropdownMenuItem(value: y.id, child: Text(y.label)),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _selectedYearId = v);
                },
              ),
            ),
            Expanded(child: _PeriodsList(yearId: _selectedYearId!)),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }
}

class _PeriodsList extends ConsumerWidget {
  final String yearId;
  const _PeriodsList({required this.yearId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final periodsAsync = ref.watch(academicPeriodsProvider(yearId));

    return Scaffold(
      body: periodsAsync.when(
        data: (periods) {
          if (periods.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.event, size: 64, color: Colors.grey.shade400),
                    const SizedBox(height: 16),
                    const Text(
                      'Belum ada periode',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Tambahkan periode seperti "Ganjil" atau "Genap".\n'
                      'Periode tidak boleh tumpang tindih dalam satu tahun.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey, height: 1.5),
                    ),
                  ],
                ),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: periods.length,
            itemBuilder: (context, index) {
              return _PeriodCard(yearId: yearId, period: periods[index]);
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
        label: const Text('Periode'),
      ),
    );
  }

  void _showForm(
    BuildContext context,
    WidgetRef ref, [
    AcademicPeriod? existing,
  ]) {
    final labelController = TextEditingController(text: existing?.label ?? '');
    DateTime startDate = existing?.startDate ?? DateTime.now();
    DateTime endDate =
        existing?.endDate ?? DateTime.now().add(const Duration(days: 90));
    bool isActive = existing?.isActive ?? false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(existing == null ? 'Tambah Periode' : 'Edit Periode'),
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
                      hintText: 'Contoh: Ganjil',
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
                      title: const Text('Jadikan Periode Aktif'),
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
                        .createPeriod(
                          academicYearId: yearId,
                          label: label,
                          startDate: startDate,
                          endDate: endDate,
                          isActive: isActive,
                        );
                  } else {
                    await ref
                        .read(academicCalendarRepositoryProvider)
                        .updatePeriod(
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

class _PeriodCard extends ConsumerWidget {
  final String yearId;
  final AcademicPeriod period;
  const _PeriodCard({required this.yearId, required this.period});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.teal.shade100,
          child: Icon(Icons.event, color: Colors.teal.shade700, size: 20),
        ),
        title: Row(
          children: [
            Text(
              period.label,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            if (period.isActive) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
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
        subtitle: Text(
          '${_PeriodsList._formatDate(period.startDate)} — '
          '${_PeriodsList._formatDate(period.endDate)}',
          style: const TextStyle(fontSize: 12),
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (value) async {
            if (value == 'active') {
              await ref
                  .read(academicCalendarRepositoryProvider)
                  .setActivePeriod(yearId, period.id);
            } else if (value == 'edit') {
              _PeriodsListShowFormHelper.open(context, ref, yearId, period);
            } else if (value == 'delete') {
              await _confirmDelete(context, ref);
            }
          },
          itemBuilder: (_) => [
            if (!period.isActive)
              const PopupMenuItem(
                value: 'active',
                child: ListTile(
                  leading: Icon(Icons.check_circle, color: Colors.green),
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
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Periode?'),
        content: Text('"${period.label}" akan dihapus.'),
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
      await ref
          .read(academicCalendarRepositoryProvider)
          .deletePeriod(period.id);
    }
  }
}

class _PeriodsListShowFormHelper {
  static void open(
    BuildContext context,
    WidgetRef ref,
    String yearId,
    AcademicPeriod period,
  ) {
    // Re-use the same _showForm by accessing via a synthetic ConsumerWidget
    // For simplicity, cast to _PeriodsList
    final list = _PeriodsList(yearId: yearId);
    list._showForm(context, ref, period);
  }
}
