// Model data Holder AI — murni Dart, tanpa plugin, supaya gampang dites.
//
// Aturan jujur yang dipegang model ini:
// - Tidak ada password, token, atau kredensial yang disimpan di mana pun.
// - Satu akun = satu sesi web di layanan aslinya. Aplikasi cuma menyimpan
//   NAMA tugas + NAMA akun + alamat situsnya, bukan isi loginnya.
import 'dart:convert';

/// Layanan AI yang sudah dikenal + alamat situsnya.
class ServicePreset {
  const ServicePreset({
    required this.id,
    required this.name,
    required this.url,
    required this.hint,
  });

  final String id;
  final String name;

  /// Alamat awal yang dibuka di WebView akun ini.
  final String url;

  /// Petunjuk singkat buat Bibul.
  final String hint;

  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'url': url, 'hint': hint};

  factory ServicePreset.fromJson(Map<String, dynamic> json) => ServicePreset(
        id: json['id'] as String,
        name: json['name'] as String,
        url: json['url'] as String,
        hint: json['hint'] as String? ?? '',
      );
}

const List<ServicePreset> servicePresets = [
  ServicePreset(
    id: 'muse',
    name: 'Muse',
    url: 'https://muse.ai',
    hint: 'Login sekali di dalam aplikasi, sesi tersimpan.',
  ),
  ServicePreset(
    id: 'chatgpt',
    name: 'ChatGPT',
    url: 'https://chatgpt.com',
    hint: 'Login sekali di dalam aplikasi, sesi tersimpan.',
  ),
  ServicePreset(
    id: 'claude',
    name: 'Claude',
    url: 'https://claude.ai',
    hint: 'Login sekali di dalam aplikasi, sesi tersimpan.',
  ),
  ServicePreset(
    id: 'deepseek',
    name: 'DeepSeek',
    url: 'https://chat.deepseek.com',
    hint: 'Login sekali di dalam aplikasi, sesi tersimpan.',
  ),
  ServicePreset(
    id: 'lainnya',
    name: 'Lainnya',
    url: '',
    hint: 'Isi sendiri alamat situs layanan AI-nya.',
  ),
];

ServicePreset presetFor(String serviceId) => servicePresets.firstWhere(
      (p) => p.id == serviceId,
      orElse: () => servicePresets.last,
    );

/// Satu akun AI = satu tugas. Yang disimpan cuma identitas + alamat situs.
class AiAccount {
  AiAccount({
    required this.id,
    required this.serviceId,
    required this.serviceName,
    required this.task,
    required this.accountLabel,
    required this.url,
    required this.createdAtMs,
  });

  final String id;
  final String serviceId;
  final String serviceName;

  /// Nama tugas akun ini, mis. "Riset bounty", "Nulis cerita".
  final String task;

  /// Nama akun menurut Bibul, mis. "akun utama". BUKAN email/password.
  final String accountLabel;
  final String url;
  final int createdAtMs;

  AiAccount copyWith({String? task, String? accountLabel, String? url}) =>
      AiAccount(
        id: id,
        serviceId: serviceId,
        serviceName: serviceName,
        task: task ?? this.task,
        accountLabel: accountLabel ?? this.accountLabel,
        url: url ?? this.url,
        createdAtMs: createdAtMs,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'serviceId': serviceId,
        'serviceName': serviceName,
        'task': task,
        'accountLabel': accountLabel,
        'url': url,
        'createdAtMs': createdAtMs,
      };

  factory AiAccount.fromJson(Map<String, dynamic> json) => AiAccount(
        id: json['id'] as String,
        serviceId: json['serviceId'] as String,
        serviceName: json['serviceName'] as String,
        task: json['task'] as String,
        accountLabel: json['accountLabel'] as String,
        url: json['url'] as String,
        createdAtMs: json['createdAtMs'] as int,
      );

  static String encodeList(List<AiAccount> accounts) =>
      jsonEncode(accounts.map((a) => a.toJson()).toList());

  static List<AiAccount> decodeList(String raw) {
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => AiAccount.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}

/// Status jawaban satu akun dalam satu ronde grup.
enum AnswerStatus { belum, dikirim, dijawab }

extension AnswerStatusLabel on AnswerStatus {
  String get label {
    switch (this) {
      case AnswerStatus.belum:
        return 'Belum dikirim';
      case AnswerStatus.dikirim:
        return 'Sudah dikirim';
      case AnswerStatus.dijawab:
        return 'Sudah dijawab';
    }
  }

  String get key => name;
}

AnswerStatus answerStatusFromKey(String key) =>
    AnswerStatus.values.firstWhere((s) => s.name == key,
        orElse: () => AnswerStatus.belum);

/// Jawaban satu akun di satu ronde.
class GroupAnswer {
  GroupAnswer({
    required this.accountId,
    this.status = AnswerStatus.belum,
    this.text,
  });

  final String accountId;
  final AnswerStatus status;

  /// Isi jawaban, ditempel Bibul dari WebView akun itu. Boleh kosong.
  final String? text;

  GroupAnswer copyWith({AnswerStatus? status, String? text}) => GroupAnswer(
        accountId: accountId,
        status: status ?? this.status,
        text: text ?? this.text,
      );

  Map<String, dynamic> toJson() => {
        'accountId': accountId,
        'status': status.key,
        'text': text,
      };

  factory GroupAnswer.fromJson(Map<String, dynamic> json) => GroupAnswer(
        accountId: json['accountId'] as String,
        status: answerStatusFromKey(json['status'] as String? ?? 'belum'),
        text: json['text'] as String?,
      );
}

/// Satu ronde: satu pertanyaan + jawaban tiap akun yang dipilih.
///
/// CARA KERJA JUJUR (bukan sulap): aplikasi TIDAK mengetik otomatis ke
/// layanan AI dan TIDAK membaca layar WebView (itu scraping — dilarang).
/// Alurnya: Bibul salin pertanyaan dari sini, kirim di WebView akun itu
/// (tombol layanan itu sendiri yang mengirim), lalu tempel jawabannya
/// balik ke sini. Semua jawaban terkumpul jadi satu thread diskusi.
class GroupRound {
  GroupRound({required this.prompt, required this.answers});

  final String prompt;
  final List<GroupAnswer> answers;

  bool get allAnswered =>
      answers.isNotEmpty &&
      answers.every((a) => a.status == AnswerStatus.dijawab);

  int get answeredCount =>
      answers.where((a) => a.status == AnswerStatus.dijawab).length;

  GroupAnswer? answerFor(String accountId) {
    for (final a in answers) {
      if (a.accountId == accountId) return a;
    }
    return null;
  }

  GroupRound copyWithAnswer(GroupAnswer updated) => GroupRound(
        prompt: prompt,
        answers: answers
            .map((a) => a.accountId == updated.accountId ? updated : a)
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'prompt': prompt,
        'answers': answers.map((a) => a.toJson()).toList(),
      };

  factory GroupRound.fromJson(Map<String, dynamic> json) => GroupRound(
        prompt: json['prompt'] as String,
        answers: (json['answers'] as List<dynamic>)
            .map((e) => GroupAnswer.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

/// Satu thread ruang grup.
class GroupThread {
  GroupThread({
    required this.id,
    required this.title,
    required this.accountIds,
    required this.rounds,
    required this.createdAtMs,
  });

  final String id;
  final String title;
  final List<String> accountIds;
  final List<GroupRound> rounds;
  final int createdAtMs;

  GroupRound get currentRound => rounds.last;

  /// Susun pertanyaan ronde diskusi: kutip jawaban ronde sebelumnya supaya
  /// tiap akun bisa menanggapi pemikiran akun lain.
  ///
  /// [accountNames] peta id akun -> nama tampilan (tugas akun).
  String composeDiscussionPrompt(Map<String, String> accountNames) {
    final previous = rounds.last;
    final buffer = StringBuffer(
      'Kita lagi diskusi bareng. Berikut jawaban akun lain di ronde sebelumnya:\n',
    );
    var quoted = 0;
    for (final answer in previous.answers) {
      final text = answer.text?.trim();
      if (text == null || text.isEmpty) continue;
      final name = accountNames[answer.accountId] ?? 'Akun lain';
      buffer.writeln('\n— $name:\n$text');
      quoted++;
    }
    if (quoted == 0) {
      buffer.writeln('\n(Belum ada jawaban yang ditempel di ronde sebelumnya.)');
    }
    buffer.writeln(
      '\nTanggapi jawaban di atas: apa yang kamu setujui, apa yang kamu '
      'tidak setujui dan kenapa, lalu ajukan satu pertanyaan balik buat '
      'diskusi lebih dalam.',
    );
    return buffer.toString();
  }

  GroupThread copyWithRounds(List<GroupRound> newRounds) => GroupThread(
        id: id,
        title: title,
        accountIds: accountIds,
        rounds: newRounds,
        createdAtMs: createdAtMs,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'accountIds': accountIds,
        'rounds': rounds.map((r) => r.toJson()).toList(),
        'createdAtMs': createdAtMs,
      };

  factory GroupThread.fromJson(Map<String, dynamic> json) => GroupThread(
        id: json['id'] as String,
        title: json['title'] as String,
        accountIds: (json['accountIds'] as List<dynamic>)
            .map((e) => e as String)
            .toList(),
        rounds: (json['rounds'] as List<dynamic>)
            .map((e) => GroupRound.fromJson(e as Map<String, dynamic>))
            .toList(),
        createdAtMs: json['createdAtMs'] as int,
      );

  static String encodeList(List<GroupThread> threads) =>
      jsonEncode(threads.map((t) => t.toJson()).toList());

  static List<GroupThread> decodeList(String raw) {
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => GroupThread.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}

/// Catatan lampiran yang pernah dipilih buat dikirim ke satu akun.
/// Yang disimpan cuma NAMA + ukuran + waktu — bukan isi file-nya.
/// File aslinya dikirim lewat tombol lampiran layanan itu sendiri di WebView.
class AttachmentNote {
  AttachmentNote({
    required this.accountId,
    required this.name,
    required this.sizeBytes,
    required this.atMs,
  });

  final String accountId;
  final String name;
  final int sizeBytes;
  final int atMs;

  Map<String, dynamic> toJson() => {
        'accountId': accountId,
        'name': name,
        'sizeBytes': sizeBytes,
        'atMs': atMs,
      };

  factory AttachmentNote.fromJson(Map<String, dynamic> json) =>
      AttachmentNote(
        accountId: json['accountId'] as String,
        name: json['name'] as String,
        sizeBytes: json['sizeBytes'] as int,
        atMs: json['atMs'] as int,
      );

  static String encodeList(List<AttachmentNote> notes) =>
      jsonEncode(notes.map((n) => n.toJson()).toList());

  static List<AttachmentNote> decodeList(String raw) {
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => AttachmentNote.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
