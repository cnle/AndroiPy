import 'package:shared_preferences/shared_preferences.dart';

/// GitHub token 安全存储与鉴权（存于 SharedPreferences，真机建议用 EncryptedSharedPreferences）。
class GithubAuth {
  static const _key = 'github_token';

  static Future<void> save(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, token);
  }

  static Future<String?> load() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_key);
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }

  static Map<String, String> authHeaders(String token) => {
        'Authorization': 'token $token',
        'Accept': 'application/vnd.github+json',
      };
}
