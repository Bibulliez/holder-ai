// Form tambah akun manual — tanpa batas jumlah.
//
// Yang diminta cuma: layanan, nama tugas, nama akun, alamat situs.
// TIDAK PERNAH meminta email login, password, atau token.
import 'package:flutter/material.dart';

import '../models.dart';

class AddAccountScreen extends StatefulWidget {
  const AddAccountScreen({
    super.key,
    required this.storeHasSameService,
    this.existing,
  });

  /// Dipanggil dengan serviceId buat cek apakah layanan ini sudah ada.
  final bool Function(String serviceId) storeHasSameService;

  /// Kalau diisi, form ini jadi mode ubah: field terisi data lama,
  /// disimpan dengan id yang sama (bukan akun baru).
  final AiAccount? existing;

  @override
  State<AddAccountScreen> createState() => _AddAccountScreenState();
}

class _AddAccountScreenState extends State<AddAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  late String _serviceId;
  late final TextEditingController _taskController;
  late final TextEditingController _labelController;
  late final TextEditingController _urlController;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _serviceId = existing?.serviceId ?? servicePresets.first.id;
    _taskController = TextEditingController(text: existing?.task ?? '');
    _labelController =
        TextEditingController(text: existing?.accountLabel ?? '');
    _urlController = TextEditingController(text: existing?.url ?? '');
  }

  @override
  void dispose() {
    _taskController.dispose();
    _labelController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  void _onServiceChanged(String? value) {
    if (value == null) return;
    setState(() {
      _serviceId = value;
    });
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final preset = presetFor(_serviceId);
    final existing = widget.existing;
    final account = AiAccount(
      id: existing?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      serviceId: _serviceId,
      serviceName: preset.name,
      task: _taskController.text.trim(),
      accountLabel: _labelController.text.trim(),
      url: _urlController.text.trim(),
      createdAtMs:
          existing?.createdAtMs ?? DateTime.now().millisecondsSinceEpoch,
    );
    Navigator.of(context).pop(account);
  }

  @override
  Widget build(BuildContext context) {
    final preset = presetFor(_serviceId);
    final duplicate = widget.storeHasSameService(_serviceId);
    final isEdit = widget.existing != null;
    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Ubah Akun' : 'Tambah Akun')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<String>(
              value: _serviceId,
              decoration: const InputDecoration(
                labelText: 'Layanan AI',
                border: OutlineInputBorder(),
              ),
              items: servicePresets
                  .map((p) => DropdownMenuItem(
                        value: p.id,
                        child: Text(p.name),
                      ))
                  .toList(),
              onChanged: _onServiceChanged,
            ),
            const SizedBox(height: 8),
            Text(preset.hint, style: Theme.of(context).textTheme.bodySmall),
            if (duplicate) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.amber.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Catatan: layanan ini sudah ada akunnya. Di v1, dua akun '
                  'layanan yang SAMA berbagi sesi login (WebView Android '
                  'berbagi cookie per aplikasi). Akun kedua akan membuka '
                  'sesi yang sama. Beda layanan tidak masalah.',
                ),
              ),
            ],
            const SizedBox(height: 16),
            TextFormField(
              controller: _taskController,
              decoration: const InputDecoration(
                labelText: 'Nama tugas akun ini',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Isi dulu tugasnya' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _labelController,
              decoration: const InputDecoration(
                labelText: 'Nama akun',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Isi dulu namanya' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _urlController,
              decoration: const InputDecoration(
                labelText: 'Alamat situs',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.url,
              validator: (v) {
                final text = v?.trim() ?? '';
                if (text.isEmpty) return 'Isi dulu alamat situsnya';
                final uri = Uri.tryParse(text);
                if (uri == null || !uri.hasScheme || !uri.hasAuthority) {
                  return 'Alamat tidak valid — tulis lengkap pakai https://';
                }
                return null;
              },
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _save,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(isEdit ? 'Simpan Perubahan' : 'Simpan Akun'),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Login dilakukan Bibul sendiri di dalam aplikasi, sesudah '
              'akun disimpan. Aplikasi tidak pernah meminta atau menyimpan '
              'password.',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}
