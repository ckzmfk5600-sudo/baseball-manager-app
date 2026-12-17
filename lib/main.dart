import 'package:flutter/material.dart';

import 'api.dart';
import 'home_screen.dart';
import 'start_screen.dart';
import 'profile_form_screen.dart';
import 'session.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

// 앱이 켜져 있을 때 온 알림을 화면 아래에 띄우기 위한 열쇠
final messengerKey = GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();


  await Firebase.initializeApp();


  FirebaseMessaging.onMessage.listen((message) {
    final n = message.notification;
    if (n == null) return;
    messengerKey.currentState?.showSnackBar(
      SnackBar(content: Text('${n.title ?? ''}\n${n.body ?? ''}')),
    );
  });

  final session = await Session.load();


  runApp(MyApp(session: session));
}

class MyApp extends StatelessWidget {
  final Map<String, dynamic>? session;
  const MyApp({super.key, this.session});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '우리 야구단',
      scaffoldMessengerKey: messengerKey,
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: session == null
          ? const StartScreen()
          : HomeScreen(team: session!['team'], member: session!['member']),
    );
  }
}
class JoinScreen extends StatefulWidget {
  const JoinScreen({super.key});

  @override
  State<JoinScreen> createState() => _JoinScreenState();
}

class _JoinScreenState extends State<JoinScreen> {
  final _codeController = TextEditingController();

  Map<String, dynamic>? _team;

  List<dynamic> _members = [];

  String? _error;

  Future<void> _findTeam() async {
    setState(() => _error = null);
    try {
      final team = await Api.getTeam(_codeController.text.trim().toUpperCase());
      final members = await Api.getMembers(team['id']);
      setState(() {
        _team = team;
        _members = members;
      });
    } catch (e) {
      setState(() {
        _team = null;
        _members = [];
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('팀 입장')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _codeController,
              decoration: const InputDecoration(
                labelText: '초대 코드',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(onPressed: _findTeam, child: const Text('팀 찾기')),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
            if (_team != null) ...[
              const SizedBox(height: 24),
              Text(_team!['name'],
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 8),
              const Text('내 이름을 선택하세요'),
              Expanded(
                child: ListView(
                  children: _members.map((m) => ListTile(
                    leading: CircleAvatar(child: Text('${m['backNumber'] ?? ''}')),
                    title: Text(m['name']),
                    subtitle: Text(m['position'] ?? ''),
                    trailing: m['role'] == 'MEMBER'
                        ? null
                        : Chip(label: Text(roleLabel(m['role']))),
                    onTap: () async {
                      final pin = await askPin(context, '${m['name']}님 PIN',
                          '처음 로그인이면 앞으로 쓸 PIN 4자리를 정해주세요');
                      if (pin == null) return;
                      try {
                        final result = await Api.login(m['id'], pin);
                        await Session.save(_team!, result['member'], result['token']);
                        if (!mounted) return;
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(
                            builder: (_) => HomeScreen(team: _team!, member: result['member']),
                          ),
                              (_) => false,
                        );
                      } catch (e) {
                        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
                      }
                    },
                  )).toList(),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => ProfileFormScreen(team: _team)),
                ),
                child: const Text('목록에 내 이름이 없나요? 가입하기'),
              ),
            ],
          ],
        ),
      ),
    );
  }

}

// PIN 4자리 입력 창. 취소하면 null
Future<String?> askPin(BuildContext context, String title, String hint) {
  final ctrl = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        obscureText: true,
        maxLength: 4,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(helperText: hint),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('취소')),
        FilledButton(
          onPressed: () {
            if (RegExp(r'^\d{4}$').hasMatch(ctrl.text)) Navigator.pop(ctx, ctrl.text);
          },
          child: const Text('확인'),
        ),
      ],
    ),
  );
}
