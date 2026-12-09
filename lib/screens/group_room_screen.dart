// Ruang Diskusi Otomatis (v2): tanya sekali, semua AI jawab bareng,
// kayak grup WA. Tanpa salin-tempel manual.
//
// Alur: Bibul ketik pertanyaan sekali → tiap AI yang ikut menjawab
// lewat API-nya (kunci dari layar pengaturan, tersimpan di perangkat).
// "Lanjutkan diskusi" = ronde 2: tiap AI membaca jawaban AI lain lalu
// menanggapi. Maks 2 ronde per pertanyaan (hemat biaya). Kalau satu AI
// gagal (kunci salah, kuota habis, tidak ada internet), gelembung
// error tampil buat AI itu saja — AI lain tetap jalan.
import 'package:flutter/material.dart';

import '../models.dart';
import '../services/ai_providers.dart';
import '../services/api_key_store.dart';
import '../store.dart';

class GroupRoomScreen extends StatefulWidget {
  const GroupRoomScreen({
    super.key,
    required this.store,
    required this.keyStore,
    required this.thread,
  });

  final HolderStore store;
  final ApiKeyStore keyStore;
  final DiscussionThread thread;

  @override
  State<GroupRoomScreen> createState() => _GroupRoomScreenState();
}

class _GroupRoomScreenState extends State<GroupRoomScreen> {
  late DiscussionThread _thread;
  final _questionController = TextEditingController();
  final _scrollController = ScrollController();
  final _typing = <String>{};
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _thread = widget.thread;
  }

  @override
  void dispose() {
    _questionController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  static Color _providerColor(String providerId) {
    switch (providerId) {
      case 'gemini':
        return const Color(0xFF0F9D58);
      case 'deepseek':
        return const Color(0xFF4D6BFE);
      default:
        return Colors.blueGrey;
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.jumpTo(
        _scrollController.position.maxScrollExtent,
      );
    });
  }

  Future<void> _save() async {
    await widget.store.updateDiscussion(_thread);
    if (mounted) setState(() {});
  }

  void _append(DiscussionMessage message) {
    _thread = _thread.copyWithMessages([..._thread.messages, message]);
    _save();
    _scrollToBottom();
  }

  /// Kirim pertanyaan Bibul, lalu minta jawaban ronde 1 ke semua AI.
  Future<void> _sendQuestion() async {
    final question = _questionController.text.trim();
    if (question.isEmpty || _busy) return;
    _questionController.clear();
    _append(
      DiscussionMessage(
        senderId: 'user',
        text: question,
        round: 0,
        atMs: DateTime.now().millisecondsSinceEpoch,
      ),
    );
    await _askAll(question, 1);
  }

  /// Ronde 2: tiap AI menanggapi jawaban AI lain di ronde 1.
  Future<void> _continueDiscussion() async {
    if (_busy || !_thread.canContinue) return;
    await _askAll(_thread.composeContinuePrompt(), 2);
  }

  /// Tanya semua AI yang ikut, paralel. Tiap AI berhasil/gagal sendiri.
  Future<void> _askAll(String prompt, int round) async {
    setState(() => _busy = true);
    final jobs = _thread.providerIds.map((providerId) async {
      final provider = AiProvider.byId(providerId);
      if (provider == null) return;
      final key = widget.keyStore.keyFor(providerId);
      if (key == null || key.isEmpty) {
        _append(
          DiscussionMessage(
            senderId: providerId,
            text: 'Kunci ${provider.name} belum dipasang, cek pengaturan.',
            round: round,
            isError: true,
            atMs: DateTime.now().millisecondsSinceEpoch,
          ),
        );
        return;
      }
      setState(() => _typing.add(providerId));
      try {
        final answer = await provider.ask(key, prompt);
        _append(
          DiscussionMessage(
            senderId: providerId,
            text: answer,
            round: round,
            atMs: DateTime.now().millisecondsSinceEpoch,
          ),
        );
      } on AiProviderException catch (e) {
        _append(
          DiscussionMessage(
            senderId: providerId,
            text: e.message,
            round: round,
            isError: true,
            atMs: DateTime.now().millisecondsSinceEpoch,
          ),
        );
      } catch (_) {
        _append(
          DiscussionMessage(
            senderId: providerId,
            text: '${provider.name} gagal, coba lagi.',
            round: round,
            isError: true,
            atMs: DateTime.now().millisecondsSinceEpoch,
          ),
        );
      } finally {
        if (mounted) setState(() => _typing.remove(providerId));
      }
    });
    await Future.wait(jobs);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final messages = _thread.messages;
    return Scaffold(
      appBar: AppBar(title: Text(_thread.title)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Row(
              children: [
                const Icon(Icons.groups, size: 18),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _thread.providerIds
                        .map(AiProviderName.of)
                        .join(' • '),
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: messages.isEmpty && _typing.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Belum ada pesan.\n\nTulis pertanyaan pertama '
                        'di bawah — semua AI jawab bareng.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(12),
                    itemCount: messages.length + _typing.length,
                    itemBuilder: (context, index) {
                      if (index >= messages.length) {
                        final providerId =
                            _typing.elementAt(index - messages.length);
                        return _TypingBubble(
                          name: AiProviderName.of(providerId),
                          color: _providerColor(providerId),
                        );
                      }
                      final message = messages[index];
                      if (message.isUser) {
                        return _UserBubble(text: message.text);
                      }
                      return _AiBubble(
                        name: AiProviderName.of(message.senderId),
                        color: _providerColor(message.senderId),
                        text: message.text,
                        isError: message.isError,
                        round: message.round,
                      );
                    },
                  ),
          ),
          if (_thread.canContinue && !_busy)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _continueDiscussion,
                  icon: const Icon(Icons.forum, size: 18),
                  label: const Text('Lanjutkan diskusi'),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _questionController,
                    decoration: const InputDecoration(
                      hintText: 'Tulis pertanyaan',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 4,
                    minLines: 1,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _sendQuestion(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _busy ? null : _sendQuestion,
                  icon: const Icon(Icons.send),
                  tooltip: 'Kirim',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _UserBubble extends StatelessWidget {
  const _UserBubble({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.8,
        ),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        child: SelectableText(text),
      ),
    );
  }
}

class _AiBubble extends StatelessWidget {
  const _AiBubble({
    required this.name,
    required this.color,
    required this.text,
    required this.isError,
    required this.round,
  });

  final String name;
  final Color color;
  final String text;
  final bool isError;
  final int round;

  @override
  Widget build(BuildContext context) {
    final bubbleColor = isError
        ? Theme.of(context).colorScheme.errorContainer
        : Theme.of(context).colorScheme.surfaceContainerHighest;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: color,
            foregroundColor: Colors.white,
            radius: 16,
            child: Text(
              name.isNotEmpty ? name[0] : '?',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      name,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    if (round == 2) ...[
                      const SizedBox(width: 6),
                      const Chip(
                        label: Text('Tanggapan'),
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: bubbleColor,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (isError) ...[
                        const Icon(Icons.error_outline, size: 18),
                        const SizedBox(width: 6),
                      ],
                      Expanded(child: SelectableText(text)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble({required this.name, required this.color});

  final String name;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: color,
            foregroundColor: Colors.white,
            radius: 16,
            child: Text(
              name.isNotEmpty ? name[0] : '?',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text('$name sedang mengetik…'),
          ),
        ],
      ),
    );
  }
}
