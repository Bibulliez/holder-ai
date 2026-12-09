// Pemanggil API AI buat ruang diskusi otomatis (v2).
//
// Panggil langsung dari aplikasi ke API layanan — tanpa server tengah,
// tanpa proxy. Kunci API diketik Bibul di layar pengaturan dan HANYA
// tersimpan di perangkatnya; file ini tidak pernah menyimpan kunci.
//
// Layanan v2: Gemini + DeepSeek. ChatGPT/Claude nyusul (tambah provider
// di sini). Muse tidak punya API publik — tetap manual (WebView/tab).
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

/// Error dari pemanggilan API, pesannya sudah Bahasa Indonesia dan
/// siap tampil sebagai gelembung error di ruang diskusi.
class AiProviderException implements Exception {
  AiProviderException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Satu layanan AI yang bisa diajak diskusi otomatis.
class AiProvider {
  const AiProvider({required this.id, required this.name});

  final String id;
  final String name;

  static const gemini = AiProvider(id: 'gemini', name: 'Gemini');
  static const deepseek = AiProvider(id: 'deepseek', name: 'DeepSeek');

  static const List<AiProvider> all = [gemini, deepseek];

  static AiProvider? byId(String id) {
    for (final p in all) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Kirim satu pesan ke AI ini, kembalikan jawaban teksnya.
  ///
  /// [client] bisa diisi HTTP palsu buat tes. Kalau tidak diisi, pakai
  /// client biasa. Melempar [AiProviderException] kalau gagal — pesannya
  /// sudah bisa langsung ditampilkan ke Bibul.
  Future<String> ask(
    String apiKey,
    String prompt, {
    http.Client? client,
  }) async {
    final httpClient = client ?? http.Client();
    try {
      final response = switch (id) {
        'gemini' => await _askGemini(httpClient, apiKey, prompt),
        'deepseek' => await _askDeepSeek(httpClient, apiKey, prompt),
        _ => throw AiProviderException('$name belum didukung.'),
      };
      return response;
    } on AiProviderException {
      rethrow;
    } on TimeoutException {
      throw AiProviderException('$name lama menjawab, coba lagi.');
    } on SocketException {
      throw AiProviderException('Tidak ada internet, cek koneksi.');
    } on http.ClientException {
      throw AiProviderException('Tidak ada internet, cek koneksi.');
    } finally {
      if (client == null) httpClient.close();
    }
  }

  static const _timeout = Duration(seconds: 60);

  Future<String> _askGemini(
    http.Client client,
    String apiKey,
    String prompt,
  ) async {
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/'
      'gemini-2.0-flash:generateContent',
    ).replace(queryParameters: {'key': apiKey});
    final response = await client
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'contents': [
              {
                'parts': [
                  {'text': prompt},
                ],
              },
            ],
          }),
        )
        .timeout(_timeout);
    if (response.statusCode == 400) {
      throw AiProviderException('Kunci Gemini salah, cek pengaturan.');
    }
    if (response.statusCode == 429) {
      throw AiProviderException('Kuota Gemini habis, coba lagi nanti.');
    }
    if (response.statusCode != 200) {
      throw AiProviderException(
        'Gemini gagal (${response.statusCode}), coba lagi.',
      );
    }
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = decoded['candidates'] as List<dynamic>?;
    if (candidates == null || candidates.isEmpty) {
      throw AiProviderException('Gemini tidak menjawab, coba lagi.');
    }
    final content = candidates.first['content'] as Map<String, dynamic>?;
    final parts = content?['parts'] as List<dynamic>?;
    if (parts == null || parts.isEmpty) {
      throw AiProviderException('Gemini tidak menjawab, coba lagi.');
    }
    final text = parts.first['text'] as String?;
    if (text == null || text.trim().isEmpty) {
      throw AiProviderException('Gemini tidak menjawab, coba lagi.');
    }
    return text.trim();
  }

  Future<String> _askDeepSeek(
    http.Client client,
    String apiKey,
    String prompt,
  ) async {
    final uri =
        Uri.parse('https://api.deepseek.com/v1/chat/completions');
    final response = await client
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $apiKey',
          },
          body: jsonEncode({
            'model': 'deepseek-chat',
            'messages': [
              {'role': 'user', 'content': prompt},
            ],
          }),
        )
        .timeout(_timeout);
    if (response.statusCode == 401) {
      throw AiProviderException('Kunci DeepSeek salah, cek pengaturan.');
    }
    if (response.statusCode == 402) {
      throw AiProviderException('Saldo DeepSeek habis, isi saldo dulu.');
    }
    if (response.statusCode == 429) {
      throw AiProviderException('Kuota DeepSeek habis, coba lagi nanti.');
    }
    if (response.statusCode != 200) {
      throw AiProviderException(
        'DeepSeek gagal (${response.statusCode}), coba lagi.',
      );
    }
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final choices = decoded['choices'] as List<dynamic>?;
    if (choices == null || choices.isEmpty) {
      throw AiProviderException('DeepSeek tidak menjawab, coba lagi.');
    }
    final message = choices.first['message'] as Map<String, dynamic>?;
    final content = message?['content'] as String?;
    if (content == null || content.trim().isEmpty) {
      throw AiProviderException('DeepSeek tidak menjawab, coba lagi.');
    }
    return content.trim();
  }
}
