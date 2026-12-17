import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class Api {
  // 배포 후에는 AWS 서버 주소로 바꾸면 돼요 (예: 'http://13.125.xxx.xxx:8080/api')
  static const String? deployUrl = null;                              // 로컬 테스트
  //static const String? deployUrl = 'http://32.237.75.174:8080/api'; // AWS

  static String get baseUrl =>
      deployUrl ??
          (kIsWeb ? 'http://localhost:8080/api' : 'http://10.0.2.2:8080/api');

  // 로그인하면 여기에 출입증이 들어가요
  static String? token;

  static Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    if (token != null) 'Authorization': 'Bearer $token',
  };

  static Uri _u(String path) => Uri.parse('$baseUrl$path');

  static Future<void> saveFcmToken(String token) =>
      _put('/members/me/fcm-token', {'token': token});

  static Future<void> sendTestPush() => _post('/push/test');

  // 응답 처리: 200이 아니면 서버 메시지로 예외
  static dynamic _handle(http.Response res) {
    final text = utf8.decode(res.bodyBytes);
    final body = text.isEmpty ? null : jsonDecode(text);
    if (res.statusCode != 200) {
      throw Exception(body is Map ? body['message'] : '오류가 발생했어요 (${res.statusCode})');
    }
    return body;
  }

  static Future<dynamic> _get(String path) async =>
      _handle(await http.get(_u(path), headers: _headers));

  static Future<dynamic> _post(String path, [Map<String, dynamic>? data]) async =>
      _handle(await http.post(_u(path), headers: _headers, body: jsonEncode(data ?? {})));

  static Future<dynamic> _put(String path, Map<String, dynamic> data) async =>
      _handle(await http.put(_u(path), headers: _headers, body: jsonEncode(data)));

  static Future<dynamic> _delete(String path) async =>
      _handle(await http.delete(_u(path), headers: _headers));

  // ---------- 팀·팀원 ----------
  static Future<Map<String, dynamic>> getTeam(String inviteCode) async =>
      await _get('/teams/$inviteCode');

  static Future<List<dynamic>> getMembers(int teamId) async =>
      await _get('/teams/$teamId/members');

  static Future<Map<String, dynamic>> createTeam(
      String teamName, String name, int? backNumber, String position, String pin) async =>
      await _post('/teams', {
        'name': teamName,
        'managerName': name,
        'backNumber': backNumber,
        'position': position,
        'pin': pin,
      });

  static Future<Map<String, dynamic>> joinTeam(
      String inviteCode, String name, int? backNumber, String position, String pin) async =>
      await _post('/members', {
        'inviteCode': inviteCode,
        'name': name,
        'backNumber': backNumber,
        'position': position,
        'pin': pin,
      });

  // ---------- 로그인 ----------
  static Future<Map<String, dynamic>> login(int memberId, String pin) async {
    final Map<String, dynamic> result =
    await _post('/auth/login', {'memberId': memberId, 'pin': pin});
    token = result['token'];
    return result;
  }

  static Future<void> changePin(String currentPin, String newPin) =>
      _put('/auth/pin', {'currentPin': currentPin, 'newPin': newPin});

  static Future<void> resetPin(int memberId) => _delete('/auth/members/$memberId/pin');

  // ---------- 경기·투표 ----------
  static Future<List<dynamic>> getGames(int teamId) async =>
      await _get('/teams/$teamId/games');

  static Future<void> changeRole(int memberId, String role) =>
      _put('/members/$memberId/role', {'role': role});

  static Future<void> createGame(int teamId, String opponent, DateTime gameDate,
      String place, DateTime voteDeadline) =>
      _post('/teams/$teamId/games', {
        'opponent': opponent,
        'gameDate': gameDate.toIso8601String(),
        'place': place,
        'voteDeadline': voteDeadline.toIso8601String(),
      });

  static Future<Map<String, dynamic>> getAttendance(int gameId) async =>
      await _get('/games/$gameId/attendances');

  static Future<void> vote(int gameId, int memberId, String status) =>
      _put('/games/$gameId/attendances', {'memberId': memberId, 'status': status});

  static Future<void> updateGame(int gameId, String opponent, DateTime gameDate,
      String place, DateTime voteDeadline) =>
      _put('/games/$gameId', {
        'opponent': opponent,
        'gameDate': gameDate.toIso8601String(),
        'place': place,
        'voteDeadline': voteDeadline.toIso8601String(),
      });

  static Future<void> deleteGame(int gameId) => _delete('/games/$gameId');

  // ---------- 회비 ----------
  static Future<List<dynamic>> getFees(int teamId) async =>
      await _get('/teams/$teamId/fees');

  static Future<Map<String, dynamic>> getFeeStatus(int feeId) async =>
      await _get('/fees/$feeId/status');

  static Future<void> createFee(int teamId, String yearMonth, int amount) =>
      _post('/teams/$teamId/fees', {'yearMonth': yearMonth, 'amount': amount});

  static Future<void> pay(int feeId, int memberId) =>
      _post('/fees/$feeId/payments', {'memberId': memberId});

  static Future<void> cancelPayment(int feeId, int memberId) =>
      _delete('/fees/$feeId/payments/$memberId');

  static Future<int> remindUnpaid(int feeId) async => await _post('/fees/$feeId/remind');

  static Future<void> testMondayPush() => _post('/push/test-monday');

  // ---------- 공지 ----------
  static Future<List<dynamic>> getNotices(int teamId) async =>
      await _get('/teams/$teamId/notices');

  static Future<void> createNotice(int teamId, String title, String content, bool pinned) =>
      _post('/teams/$teamId/notices', {'title': title, 'content': content, 'pinned': pinned});

  static Future<void> updateNotice(int noticeId, String title, String content, bool pinned) =>
      _put('/notices/$noticeId', {'title': title, 'content': content, 'pinned': pinned});

  static Future<void> deleteNotice(int noticeId) => _delete('/notices/$noticeId');
}