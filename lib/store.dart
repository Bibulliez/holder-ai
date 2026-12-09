// Penyimpanan lokal Holder AI (SharedPreferences, di HP saja).
//
// Tidak ada data yang keluar dari HP. Tidak ada server, tidak ada akun
// Astro yang menyimpan apa pun. Kalau aplikasi dihapus, datanya ikut hilang.
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

class HolderStore {
  HolderStore(this._prefs);

  final SharedPreferences _prefs;

  static const _accountsKey = 'holder_accounts_v1';
  static const _threadsKey = 'holder_threads_v1';
  static const _attachmentsKey = 'holder_attachments_v1';
  static const _discussionsKey = 'holder_discussions_v2';

  static Future<HolderStore> load() async {
    final prefs = await SharedPreferences.getInstance();
    return HolderStore(prefs);
  }

  // ---------- Akun ----------

  List<AiAccount> get accounts {
    final raw = _prefs.getString(_accountsKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      return AiAccount.decodeList(raw);
    } catch (_) {
      return [];
    }
  }

  Future<void> saveAccounts(List<AiAccount> accounts) =>
      _prefs.setString(_accountsKey, AiAccount.encodeList(accounts));

  Future<void> addAccount(AiAccount account) async {
    final list = accounts..add(account);
    await saveAccounts(list);
  }

  Future<void> updateAccount(AiAccount updated) async {
    final list = accounts
        .map((a) => a.id == updated.id ? updated : a)
        .toList();
    await saveAccounts(list);
  }

  Future<void> deleteAccount(String id) async {
    final list = accounts.where((a) => a.id != id).toList();
    await saveAccounts(list);
    // Thread grup yang memakai akun ini tetap ada; jawabannya ikut tersimpan.
  }

  /// Apakah sudah ada akun lain dengan layanan yang sama?
  /// Penting: di Android, WebView berbagi cookie per aplikasi — dua akun
  /// layanan yang SAMA akan berbagi sesi login di v1. Beda layanan aman.
  bool hasSameService(String serviceId, {String? exceptId}) => accounts.any(
        (a) =>
            a.serviceId == serviceId &&
            a.serviceId != 'lainnya' &&
            a.id != exceptId,
      );

  AiAccount? accountById(String id) {
    for (final a in accounts) {
      if (a.id == id) return a;
    }
    return null;
  }

  // ---------- Thread grup ----------

  List<GroupThread> get threads {
    final raw = _prefs.getString(_threadsKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      return GroupThread.decodeList(raw);
    } catch (_) {
      return [];
    }
  }

  Future<void> saveThreads(List<GroupThread> threads) =>
      _prefs.setString(_threadsKey, GroupThread.encodeList(threads));

  Future<void> addThread(GroupThread thread) async {
    final list = threads..add(thread);
    await saveThreads(list);
  }

  Future<void> updateThread(GroupThread updated) async {
    final list =
        threads.map((t) => t.id == updated.id ? updated : t).toList();
    await saveThreads(list);
  }

  Future<void> deleteThread(String id) async {
    final list = threads.where((t) => t.id != id).toList();
    await saveThreads(list);
  }

  // ---------- Diskusi otomatis (v2) ----------

  List<DiscussionThread> get discussions {
    final raw = _prefs.getString(_discussionsKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      return DiscussionThread.decodeList(raw);
    } catch (_) {
      return [];
    }
  }

  Future<void> saveDiscussions(List<DiscussionThread> threads) =>
      _prefs.setString(_discussionsKey, DiscussionThread.encodeList(threads));

  Future<void> addDiscussion(DiscussionThread thread) async {
    final list = discussions..add(thread);
    await saveDiscussions(list);
  }

  Future<void> updateDiscussion(DiscussionThread updated) async {
    final list =
        discussions.map((t) => t.id == updated.id ? updated : t).toList();
    await saveDiscussions(list);
  }

  Future<void> deleteDiscussion(String id) async {
    final list = discussions.where((t) => t.id != id).toList();
    await saveDiscussions(list);
  }

  // ---------- Lampiran ----------

  List<AttachmentNote> attachmentsFor(String accountId) {
    final raw = _prefs.getString(_attachmentsKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      return AttachmentNote.decodeList(raw)
          .where((n) => n.accountId == accountId)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> addAttachment(AttachmentNote note) async {
    final raw = _prefs.getString(_attachmentsKey);
    final all = (raw == null || raw.isEmpty)
        ? <AttachmentNote>[]
        : AttachmentNote.decodeList(raw);
    all.add(note);
    await _prefs.setString(_attachmentsKey, AttachmentNote.encodeList(all));
  }
}
