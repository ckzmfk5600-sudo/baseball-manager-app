import 'package:flutter/material.dart';
import 'api.dart';
import 'home_screen.dart';
import 'session.dart';
import 'start_screen.dart';

class SettingsScreen extends StatelessWidget {
  final Map<String, dynamic> team;
  final Map<String, dynamic> member;
  const SettingsScreen({super.key, required this.team, required this.member});

  bool get _isManager => member['role'] == 'MANAGER';

  void _toast(BuildContext context, String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _changePin(BuildContext context) async {
    final current = TextEditingController();
    final next = TextEditingController();
    final confirm = TextEditingController();

    Widget pinField(TextEditingController c, String label) => TextField(
      controller: c,
      obscureText: true,
      maxLength: 4,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(labelText: label),
    );

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('PIN 변경'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            pinField(current, '현재 PIN'),
            pinField(next, '새 PIN (숫자 4자리)'),
            pinField(confirm, '새 PIN 확인'),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('취소')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('변경')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;

    if (next.text != confirm.text) return _toast(context, '새 PIN이 서로 달라요');
    try {
      await Api.changePin(current.text, next.text);
      if (context.mounted) _toast(context, 'PIN을 바꿨어요');
    } catch (e) {
      if (context.mounted) _toast(context, e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _logout(BuildContext context) async {
    await Session.clear();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const StartScreen()),
          (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final info = [
      if (member['backNumber'] != null) '${member['backNumber']}번',
      if ((member['position'] ?? '').isNotEmpty) member['position'],
      _isManager ? '총무' : '팀원',
    ].join(' · ');

    return Scaffold(
      appBar: AppBar(title: const Text('설정')),
      body: ListView(
        children: [
          ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person)),
            title: Text(member['name']),
            subtitle: Text('${team['name']} · $info'),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.lock),
            title: const Text('PIN 변경'),
            onTap: () => _changePin(context),
          ),
          ListTile(
            leading: const Icon(Icons.group_add),
            title: const Text('초대 코드'),
            subtitle: Text(team['inviteCode']),
            onTap: () => showInviteCodeDialog(context, team['inviteCode']),
          ),
          if (_isManager)
            ListTile(
              leading: const Icon(Icons.lock_reset),
              title: const Text('팀원 PIN 초기화'),
              subtitle: const Text('PIN을 잊은 팀원이 있을 때'),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => PinResetScreen(team: team, member: member)),
              ),
            ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('나가기'),
            onTap: () => _logout(context),
          ),
        ],
      ),
    );
  }
}

// 총무용: 팀원 목록에서 골라 PIN 초기화
class PinResetScreen extends StatelessWidget {
  final Map<String, dynamic> team;
  final Map<String, dynamic> member;
  const PinResetScreen({super.key, required this.team, required this.member});

  Future<void> _reset(BuildContext context, Map<String, dynamic> m) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('PIN 초기화'),
        content: Text('${m['name']}님의 PIN을 초기화할까요?\n'
            '다음에 로그인할 때 입력한 4자리가 새 PIN이 돼요.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('취소')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('초기화')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await Api.resetPin(m['id']);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('${m['name']}님 PIN을 초기화했어요. 바로 로그인하라고 알려주세요.')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('팀원 PIN 초기화')),
      body: FutureBuilder<List<dynamic>>(
        future: Api.getMembers(team['id']),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final others = snapshot.data!.where((m) => m['id'] != member['id']).toList();
          return ListView(
            children: others
                .map((m) => ListTile(
              leading: CircleAvatar(child: Text('${m['backNumber'] ?? ''}')),
              title: Text(m['name']),
              trailing: const Icon(Icons.lock_reset),
              onTap: () => _reset(context, m),
            ))
                .toList(),
          );
        },
      ),
    );
  }
}