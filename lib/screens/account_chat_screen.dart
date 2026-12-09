// Chat personal: satu akun, satu WebView.
//
// WebView ini yang menampilkan layanan aslinya (muse.ai, chatgpt.com,
// claude.ai, chat.deepseek.com, atau situs lain). Bibul login di sini
// sekali; sesi (cookie) tersimpan oleh WebView, jadi lain kali tinggal
// ketuk akunnya tanpa login ulang.
//
// Kirim file (foto/video/dokumen): tombol lampiran di layanan itu sendiri
// yang membuka pemilih file — aplikasi menyambungkannya ke file_picker
// lewat setOnShowFileSelector. Tombol "Lampiran" di AppBar cuma mencatat
// file apa yang pernah dipilih, sebagai pengingat buat Bibul.
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../models.dart';
import '../store.dart';

class AccountChatScreen extends StatefulWidget {
  const AccountChatScreen({
    super.key,
    required this.account,
    required this.store,
  });

  final AiAccount account;
  final HolderStore store;

  @override
  State<AccountChatScreen> createState() => _AccountChatScreenState();
}

class _AccountChatScreenState extends State<AccountChatScreen> {
  late final WebViewController _controller;
  var _progress = 0;
  var _canGoBack = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (p) => setState(() => _progress = p),
          onPageFinished: (_) async {
            final back = await _controller.canGoBack();
            if (mounted) setState(() => _canGoBack = back);
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.account.url));

    // Sambungkan pemilih file WebView ke file_picker HP.
    // Jadi tombol lampiran (foto/video/dokumen) di layanan itu bisa dipakai.
    final platform = _controller.platform;
    if (platform is AndroidWebViewController) {
      platform.setOnShowFileSelector(_onShowFileSelector);
    }
  }

  Future<List<String>> _onShowFileSelector(
    FileSelectorParams params,
  ) async {
    final type = _fileTypeFor(params.acceptTypes);
    final result = await FilePicker.platform.pickFiles(
      type: type,
      allowMultiple: params.mode == FileSelectorMode.openMultiple,
    );
    if (result == null) return [];
    final paths = result.files
        .map((f) => f.path)
        .whereType<String>()
        .toList();
    // Catat sebagai pengingat (nama + ukuran saja, bukan isi file).
    for (final file in result.files) {
      await widget.store.addAttachment(
        AttachmentNote(
          accountId: widget.account.id,
          name: file.name,
          sizeBytes: file.size,
          atMs: DateTime.now().millisecondsSinceEpoch,
        ),
      );
    }
    return paths;
  }

  FileType _fileTypeFor(List<String> acceptTypes) {
    final joined = acceptTypes.join(',').toLowerCase();
    if (joined.contains('image/')) return FileType.image;
    if (joined.contains('video/')) return FileType.video;
    return FileType.any;
  }

  Future<void> _pickAttachmentNote() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.any);
    if (result == null || result.files.isEmpty) return;
    for (final file in result.files) {
      await widget.store.addAttachment(
        AttachmentNote(
          accountId: widget.account.id,
          name: file.name,
          sizeBytes: file.size,
          atMs: DateTime.now().millisecondsSinceEpoch,
        ),
      );
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Dicatat: ${result.files.map((f) => f.name).join(', ')}. '
          'Untuk mengirimnya, pakai tombol lampiran di layanan itu.',
        ),
      ),
    );
    setState(() {});
  }

  void _showAttachments() {
    final notes = widget.store.attachmentsFor(widget.account.id);
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Lampiran yang pernah dipilih',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              if (notes.isEmpty)
                const Text(
                  'Belum ada. File dikirim lewat tombol lampiran di '
                  'layanan itu sendiri.',
                )
              else
                ...notes.reversed.map((n) => ListTile(
                      leading: const Icon(Icons.attach_file),
                      title: Text(n.name),
                      subtitle: Text(
                        '${(n.sizeBytes / 1024).toStringAsFixed(1)} KB • '
                        '${DateTime.fromMillisecondsSinceEpoch(n.atMs)}',
                      ),
                    )),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final account = widget.account;
    return PopScope(
      canPop: !_canGoBack,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop && _canGoBack) {
          await _controller.goBack();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(account.task),
              Text(
                '${account.serviceName} • ${account.accountLabel}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.attach_file),
              tooltip: 'Lampiran',
              onPressed: () {
                _pickAttachmentNote();
              },
            ),
            IconButton(
              icon: const Icon(Icons.history),
              tooltip: 'Riwayat lampiran',
              onPressed: _showAttachments,
            ),
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Muat ulang',
              onPressed: () => _controller.reload(),
            ),
          ],
          bottom: _progress < 100
              ? PreferredSize(
                  preferredSize: const Size.fromHeight(3),
                  child: LinearProgressIndicator(value: _progress / 100),
                )
              : null,
        ),
        body: WebViewWidget(controller: _controller),
      ),
    );
  }
}
