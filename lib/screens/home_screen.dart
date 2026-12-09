// Beranda: daftar akun (kartu tugas + layanan + akun) + masuk ruang grup.
import 'package:flutter/material.dart';

import '../models.dart';
import '../services/api_key_store.dart';
import '../store.dart';
import 'account_chat_screen.dart';
import 'add_account_screen.dart';
import 'group_list_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.store});

  final HolderStore store;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  void _refresh() => setState(() {});

  Future<void> _addAccount() async {
    final created = await Navigator.of(context).push<AiAccount>(
      MaterialPageRoute<AiAccount>(
        builder: (_) => AddAccountScreen(
          storeHasSameService: (serviceId) =>
              widget.store.hasSameService(serviceId),
        ),
      ),
    );
    if (created == null) return;
    await widget.store.addAccount(created);
    _refresh();
  }

  /// Ubah akun: form yang sama, terisi data lama; disimpan pakai id lama.
  Future<void> _editAccount(AiAccount account) async {
    final updated = await Navigator.of(context).push<AiAccount>(
      MaterialPageRoute<AiAccount>(
        builder: (_) => AddAccountScreen(
          existing: account,
          storeHasSameService: (serviceId) =>
              widget.store.hasSameService(serviceId, exceptId: account.id),
        ),
      ),
    );
    if (updated == null) return;
    await widget.store.updateAccount(updated);
    _refresh();
  }

  /// Warna avatar per layanan — biar kartu gampang dibedakan sekilas.
  static Color _serviceColor(String serviceId) {
    switch (serviceId) {
      case 'chatgpt':
        return const Color(0xFF10A37F);
      case 'claude':
        return const Color(0xFFD97757);
      case 'deepseek':
        return const Color(0xFF4D6BFE);
      case 'muse':
        return const Color(0xFF6C4CF1);
      default:
        return Colors.blueGrey;
    }
  }

  void _showHowItWorks() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cara pakai Holder AI'),
        content: const SingleChildScrollView(
          child: Text(
            '1. Tambah akun manual — sebanyak apa aja, tanpa batas.\n\n'
            '2. Ketuk kartu akun buat buka layanannya. Login sekali di '
            'dalam aplikasi; sesi tersimpan, jadi lain kali tinggal ketuk.\n\n'
            '3. Chat personal: tiap akun ngobrol berdua di layanannya '
            'sendiri.\n\n'
            '4. Ruang Grup: tanya sekali, AI yang kamu pilih jawab bareng '
            'otomatis (kayak grup chat). Terus "Lanjutkan diskusi" supaya '
            'mereka saling menanggapi, maks 2 ronde per pertanyaan.\n\n'
            '5. Kunci API (Gemini + DeepSeek) dipasang di Pengaturan — '
            'tersimpan di perangkat ini saja.\n\n'
            '6. Kirim foto/video/dokumen: pakai tombol lampiran di layanan '
            'itu sendiri, atau tombol lampiran di aplikasi buat mencatat.\n\n'
            'Jujur: aplikasi ini wadah, bukan otak. AI-nya tetap jalan di '
            'layanannya masing-masing. Aplikasi tidak pernah menyimpan '
            'password. Kunci API buat diskusi otomatis cuma tersimpan di '
            'perangkat ini.\n\n'
            'Catatan v1: dua akun layanan yang SAMA berbagi sesi login '
            '(WebView Android berbagi cookie). Beda layanan tidak masalah.',
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accounts = widget.store.accounts;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Holder AI'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Pengaturan',
            onPressed: () async {
              final keyStore = await ApiKeyStore.load();
              if (!context.mounted) return;
              await Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => SettingsScreen(keyStore: keyStore),
                ),
              );
              _refresh();
            },
          ),
          IconButton(
            icon: const Icon(Icons.help_outline),
            tooltip: 'Cara pakai',
            onPressed: _showHowItWorks,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: Theme.of(context).colorScheme.primaryContainer,
            child: ListTile(
              leading: const Icon(Icons.groups),
              title: const Text(
                'Ruang Grup',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: const Text(
                'Tanya sekali, semua akun jawab + diskusi bareng.',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => GroupListScreen(store: widget.store),
                  ),
                );
                _refresh();
              },
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Akun Saya (${accounts.length})',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          if (accounts.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Belum ada akun.\n\nKetuk tombol "Tambah Akun" di bawah — '
                  'sebanyak apa aja, tanpa batas. Login dilakukan sesudah '
                  'akun disimpan, di dalam aplikasi.',
                ),
              ),
            )
          else
            ...accounts.map((account) => Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor:
                          _serviceColor(account.serviceId),
                      foregroundColor: Colors.white,
                      child: Text(
                        account.serviceName.isNotEmpty
                            ? account.serviceName[0]
                            : '?',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    title: Text(account.task),
                    subtitle: Text(
                      '${account.serviceName} • ${account.accountLabel}',
                    ),
                    trailing: PopupMenuButton<String>(
                      onSelected: (value) async {
                        if (value == 'ubah') {
                          await _editAccount(account);
                          return;
                        }
                        if (value == 'hapus') {
                          final ok = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Hapus akun?'),
                              content: Text(
                                'Akun "${account.task}" cuma dihapus dari '
                                'aplikasi ini. Akun aslinya di '
                                '${account.serviceName} tidak berubah.',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: const Text('Batal'),
                                ),
                                FilledButton(
                                  onPressed: () =>
                                      Navigator.pop(context, true),
                                  child: const Text('Hapus'),
                                ),
                              ],
                            ),
                          );
                          if (ok == true) {
                            await widget.store.deleteAccount(account.id);
                            _refresh();
                          }
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(
                          value: 'ubah',
                          child: Text('Ubah'),
                        ),
                        PopupMenuItem(
                          value: 'hapus',
                          child: Text('Hapus dari aplikasi'),
                        ),
                      ],
                    ),
                    onTap: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => AccountChatScreen(
                            account: account,
                            store: widget.store,
                          ),
                        ),
                      );
                      _refresh();
                    },
                  ),
                )),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addAccount,
        icon: const Icon(Icons.add),
        label: const Text('Tambah Akun'),
      ),
    );
  }
}
