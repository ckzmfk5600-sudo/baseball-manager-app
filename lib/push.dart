import 'package:firebase_messaging/firebase_messaging.dart';
import 'api.dart';

class Push {
  // 로그인한 뒤 호출: 알림 권한 묻기 + 이 폰의 토큰을 서버에 저장
  static Future<void> register() async {
    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission();
      final token = await messaging.getToken();
      if (token != null) await Api.saveFcmToken(token);
      // 토큰은 가끔 바뀌어서, 바뀌면 다시 저장
      messaging.onTokenRefresh.listen((t) => Api.saveFcmToken(t));
    } catch (e) {
      // 알림 등록이 실패해도 앱은 그냥 쓸 수 있게
    }
  }
}