import 'package:flutter_test/flutter_test.dart';
import 'package:holder_ai/models.dart';

void main() {
  group('ServicePreset', () {
    test('layanan bawaan punya alamat https', () {
      for (final preset in servicePresets) {
        if (preset.id == 'lainnya') continue;
        expect(preset.url.startsWith('https://'), isTrue,
            reason: '${preset.name} harus punya alamat https');
      }
    });

    test('presetFor kenal Muse/ChatGPT/Claude/DeepSeek', () {
      expect(presetFor('muse').url, 'https://muse.ai');
      expect(presetFor('chatgpt').url, 'https://chatgpt.com');
      expect(presetFor('claude').url, 'https://claude.ai');
      expect(presetFor('deepseek').url, 'https://chat.deepseek.com');
      expect(presetFor('tidak-ada').id, 'lainnya');
    });
  });

  group('AiAccount', () {
    test('JSON bolak-balik utuh', () {
      final account = AiAccount(
        id: 'a1',
        serviceId: 'muse',
        serviceName: 'Muse',
        task: 'Riset bounty',
        accountLabel: 'akun utama',
        url: 'https://muse.ai',
        createdAtMs: 1700000000000,
      );
      final restored = AiAccount.fromJson(account.toJson());
      expect(restored.id, 'a1');
      expect(restored.task, 'Riset bounty');
      expect(restored.accountLabel, 'akun utama');
      expect(restored.url, 'https://muse.ai');
      expect(restored.createdAtMs, 1700000000000);
    });

    test('daftar JSON bolak-balik utuh', () {
      final accounts = [
        AiAccount(
          id: 'a1',
          serviceId: 'muse',
          serviceName: 'Muse',
          task: 'Riset',
          accountLabel: 'akun 1',
          url: 'https://muse.ai',
          createdAtMs: 1,
        ),
        AiAccount(
          id: 'a2',
          serviceId: 'claude',
          serviceName: 'Claude',
          task: 'Nulis',
          accountLabel: 'akun 2',
          url: 'https://claude.ai',
          createdAtMs: 2,
        ),
      ];
      final restored = AiAccount.decodeList(AiAccount.encodeList(accounts));
      expect(restored.length, 2);
      expect(restored[1].serviceName, 'Claude');
    });

    test('copyWith cuma ubah yang diminta', () {
      final account = AiAccount(
        id: 'a1',
        serviceId: 'muse',
        serviceName: 'Muse',
        task: 'Riset',
        accountLabel: 'akun 1',
        url: 'https://muse.ai',
        createdAtMs: 1,
      );
      final updated = account.copyWith(task: 'Riset bounty');
      expect(updated.task, 'Riset bounty');
      expect(updated.accountLabel, 'akun 1');
      expect(updated.id, 'a1');
    });
  });

  group('GroupThread', () {
    GroupThread makeThread() => GroupThread(
          id: 't1',
          title: 'Diskusi ide',
          accountIds: const ['a1', 'a2'],
          rounds: [
            GroupRound(
              prompt: 'Ide bounty apa yang paling cuan?',
              answers: [
                GroupAnswer(accountId: 'a1'),
                GroupAnswer(accountId: 'a2'),
              ],
            ),
          ],
          createdAtMs: 1,
        );

    test('awal: belum ada jawaban', () {
      final thread = makeThread();
      expect(thread.currentRound.answeredCount, 0);
      expect(thread.currentRound.allAnswered, isFalse);
      expect(thread.currentRound.answerFor('a1')?.status,
          AnswerStatus.belum);
    });

    test('jawab satu akun, satu lagi belum', () {
      final thread = makeThread();
      final updated = thread.currentRound.copyWithAnswer(
        GroupAnswer(
          accountId: 'a1',
          status: AnswerStatus.dijawab,
          text: 'Game point-and-click.',
        ),
      );
      final next = thread.copyWithRounds([updated]);
      expect(next.currentRound.answeredCount, 1);
      expect(next.currentRound.allAnswered, isFalse);
      expect(next.currentRound.answerFor('a1')?.text,
          'Game point-and-click.');
    });

    test('semua jawab = allAnswered', () {
      final thread = makeThread();
      final updated = GroupRound(
        prompt: thread.currentRound.prompt,
        answers: [
          GroupAnswer(
              accountId: 'a1',
              status: AnswerStatus.dijawab,
              text: 'Satu'),
          GroupAnswer(
              accountId: 'a2',
              status: AnswerStatus.dijawab,
              text: 'Dua'),
        ],
      );
      final next = thread.copyWithRounds([updated]);
      expect(next.currentRound.allAnswered, isTrue);
    });

    test('composeDiscussionPrompt mengutip jawaban yang ada saja', () {
      final thread = makeThread();
      final updated = GroupRound(
        prompt: thread.currentRound.prompt,
        answers: [
          GroupAnswer(
              accountId: 'a1',
              status: AnswerStatus.dijawab,
              text: 'Game point-and-click.'),
          GroupAnswer(accountId: 'a2'),
        ],
      );
      final withAnswers = thread.copyWithRounds([updated]);
      final prompt = withAnswers.composeDiscussionPrompt(
        {'a1': 'Riset (Muse)', 'a2': 'Nulis (Claude)'},
      );
      expect(prompt.contains('Game point-and-click.'), isTrue);
      expect(prompt.contains('Riset (Muse)'), isTrue);
      expect(prompt.contains('Tanggapi'), isTrue);
      // Akun yang belum jawab tidak dikutip isinya.
      expect(prompt.contains('Nulis (Claude)'), isFalse);
    });

    test('composeDiscussionPrompt jujur kalau belum ada jawaban', () {
      final thread = makeThread();
      final prompt = thread.composeDiscussionPrompt({'a1': 'Riset'});
      expect(prompt.contains('Belum ada jawaban'), isTrue);
    });

    test('thread JSON bolak-balik utuh', () {
      final thread = makeThread();
      final restored = GroupThread.fromJson(thread.toJson());
      expect(restored.title, 'Diskusi ide');
      expect(restored.accountIds, ['a1', 'a2']);
      expect(restored.rounds.length, 1);
      expect(restored.rounds.first.prompt,
          'Ide bounty apa yang paling cuan?');
    });
  });

  group('AttachmentNote', () {
    test('JSON bolak-balik utuh', () {
      final note = AttachmentNote(
        accountId: 'a1',
        name: 'foto.png',
        sizeBytes: 12345,
        atMs: 99,
      );
      final restored = AttachmentNote.fromJson(note.toJson());
      expect(restored.name, 'foto.png');
      expect(restored.sizeBytes, 12345);
    });
  });
}
