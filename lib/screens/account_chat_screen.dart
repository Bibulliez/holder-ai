// Chat personal: satu akun, satu WebView.
//
// WebView ini yang menampilkan layanan aslinya (muse.ai, chatgpt.com,
// claude.ai, chat.deepseek.com, atau situs lain). Bibul login di sini
// sekali; sesi (cookie) tersimpan oleh WebView, jadi lain kali tinggal
// ketuk akunnya tanpa login ulang.
//
// DI WEB (iPhone/Safari): WebView tidak dipakai — ChatGPT/Claude menolak
// dibuka di dalam frame situs lain, dan paket WebView web belum dipasang.
// Sebagai gantinya layar ini menampilkan tombol "Buka di tab baru":
// layanan dibuka di tab browser, login tetap tersimpan di browser,
// Bibul kembali ke sini untuk mencatat jawaban/ruang grup.
//
// Kirim file (foto/video/dokumen): tombol lampiran di layanan itu sendiri
// yang membuka pemilih file — aplikasi menyambungkannya ke file_picker
// lewat setOnShowFileSelector. Tombol "Lampiran" di AppBar cuma mencatat
// file apa yang pernah dipilih, sebagai pengingat buat Bibul.
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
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
  // null di web: WebView tidak dipakai di sana (lihat komentar atas file).
  WebViewController? _controller;
  var _progress = 0;
  var _canGoBack = false;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) return;
    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (p) => setState(() => _progress = p),
          onPageFinished: (_) async {
            final c = _controller;
            if (c == null) return;
            final back = await c.canGoBack();
            if (mounted) setState(() => _canGoBack = back);
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.account.url));

    // Sambungkan pemilih file WebView ke file_picker HP.
    // Jadi tombol lampiran (foto/video/dokumen) di layanan itu bisa dipakai.
    final platform = controller.platform;
    if (platform is AndroidWebViewController) {
      platform.setOnShowFileSelector(_onShowFileSelector);
    }
    _controller = controller;
  }

  /// Di web: buka layanan di tab baru browser (login tersimpan di browser).
  Future<void> _openInBrowser() async {
    final uri = Uri.parse(widget.account.url);
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Tidak bisa membuka $uri')),
      );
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
          await _controller?.goBack();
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
            if (!kIsWeb)
              IconButton(
                icon: const Icon(Icons.refresh),
                tooltip: 'Muat ulang',
                onPressed: () => _controller?.reload(),
              ),
          ],
          bottom: !kIsWeb && _progress < 100
              ? PreferredSize(
                  preferredSize: const Size.fromHeight(3),
                  child: LinearProgressIndicator(value: _progress / 100),
                )
              : null,
        ),
        body: kIsWeb ? _buildWebBody(account) : WebViewWidget(
          controller: _controller!,
        ),
      ),
    );
  }

  /// Layar pengganti WebView di web: tombol buka tab baru + penjelasan.
  Widget _buildWebBody(AiAccount account) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.open_in_browser, size: 56),
            const SizedBox(height: 16),
            Text(
              account.serviceName,
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              account.accountLabel,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            const Text(
              'Di web, layanan AI tidak bisa dibuka di dalam aplikasi — '
              'ChatGPT dan Claude menolaknya. Buka di tab baru saja; '
              'login kamu tetap tersimpan di browser, dan kamu bisa '
              'kembali ke sini untuk ruang grup dan catatan.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            SelectableText(
              account.url,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _openInBrowser,
              icon: const Icon(Icons.open_in_new),
              label: Text('Buka ${account.serviceName} di tab baru'),
            ),
          ],
        ),
      ),
    );
  }
}
