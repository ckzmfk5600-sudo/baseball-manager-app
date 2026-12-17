package com.yonghyun.baseball_app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // 안드로이드 8 이상: 중요도 "높음" 채널이어야 화면 위에 팝업으로 떠요
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                "baseball_alerts", "야구단 알림", NotificationManager.IMPORTANCE_HIGH
            )
            channel.description = "투표, 회비, 공지 알림"
            getSystemService(NotificationManager::class.java).createNotificationChannel(channel)
        }
    }
}