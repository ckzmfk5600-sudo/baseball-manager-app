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

      roleLabel(member['role']),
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
              leading: const Icon(Icons.manage_accounts),
              title: const Text('팀원 관리'),
              subtitle: const Text('감독 지정, PIN 초기화'),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => MemberManageScreen(team: team, member: member)),
              ),
            ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.notifications_active),
            title: const Text('알림 테스트'),
            subtitle: const Text('나에게 테스트 알림 보내기'),
            onTap: () async {
              try {
                await Api.sendTestPush();
                if (context.mounted) _toast(context, '보냈어요! 잠시 뒤 알림을 확인하세요');
              } catch (e) {
                if (context.mounted) _toast(context, e.toString().replaceFirst('Exception: ', ''));
              }
            },
          ),

          if (_isManager)
            ListTile(
              leading: const Icon(Icons.event_available),
              title: const Text('월요일 투표 알림 미리 보내기'),
              subtitle: const Text('이번 주 경기 미투표자에게 지금 보내기'),
              onTap: () async {
                try {
                  await Api.testMondayPush();
                  if (context.mounted) _toast(context, '보냈어요');
                } catch (e) {
                  if (context.mounted) _toast(context, e.toString().replaceFirst('Exception: ', ''));
                }
              },
            ),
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
// 총무용: 팀원을 눌러 감독 지정/해제, PIN 초기화
class MemberManageScreen extends StatefulWidget {
  final Map<String, dynamic> team;
  final Map<String, dynamic> member;
  const MemberManageScreen({super.key, required this.team, required this.member});

  @override
  State<MemberManageScreen> createState() => _MemberManageScreenState();
}

class _MemberManageScreenState extends State<MemberManageScreen> {
  late Future<List<dynamic>> _members;

  @override
  void initState() {
    super.initState();
    _members = Api.getMembers(widget.team['id']);
  }

  void _toast(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _run(Future<void> Function() action, String done) async {
    try {
      await action();
      _toast(done);
      setState(() => _members = Api.getMembers(widget.team['id']));   // 목록 새로고침
    } catch (e) {
      _toast(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _openMenu(Map<String, dynamic> m) async {
    final isCoach = m['role'] == 'COACH';
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(title: Text(m['name'], style: const TextStyle(fontWeight: FontWeight.bold))),
            ListTile(
              leading: const Icon(Icons.sports),
              title: Text(isCoach ? '감독 해제' : '감독으로 지정'),
              onTap: () => Navigator.pop(ctx, 'role'),
            ),
            ListTile(
              leading: const Icon(Icons.lock_reset),
              title: const Text('PIN 초기화'),
              onTap: () => Navigator.pop(ctx, 'pin'),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;

    if (choice == 'role') {
      await _run(() => Api.changeRole(m['id'], isCoach ? 'MEMBER' : 'COACH'),
          isCoach ? '${m['name']}님 감독을 해제했어요' : '${m['name']}님을 감독으로 지정했어요');
    } else if (choice == 'pin') {
      await _run(() => Api.resetPin(m['id']),
          '${m['name']}님 PIN을 초기화했어요. 바로 로그인하라고 알려주세요.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('팀원 관리')),
      body: FutureBuilder<List<dynamic>>(
        future: _members,
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final others =
          snapshot.data!.where((m) => m['id'] != widget.member['id']).toList();
          return ListView(
            children: others
                .map((m) => ListTile(
              leading: CircleAvatar(child: Text('${m['backNumber'] ?? ''}')),
              title: Text(m['name']),
              subtitle: Text(roleLabel(m['role'])),
              trailing: const Icon(Icons.more_vert),
              onTap: () => _openMenu(m),
            ))
                .toList(),
          );
        },
      ),
    );
  }
}