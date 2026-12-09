// Detail thread grup: pertanyaan + jawaban tiap akun + ronde diskusi.
//
// Alur relay yang jujur (tanpa scraping, tanpa ketik otomatis):
// 1. "Salin pertanyaan" — pertanyaan ronde ini disalin ke clipboard.
// 2. "Buka akun" — buka WebView akun itu; Bibul kirim pertanyaannya di
//    layanan itu sendiri (tombol layanan itu yang mengirim).
// 3. "Tempel jawaban" — jawaban dari WebView ditempel ke kartu akun ini.
// 4. Kalau sudah ada jawaban, "Ronde diskusi" bikin ronde baru yang
//    pertanyaannya mengutip jawaban akun lain, supaya mereka saling
//    menanggapi.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models.dart';
import '../store.dart';
import 'account_chat_screen.dart';

class GroupThreadScreen extends StatefulWidget {
  const GroupThreadScreen({
    super.key,
    required this.store,
    required this.thread,
  });

  final HolderStore store;
  final GroupThread thread;

  @override
  State<GroupThreadScreen> createState() => _GroupThreadScreenState();
}

class _GroupThreadScreenState extends State<GroupThreadScreen> {
  late GroupThread _thread;

  @override
  void initState() {
    super.initState();
    _thread = widget.thread;
  }

  Map<String, String> get _accountNames {
    final map = <String, String>{};
    for (final a in widget.store.accounts) {
      map[a.id] = '${a.task} (${a.serviceName})';
    }
    return map;
  }

  Future<void> _save() async {
    await widget.store.updateThread(_thread);
    setState(() {});
  }

  void _copyPrompt(String prompt) {
    Clipboard.setData(ClipboardData(text: prompt));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Pertanyaan disalin. Tempel di akun.')),
    );
  }

  void _openAccount(String accountId) {
    final account = widget.store.accountById(accountId);
    if (account == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Akun ini sudah dihapus.')),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            AccountChatScreen(account: account, store: widget.store),
      ),
    );
  }

  Future<void> _markSent(GroupAnswer answer) async {
    final updated = answer.copyWith(status: AnswerStatus.dikirim);
    _updateAnswer(updated);
    await _save();
  }

  Future<void> _pasteAnswer(GroupAnswer answer) async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (text.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Clipboard kosong. Salin dulu jawaban dari WebView akun itu.',
          ),
        ),
      );
      return;
    }
    _updateAnswer(
      answer.copyWith(status: AnswerStatus.dijawab, text: text),
    );
    await _save();
  }

  void _updateAnswer(GroupAnswer updated) {
    final rounds = _thread.rounds.toList();
    rounds[rounds.length - 1] =
        rounds.last.copyWithAnswer(updated);
    _thread = _thread.copyWithRounds(rounds);
  }

  Future<void> _startDiscussionRound() async {
    final prompt = _thread.composeDiscussionPrompt(_accountNames);
    final ids = _thread.accountIds;
    final newRound = GroupRound(
      prompt: prompt,
      answers: ids.map((id) => GroupAnswer(accountId: id)).toList(),
    );
    _thread = _thread.copyWithRounds([..._thread.rounds, newRound]);
    await _save();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Ronde diskusi dibuat. Salin pertanyaannya ke tiap akun.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final round = _thread.currentRound;
    final roundIndex = _thread.rounds.length;
    return Scaffold(
      appBar: AppBar(title: Text(_thread.title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Ronde $roundIndex',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Pertanyaan ronde ini:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  SelectableText(round.prompt),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: OutlinedButton.icon(
                      onPressed: () => _copyPrompt(round.prompt),
                      icon: const Icon(Icons.copy, size: 18),
                      label: const Text('Salin pertanyaan'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          ...round.answers.map((answer) {
            final account = widget.store.accountById(answer.accountId);
            final name = account != null
                ? '${account.task} (${account.serviceName} • ${account.accountLabel})'
                : 'Akun dihapus';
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
                            name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Chip(label: Text(answer.status.label)),
                      ],
                    ),
                    if (answer.text != null && answer.text!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      SelectableText(answer.text!),
                    ],
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => _openAccount(answer.accountId),
                          icon: const Icon(Icons.open_in_new, size: 18),
                          label: const Text('Buka akun'),
                        ),
                        if (answer.status == AnswerStatus.belum)
                          OutlinedButton.icon(
                            onPressed: () => _markSent(answer),
                            icon: const Icon(Icons.send, size: 18),
                            label: const Text('Tandai terkirim'),
                          ),
                        OutlinedButton.icon(
                          onPressed: () => _pasteAnswer(answer),
                          icon: const Icon(Icons.paste, size: 18),
                          label: const Text('Tempel jawaban'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: round.answeredCount == 0
                ? null
                : _startDiscussionRound,
            icon: const Icon(Icons.forum),
            label: const Text('Ronde diskusi'),
          ),
          const SizedBox(height: 8),
          const Text(
            'Ronde diskusi aktif kalau minimal 1 jawaban sudah ditempel. '
            'Pertanyaannya mengutip jawaban akun lain supaya mereka saling '
            'menanggapi.',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }
}
