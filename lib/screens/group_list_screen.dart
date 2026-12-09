// Daftar ruang grup: satu pertanyaan, banyak akun jawab bareng.
import 'package:flutter/material.dart';

import '../models.dart';
import '../store.dart';
import 'group_thread_screen.dart';

class GroupListScreen extends StatefulWidget {
  const GroupListScreen({super.key, required this.store});

  final HolderStore store;

  @override
  State<GroupListScreen> createState() => _GroupListScreenState();
}

class _GroupListScreenState extends State<GroupListScreen> {
  void _refresh() => setState(() {});

  Future<void> _createThread() async {
    final accounts = widget.store.accounts;
    if (accounts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tambah akun dulu sebelum bikin grup.')),
      );
      return;
    }
    final created = await showDialog<GroupThread>(
      context: context,
      builder: (context) => _CreateThreadDialog(accounts: accounts),
    );
    if (created == null) return;
    await widget.store.addThread(created);
    _refresh();
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            GroupThreadScreen(store: widget.store, thread: created),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final threads = widget.store.threads;
    return Scaffold(
      appBar: AppBar(title: const Text('Ruang Grup')),
      body: threads.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Belum ada ruang grup.\n\nTanya sekali di sini, akun yang '
                  'kamu pilih jawab bareng — lalu diskusi mendalam di ronde '
                  'berikutnya.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView.builder(
              itemCount: threads.length,
              itemBuilder: (context, index) {
                final thread = threads[index];
                final round = thread.currentRound;
                return ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.groups)),
                  title: Text(thread.title),
                  subtitle: Text(
                    '${thread.accountIds.length} akun • '
                    '${round.answeredCount}/${round.answers.length} dijawab • '
                    '${thread.rounds.length} ronde',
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
                            'Thread "${thread.title}" dan semua jawaban yang '
                            'tersimpan akan dihapus dari HP. Akun aslinya '
                            'tidak berubah.',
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
                        await widget.store.deleteThread(thread.id);
                        _refresh();
                      }
                    },
                  ),
                  onTap: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => GroupThreadScreen(
                          store: widget.store,
                          thread: thread,
                        ),
                      ),
                    );
                    _refresh();
                  },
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
  const _CreateThreadDialog({required this.accounts});

  final List<AiAccount> accounts;

  @override
  State<_CreateThreadDialog> createState() => _CreateThreadDialogState();
}

class _CreateThreadDialogState extends State<_CreateThreadDialog> {
  final _titleController = TextEditingController();
  final _questionController = TextEditingController();
  final _selected = <String>{};

  @override
  void initState() {
    super.initState();
    // Default: semua akun ikut.
    _selected.addAll(widget.accounts.map((a) => a.id));
  }

  @override
  void dispose() {
    _titleController.dispose();
    _questionController.dispose();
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
                hintText: 'mis. Diskusi ide bounty',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _questionController,
              decoration: const InputDecoration(
                labelText: 'Pertanyaan pertama',
                hintText: 'Tanya sekali, semua akun jawab',
                border: OutlineInputBorder(),
              ),
              maxLines: 4,
            ),
            const SizedBox(height: 12),
            ...widget.accounts.map((a) => CheckboxListTile(
                  value: _selected.contains(a.id),
                  title: Text(a.task),
                  subtitle: Text('${a.serviceName} • ${a.accountLabel}'),
                  onChanged: (checked) {
                    setState(() {
                      if (checked == true) {
                        _selected.add(a.id);
                      } else {
                        _selected.remove(a.id);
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
            final question = _questionController.text.trim();
            if (title.isEmpty || question.isEmpty || _selected.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Isi judul + pertanyaan, dan pilih minimal 1 akun.',
                  ),
                ),
              );
              return;
            }
            final ids = _selected.toList();
            final thread = GroupThread(
              id: DateTime.now().millisecondsSinceEpoch.toString(),
              title: title,
              accountIds: ids,
              rounds: [
                GroupRound(
                  prompt: question,
                  answers: ids
                      .map((id) => GroupAnswer(accountId: id))
                      .toList(),
                ),
              ],
              createdAtMs: DateTime.now().millisecondsSinceEpoch,
            );
            Navigator.pop(context, thread);
          },
          child: const Text('Buat Grup'),
        ),
      ],
    );
  }
}
