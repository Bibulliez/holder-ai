// Pengaturan kunci API buat ruang diskusi otomatis (v2).
//
// Kunci diketik Bibul di sini, tersimpan lokal di perangkat saja —
// tidak dikirim ke mana pun. Kunci yang tersimpan cuma ditampilkan
// sebagian (awal + akhir) supaya bisa dicek tanpa bocor.
import 'package:flutter/material.dart';

import '../services/ai_providers.dart';
import '../services/api_key_store.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.keyStore});

  final ApiKeyStore keyStore;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _controllers = <String, TextEditingController>{};
  final _obscured = <String, bool>{};

  @override
  void initState() {
    super.initState();
    for (final provider in AiProvider.all) {
      _controllers[provider.id] = TextEditingController();
      _obscured[provider.id] = true;
    }
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<void> _saveKey(AiProvider provider) async {
    final key = _controllers[provider.id]!.text.trim();
    if (key.isEmpty) {
      _showMessage('Isi dulu kuncinya.');
      return;
    }
    await widget.keyStore.saveKey(provider.id, key);
    _controllers[provider.id]!.clear();
    setState(() {});
    _showMessage('Kunci ${provider.name} tersimpan di perangkat.');
  }

  Future<void> _deleteKey(AiProvider provider) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Hapus kunci ${provider.name}?'),
        content: const Text(
          'Kunci dihapus dari perangkat. Diskusi otomatis pakai layanan '
          'ini berhenti sampai kunci baru dipasang.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await widget.keyStore.deleteKey(provider.id);
    setState(() {});
    _showMessage('Kunci ${provider.name} dihapus.');
  }

  String _whereToGet(AiProvider provider) {
    switch (provider.id) {
      case 'gemini':
        return 'Kunci dibuat di Google AI Studio (aistudio.google.com).';
      case 'deepseek':
        return 'Kunci dibuat di platform DeepSeek (platform.deepseek.com).';
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Kunci API buat diskusi otomatis. Kunci cuma tersimpan di '
            'perangkat ini — jangan dibagikan ke siapa pun.',
          ),
          const SizedBox(height: 16),
          ...AiProvider.all.map((provider) {
            final saved = widget.keyStore.keyFor(provider.id);
            final installed = saved != null && saved.isNotEmpty;
            final controller = _controllers[provider.id]!;
            final obscured = _obscured[provider.id]!;
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            provider.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        Chip(
                          label: Text(
                            installed ? 'Terpasang' : 'Belum terpasang',
                          ),
                        ),
                      ],
                    ),
                    if (installed) ...[
                      const SizedBox(height: 6),
                      Text('Kunci: ${ApiKeyStore.masked(saved)}'),
                    ],
                    const SizedBox(height: 6),
                    Text(_whereToGet(provider)),
                    const SizedBox(height: 10),
                    TextField(
                      controller: controller,
                      obscureText: obscured,
                      decoration: InputDecoration(
                        labelText: 'Kunci ${provider.name}',
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: Icon(
                            obscured
                                ? Icons.visibility
                                : Icons.visibility_off,
                          ),
                          tooltip: obscured ? 'Lihat kunci' : 'Sembunyikan',
                          onPressed: () => setState(
                            () => _obscured[provider.id] = !obscured,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        FilledButton(
                          onPressed: () => _saveKey(provider),
                          child: const Text('Simpan kunci'),
                        ),
                        const SizedBox(width: 8),
                        if (installed)
                          OutlinedButton(
                            onPressed: () => _deleteKey(provider),
                            child: const Text('Hapus kunci'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
