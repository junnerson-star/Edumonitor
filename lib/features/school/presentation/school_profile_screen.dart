import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_snackbar.dart';
import 'school_providers.dart';

class SchoolProfileScreen extends ConsumerStatefulWidget {
  const SchoolProfileScreen({super.key});

  @override
  ConsumerState<SchoolProfileScreen> createState() =>
      _SchoolProfileScreenState();
}

class _SchoolProfileScreenState extends ConsumerState<SchoolProfileScreen> {
  final _nameController = TextEditingController();
  final _npsnController = TextEditingController();
  final _addressController = TextEditingController();
  final _contactController = TextEditingController();
  final _headmasterController = TextEditingController();
  bool _loading = true;
  bool _saving = false;
  bool _hasProfile = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadProfile());
  }

  Future<void> _loadProfile() async {
    try {
      final school = await ref.read(schoolRepositoryProvider).getSchool();
      if (mounted) {
        setState(() {
          _hasProfile = school != null;
          if (school != null) {
            _nameController.text = school.name;
            _npsnController.text = school.npsn ?? '';
            _addressController.text = school.address ?? '';
            _contactController.text = school.contact ?? '';
            _headmasterController.text = school.headmasterName ?? '';
          }
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        AppSnackbar.error(context, 'Gagal memuat: $e');
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _save() async {
    if (_nameController.text.trim().isEmpty) {
      AppSnackbar.error(context, 'Nama sekolah wajib diisi');
      return;
    }

    setState(() => _saving = true);
    try {
      await ref
          .read(schoolRepositoryProvider)
          .upsertSchool(
            name: _nameController.text.trim(),
            npsn: _npsnController.text.trim().isEmpty
                ? null
                : _npsnController.text.trim(),
            address: _addressController.text.trim().isEmpty
                ? null
                : _addressController.text.trim(),
            contact: _contactController.text.trim().isEmpty
                ? null
                : _contactController.text.trim(),
            headmasterName: _headmasterController.text.trim().isEmpty
                ? null
                : _headmasterController.text.trim(),
          );
      if (mounted) {
        AppSnackbar.success(
          context,
          _hasProfile ? 'Profil diperbarui' : 'Profil sekolah dibuat',
        );
        setState(() => _hasProfile = true);
      }
    } catch (e) {
      if (mounted) AppSnackbar.error(context, 'Gagal menyimpan: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _npsnController.dispose();
    _addressController.dispose();
    _contactController.dispose();
    _headmasterController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Profil Sekolah'),
          backgroundColor: Colors.teal,
          foregroundColor: Colors.white,
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil Sekolah'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: Colors.teal.shade50,
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Profil Sekolah',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Identitas sekolah sebagai konteks administratif data '
                    'akademik. NPSN opsional — aplikasi tetap berfungsi '
                    'tanpa NPSN atau internet.',
                    style: TextStyle(height: 1.5),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Nama Sekolah *',
              hintText: 'Contoh: SMA Negeri 1 Jakarta',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _npsnController,
            decoration: const InputDecoration(
              labelText: 'NPSN (opsional)',
              hintText: '8 digit angka',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _headmasterController,
            decoration: const InputDecoration(
              labelText: 'Nama Kepala Sekolah (opsional)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _addressController,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Alamat (opsional)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _contactController,
            decoration: const InputDecoration(
              labelText: 'Kontak (opsional)',
              hintText: 'Telepon atau email',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _saving ? null : _save,
            icon: _saving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.save),
            label: Text(_hasProfile ? 'Simpan Perubahan' : 'Buat Profil'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.teal,
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 48),
            ),
          ),
        ],
      ),
    );
  }
}
