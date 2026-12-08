import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class Api {
  static Future<List<dynamic>> getGames(int teamId) async {
    final res = await http.get(Uri.parse('$baseUrl/teams/$teamId/games'));
    return jsonDecode(utf8.decode(res.bodyBytes));
  }

  static Future<Map<String, dynamic>> getAttendance(int gameId) async {
    final res = await http.get(Uri.parse('$baseUrl/games/$gameId/attendances'));
    return jsonDecode(utf8.decode(res.bodyBytes));
  }

  static Future<void> vote(int gameId, int memberId, String status) async {
    final res = await http.put(
      Uri.parse('$baseUrl/games/$gameId/attendances'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'memberId': memberId, 'status': status}),
    );
    if (res.statusCode != 200) {
      final body = jsonDecode(utf8.decode(res.bodyBytes));
      throw Exception(body['message']);
    }
  }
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