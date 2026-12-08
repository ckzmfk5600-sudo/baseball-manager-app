import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class Api {
  // 웹은 localhost, 안드로이드 에뮬레이터는 10.0.2.2가 내 컴퓨터예요
  static String get baseUrl =>
      kIsWeb ? 'http://localhost:8080/api' : 'http://10.0.2.2:8080/api';

  static Future<Map<String, dynamic>> getTeam(String inviteCode) async {
    final res = await http.get(Uri.parse('$baseUrl/teams/$inviteCode'));
    final body = jsonDecode(utf8.decode(res.bodyBytes));
    if (res.statusCode != 200) throw Exception(body['message']);
    return body;
  }

  static Future<List<dynamic>> getMembers(int teamId) async {
    final res = await http.get(Uri.parse('$baseUrl/teams/$teamId/members'));
    return jsonDecode(utf8.decode(res.bodyBytes));
  }
}