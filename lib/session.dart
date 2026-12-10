import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'api.dart';

class Session {
  static const _key = 'session';

  static Future<void> save(
      Map<String, dynamic> team, Map<String, dynamic> member, String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode({'team': team, 'member': member, 'token': token}));
    Api.token = token;
  }

  // 저장된 게 있으면 {team, member, token}, 없으면 null
  static Future<Map<String, dynamic>?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_key);
    if (saved == null) return null;
    final Map<String, dynamic> data = jsonDecode(saved);
    Api.token = data['token'];
    return data;
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
    Api.token = null;
  }
}