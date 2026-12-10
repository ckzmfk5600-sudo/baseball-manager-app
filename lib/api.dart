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
  static Future<List<dynamic>> getFees(int teamId) async {
    final res = await http.get(Uri.parse('$baseUrl/teams/$teamId/fees'));
    return jsonDecode(utf8.decode(res.bodyBytes));
  }

  static Future<Map<String, dynamic>> getFeeStatus(int feeId) async {
    final res = await http.get(Uri.parse('$baseUrl/fees/$feeId/status'));
    return jsonDecode(utf8.decode(res.bodyBytes));
  }

  static Future<void> createFee(int teamId, String yearMonth, int amount) async {
    final res = await http.post(
      Uri.parse('$baseUrl/teams/$teamId/fees'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'yearMonth': yearMonth, 'amount': amount}),
    );
    _check(res);
  }

  // POST 보내고 결과 받기 (에러면 서버 메시지로 예외)
  static Future<dynamic> _post(String path, Map<String, dynamic> data) async {
    final res = await http.post(
      Uri.parse('$baseUrl$path'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(data),
    );
    _check(res);
    return jsonDecode(utf8.decode(res.bodyBytes));
  }

  static Future<dynamic> createTeam(
      String teamName, String name, int? backNumber, String position) {
    return _post('/teams', {
      'name': teamName,
      'managerName': name,
      'backNumber': backNumber,
      'position': position,
    });
  }

  static Future<dynamic> joinTeam(
      String inviteCode, String name, int? backNumber, String position) {
    return _post('/members', {
      'inviteCode': inviteCode,
      'name': name,
      'backNumber': backNumber,
      'position': position,
    });
  }

  static Future<void> createGame(int teamId, String opponent, DateTime gameDate,
      String place, DateTime voteDeadline) async {
    final res = await http.post(
      Uri.parse('$baseUrl/teams/$teamId/games'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'opponent': opponent,
        'gameDate': gameDate.toIso8601String(),
        'place': place,
        'voteDeadline': voteDeadline.toIso8601String(),
      }),
    );
    _check(res);
  }

  static Future<void> pay(int feeId, int memberId) async {
    final res = await http.post(
      Uri.parse('$baseUrl/fees/$feeId/payments'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'memberId': memberId}),
    );
    _check(res);
  }

  static Future<void> cancelPayment(int feeId, int memberId) async {
    final res = await http.delete(Uri.parse('$baseUrl/fees/$feeId/payments/$memberId'));
    _check(res);
  }

  // 에러면 서버 메시지로 예외 던지기
  static void _check(http.Response res) {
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