// Form tambah akun manual — tanpa batas jumlah.
//
// Yang diminta cuma: layanan, nama tugas, nama akun, alamat situs.
// TIDAK PERNAH meminta email login, password, atau token.
import 'package:flutter/material.dart';

import '../models.dart';

class AddAccountScreen extends StatefulWidget {
  const AddAccountScreen({super.key, required this.storeHasSameService});

  /// Dipanggil dengan serviceId buat cek apakah layanan ini sudah ada.
  final bool Function(String serviceId) storeHasSameService;

  @override
  State<AddAccountScreen> createState() => _AddAccountScreenState();
}

class _AddAccountScreenState extends State<AddAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  String _serviceId = servicePresets.first.id;
  final _taskController = TextEditingController();
  final _labelController = TextEditingController();
  final _urlController =
      TextEditingController(text: servicePresets.first.url);

  @override
  void dispose() {
    _taskController.dispose();
    _labelController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  void _onServiceChanged(String? value) {
    if (value == null) return;
    final preset = presetFor(value);
    setState(() {
      _serviceId = value;
      // Isi ulang alamat bawaan layanan; Bibul boleh ubah sendiri.
      _urlController.text = preset.url;
    });
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final preset = presetFor(_serviceId);
    final account = AiAccount(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      serviceId: _serviceId,
      serviceName: preset.name,
      task: _taskController.text.trim(),
      accountLabel: _labelController.text.trim(),
      url: _urlController.text.trim(),
      createdAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    Navigator.of(context).pop(account);
  }

  @override
  Widget build(BuildContext context) {
    final preset = presetFor(_serviceId);
    final duplicate = widget.storeHasSameService(_serviceId);
    return Scaffold(
      appBar: AppBar(title: const Text('Tambah Akun')),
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
                hintText: 'mis. Riset bounty, Nulis cerita',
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
                hintText: 'mis. akun utama, akun kedua',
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
                  return 'Alamat tidak valid — contoh: https://claude.ai';
                }
                return null;
              },
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _save,
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('Simpan Akun'),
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
