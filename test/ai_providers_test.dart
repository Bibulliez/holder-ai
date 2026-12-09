// Tes provider API diskusi otomatis (v2) pakai HTTP palsu.
//
// KUNCI PALSU SAJA — jangan pernah kunci asli di tes/kode/log.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:holder_ai/models.dart';
import 'package:holder_ai/services/ai_providers.dart';
import 'package:holder_ai/services/api_key_store.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _fakeKey = 'kunci-palsu-123';

void main() {
  group('Gemini', () {
    test('jawaban sukses dibaca dari candidates', () async {
      final client = MockClient((request) async {
        expect(request.url.host, 'generativelanguage.googleapis.com');
        expect(request.url.queryParameters['key'], _fakeKey);
        expect(
          request.url.path,
          contains('gemini-2.0-flash:generateContent'),
        );
        return http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {'text': 'Jawaban Gemini.'},
                  ],
                },
              },
            ],
          }),
          200,
        );
      });
      final answer =
          await AiProvider.gemini.ask(_fakeKey, 'Halo', client: client);
      expect(answer, 'Jawaban Gemini.');
    });

    test('400 = kunci salah', () async {
      final client = MockClient(
        (_) async => http.Response('{"error":{"code":400}}', 400),
      );
      expect(
        () => AiProvider.gemini.ask(_fakeKey, 'Halo', client: client),
        throwsA(
          isA<AiProviderException>().having(
            (e) => e.message,
            'pesan',
            contains('Kunci Gemini salah'),
          ),
        ),
      );
    });

    test('429 = kuota habis', () async {
      final client = MockClient(
        (_) async => http.Response('{"error":{"code":429}}', 429),
      );
      expect(
        () => AiProvider.gemini.ask(_fakeKey, 'Halo', client: client),
        throwsA(
          isA<AiProviderException>().having(
            (e) => e.message,
            'pesan',
            contains('Kuota Gemini habis'),
          ),
        ),
      );
    });

    test('tidak ada candidates = tidak menjawab', () async {
      final client = MockClient(
        (_) async => http.Response(jsonEncode({'candidates': []}), 200),
      );
      expect(
        () => AiProvider.gemini.ask(_fakeKey, 'Halo', client: client),
        throwsA(
          isA<AiProviderException>().having(
            (e) => e.message,
            'pesan',
            contains('tidak menjawab'),
          ),
        ),
      );
    });
  });

  group('DeepSeek', () {
    test('jawaban sukses dibaca dari choices', () async {
      final client = MockClient((request) async {
        expect(request.url.host, 'api.deepseek.com');
        expect(
          request.headers['Authorization'],
          'Bearer $_fakeKey',
        );
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['model'], 'deepseek-chat');
        return http.Response(
          jsonEncode({
            'choices': [
              {
                'message': {'content': 'Jawaban DeepSeek.'},
              },
            ],
          }),
          200,
        );
      });
      final answer =
          await AiProvider.deepseek.ask(_fakeKey, 'Halo', client: client);
      expect(answer, 'Jawaban DeepSeek.');
    });

    test('401 = kunci salah', () async {
      final client = MockClient(
        (_) async => http.Response('{"error":{"code":401}}', 401),
      );
      expect(
        () => AiProvider.deepseek.ask(_fakeKey, 'Halo', client: client),
        throwsA(
          isA<AiProviderException>().having(
            (e) => e.message,
            'pesan',
            contains('Kunci DeepSeek salah'),
          ),
        ),
      );
    });

    test('402 = saldo habis', () async {
      final client = MockClient(
        (_) async => http.Response('{"error":{"code":402}}', 402),
      );
      expect(
        () => AiProvider.deepseek.ask(_fakeKey, 'Halo', client: client),
        throwsA(
          isA<AiProviderException>().having(
            (e) => e.message,
            'pesan',
            contains('Saldo DeepSeek habis'),
          ),
        ),
      );
    });

    test('429 = kuota habis', () async {
      final client = MockClient(
        (_) async => http.Response('{"error":{"code":429}}', 429),
      );
      expect(
        () => AiProvider.deepseek.ask(_fakeKey, 'Halo', client: client),
        throwsA(
          isA<AiProviderException>().having(
            (e) => e.message,
            'pesan',
            contains('Kuota DeepSeek habis'),
          ),
        ),
      );
    });
  });

  group('Jaringan', () {
    test('gagal koneksi = tidak ada internet', () async {
      final client = MockClient(
        (_) async => throw http.ClientException('putus'),
      );
      expect(
        () => AiProvider.gemini.ask(_fakeKey, 'Halo', client: client),
        throwsA(
          isA<AiProviderException>().having(
            (e) => e.message,
            'pesan',
            contains('Tidak ada internet'),
          ),
        ),
      );
      expect(
        () => AiProvider.deepseek.ask(_fakeKey, 'Halo', client: client),
        throwsA(
          isA<AiProviderException>().having(
            (e) => e.message,
            'pesan',
            contains('Tidak ada internet'),
          ),
        ),
      );
    });
  });

  group('DiscussionThread', () {
    DiscussionThread makeThread() => DiscussionThread(
          id: 'd1',
          title: 'Diskusi ide',
          providerIds: const ['gemini', 'deepseek'],
          messages: [
            DiscussionMessage(
              senderId: 'user',
              text: 'Ide bounty apa yang paling cuan?',
              round: 0,
              atMs: 1,
            ),
            DiscussionMessage(
              senderId: 'gemini',
              text: 'Game point-and-click.',
              round: 1,
              atMs: 2,
            ),
          ],
          createdAtMs: 1,
        );

    test('ronde 1 bisa lanjut ke ronde 2', () {
      final thread = makeThread();
      expect(thread.currentRound, 1);
      expect(thread.canContinue, isTrue);
    });

    test('ronde 2 tidak bisa lanjut lagi', () {
      final thread = makeThread().copyWithMessages([
        DiscussionMessage(
          senderId: 'user',
          text: 'Ide bounty apa yang paling cuan?',
          round: 0,
          atMs: 1,
        ),
        DiscussionMessage(
          senderId: 'gemini',
          text: 'Game point-and-click.',
          round: 1,
          atMs: 2,
        ),
        DiscussionMessage(
          senderId: 'deepseek',
          text: 'Setuju, plus iklan.',
          round: 2,
          atMs: 3,
        ),
      ]);
      expect(thread.currentRound, 2);
      expect(thread.canContinue, isFalse);
    });

    test('cuma error = tidak bisa lanjut', () {
      final thread = makeThread().copyWithMessages([
        DiscussionMessage(
          senderId: 'user',
          text: 'Halo',
          round: 0,
          atMs: 1,
        ),
        DiscussionMessage(
          senderId: 'gemini',
          text: 'Kunci Gemini salah, cek pengaturan.',
          round: 1,
          isError: true,
          atMs: 2,
        ),
      ]);
      expect(thread.canContinue, isFalse);
    });

    test('composeContinuePrompt mengutip jawaban yang berhasil saja', () {
      final thread = makeThread();
      final prompt = thread.composeContinuePrompt();
      expect(prompt.contains('Game point-and-click.'), isTrue);
      expect(prompt.contains('Gemini'), isTrue);
      expect(prompt.contains('Tanggapi'), isTrue);
    });

    test('thread JSON bolak-balik utuh', () {
      final thread = makeThread();
      final restored = DiscussionThread.fromJson(thread.toJson());
      expect(restored.title, 'Diskusi ide');
      expect(restored.providerIds, ['gemini', 'deepseek']);
      expect(restored.messages.length, 2);
      expect(restored.messages[1].text, 'Game point-and-click.');
    });
  });

  group('ApiKeyStore.masked', () {
    test('kunci tampil sebagian saja', () {
      expect(ApiKeyStore.masked('AIzaSy1234567890abcd'), 'AIza...abcd');
      expect(ApiKeyStore.masked('pendek'), '••••••••');
    });
  });
}
