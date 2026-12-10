import 'package:flutter/material.dart';

import 'api.dart';
import 'home_screen.dart';
import 'start_screen.dart';
import 'profile_form_screen.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});


  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '우리 야구단',
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: const StartScreen(),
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
                    trailing: m['role'] == 'MANAGER'
                        ? const Chip(label: Text('총무'))
                        : null,
                    onTap: () => Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(
                        builder: (_) => HomeScreen(team: _team!, member: m),
                      ),
                          (_) => false,
                    ),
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