// Penyimpanan kunci API (SharedPreferences, di perangkat saja).
//
// Kunci HANYA di perangkat Bibul. Tidak dikirim ke server mana pun,
// tidak ditulis di file lain, tidak dicatat di log. Layar pengaturan
// cuma menampilkan kunci sebagian (awal + akhir) supaya bisa dicek
// tanpa membocorkan kunci utuh.
import 'package:shared_preferences/shared_preferences.dart';

class ApiKeyStore {
  ApiKeyStore(this._prefs);

  final SharedPreferences _prefs;

  static const _prefix = 'holder_apikey_';

  static Future<ApiKeyStore> load() async {
    final prefs = await SharedPreferences.getInstance();
    return ApiKeyStore(prefs);
  }

  static String _keyFor(String providerId) => '$_prefix$providerId';

  /// Kunci mentah buat layanan ini, atau null kalau belum dipasang.
  String? keyFor(String providerId) => _prefs.getString(_keyFor(providerId));

  bool hasKey(String providerId) {
    final key = keyFor(providerId);
    return key != null && key.trim().isNotEmpty;
  }

  Future<void> saveKey(String providerId, String key) =>
      _prefs.setString(_keyFor(providerId), key.trim());

  Future<void> deleteKey(String providerId) =>
      _prefs.remove(_keyFor(providerId));

  /// Tampil sebagian, mis. "AIza...xxxx" — cukup buat ngecek kunci mana
  /// yang terpasang, tanpa membocorkan kunci utuh.
  static String masked(String key) {
    if (key.length <= 8) return '••••••••';
    return '${key.substring(0, 4)}...${key.substring(key.length - 4)}';
  }
}
