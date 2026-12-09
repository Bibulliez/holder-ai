// Daftar ruang diskusi otomatis (v2): tanya sekali, AI jawab bareng.
import 'package:flutter/material.dart';

import '../models.dart';
import '../services/ai_providers.dart';
import '../services/api_key_store.dart';
import '../store.dart';
import 'group_room_screen.dart';
import 'settings_screen.dart';

class GroupListScreen extends StatefulWidget {
  const GroupListScreen({super.key, required this.store});

  final HolderStore store;

  @override
  State<GroupListScreen> createState() => _GroupListScreenState();
}

class _GroupListScreenState extends State<GroupListScreen> {
  ApiKeyStore? _keyStore;

  @override
  void initState() {
    super.initState();
    _loadKeys();
  }

  Future<void> _loadKeys() async {
    final keyStore = await ApiKeyStore.load();
    if (mounted) setState(() => _keyStore = keyStore);
  }

  void _refresh() => setState(() {});

  List<AiProvider> get _keyedProviders {
    final keyStore = _keyStore;
    if (keyStore == null) return [];
    return AiProvider.all.where((p) => keyStore.hasKey(p.id)).toList();
  }

  Future<void> _openSettings() async {
    final keyStore = _keyStore ?? await ApiKeyStore.load();
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SettingsScreen(keyStore: keyStore),
      ),
    );
    await _loadKeys();
  }

  Future<void> _openThread(DiscussionThread thread) async {
    final keyStore = _keyStore ?? await ApiKeyStore.load();
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GroupRoomScreen(
          store: widget.store,
          keyStore: keyStore,
          thread: thread,
        ),
      ),
    );
    _refresh();
  }

  Future<void> _createThread() async {
    final keyed = _keyedProviders;
    if (keyed.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pasang kunci dulu di Pengaturan.'),
        ),
      );
      return;
    }
    final created = await showDialog<DiscussionThread>(
      context: context,
      builder: (context) => _CreateThreadDialog(providers: keyed),
    );
    if (created == null) return;
    await widget.store.addDiscussion(created);
    _refresh();
    await _openThread(created);
  }

  @override
  Widget build(BuildContext context) {
    final threads = widget.store.discussions;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ruang Grup'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Pengaturan',
            onPressed: _openSettings,
          ),
        ],
      ),
      body: threads.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Belum ada ruang diskusi.\n\nTanya sekali di sini, '
                  'AI yang kamu pilih jawab bareng — lalu lanjutkan '
                  'diskusi supaya mereka saling menanggapi.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView.builder(
              itemCount: threads.length,
              itemBuilder: (context, index) {
                final thread = threads[index];
                return ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.groups)),
                  title: Text(thread.title),
                  subtitle: Text(
                    '${thread.providerIds.map(AiProviderName.of).join(' • ')}'
                    ' • ${thread.messages.length} pesan',
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    tooltip: 'Hapus thread',
                    onPressed: () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Hapus thread?'),
                          content: Text(
                            'Thread "${thread.title}" dan semua pesan yang '
                            'tersimpan akan dihapus dari HP.',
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
                      if (ok == true) {
                        await widget.store.deleteDiscussion(thread.id);
                        _refresh();
                      }
                    },
                  ),
                  onTap: () => _openThread(thread),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createThread,
        icon: const Icon(Icons.add),
        label: const Text('Grup Baru'),
      ),
    );
  }
}

class _CreateThreadDialog extends StatefulWidget {
  const _CreateThreadDialog({required this.providers});

  final List<AiProvider> providers;

  @override
  State<_CreateThreadDialog> createState() => _CreateThreadDialogState();
}

class _CreateThreadDialogState extends State<_CreateThreadDialog> {
  final _titleController = TextEditingController();
  final _selected = <String>{};

  @override
  void initState() {
    super.initState();
    // Default: semua AI yang kuncinya terpasang ikut.
    _selected.addAll(widget.providers.map((p) => p.id));
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Grup Baru'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Judul grup',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'AI yang ikut diskusi (yang kuncinya terpasang):',
            ),
            const SizedBox(height: 4),
            ...widget.providers.map((p) => CheckboxListTile(
                  value: _selected.contains(p.id),
                  title: Text(p.name),
                  onChanged: (checked) {
                    setState(() {
                      if (checked == true) {
                        _selected.add(p.id);
                      } else {
                        _selected.remove(p.id);
                      }
                    });
                  },
                )),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            final title = _titleController.text.trim();
            if (title.isEmpty || _selected.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Isi judul dan pilih minimal 1 AI.'),
                ),
              );
              return;
            }
            final now = DateTime.now().millisecondsSinceEpoch;
            Navigator.pop(
              context,
              DiscussionThread(
                id: now.toString(),
                title: title,
                providerIds: _selected.toList(),
                messages: [],
                createdAtMs: now,
              ),
            );
          },
          child: const Text('Buat Grup'),
        ),
      ],
    );
  }
}
