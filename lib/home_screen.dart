import 'package:flutter/material.dart';
import 'api.dart';
import 'game_detail_screen.dart';
import 'fees_tab.dart';
import 'package:flutter/services.dart';

import 'game_create_screen.dart';

import 'settings_screen.dart';
import 'notices_tab.dart';
import 'push.dart';

class HomeScreen extends StatefulWidget {
  final Map<String, dynamic> team;
  final Map<String, dynamic> member;
  const HomeScreen({super.key, required this.team, required this.member});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  @override
  void initState() {
    super.initState();
    Push.register();   // 홈에 들어올 때마다 이 폰의 알림 주소를 서버에 저장
  }

  @override
  Widget build(BuildContext context) {
    final tabs = [
      GamesTab(team: widget.team, member: widget.member),
      FeesTab(team: widget.team, member: widget.member),
      NoticesTab(team: widget.team, member: widget.member),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.team['name']),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: '설정',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => SettingsScreen(team: widget.team, member: widget.member),
              ),
            ),
          ),
        ],
      ),
      body: tabs[_tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.sports_baseball), label: '경기'),
          NavigationDestination(icon: Icon(Icons.payments), label: '회비'),
          NavigationDestination(icon: Icon(Icons.campaign), label: '공지'),
        ],
      ),
    );
  }
}
class GamesTab extends StatefulWidget {
  final Map<String, dynamic> team;
  final Map<String, dynamic> member;
  const GamesTab({super.key, required this.team, required this.member});

  @override
  State<GamesTab> createState() => _GamesTabState();
}


class _GamesTabState extends State<GamesTab> {
  late Future<List<dynamic>> _games;

  bool get _isManager => widget.member['role'] == 'MANAGER';

  @override
  void initState() {
    super.initState();
    _games = Api.getGames(widget.team['id']);
  }

  void _reload() {
    setState(() => _games = Api.getGames(widget.team['id']));
  }

  Future<void> _openCreate() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => GameCreateScreen(teamId: widget.team['id'])),
    );
    if (created == true) _reload();   // 등록했으면 목록 새로고침
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: _isManager
          ? FloatingActionButton.extended(
        onPressed: _openCreate,
        icon: const Icon(Icons.add),
        label: const Text('경기 등록'),
      )
          : null,
      body: FutureBuilder<List<dynamic>>(
        future: _games,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final games = snapshot.data!;
          if (games.isEmpty) {
            return const Center(child: Text('등록된 경기가 없어요'));
          }
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView.separated(
              itemCount: games.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final g = games[i];
                return ListTile(
                  leading: const Icon(Icons.event),
                  title: Text('vs ${g['opponent']}'),
                  subtitle: Text('${formatDate(g['gameDate'])} · ${g['place'] ?? ''}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    final changed = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => GameDetailScreen(
                            game: g, member: widget.member, teamId: widget.team['id']),
                      ),
                    );
                    if (changed == true) _reload();
                  },
                );
              },
            ),
          );
        },
      ),
    );
  }
}

// "2026-12-13T10:00:00" → "12월 13일(일) 10:00"
String formatDate(String? iso) {
  if (iso == null) return '';
  final d = DateTime.parse(iso);
  const days = ['월', '화', '수', '목', '금', '토', '일'];
  final hh = d.hour.toString().padLeft(2, '0');
  final mm = d.minute.toString().padLeft(2, '0');
  return '${d.month}월 ${d.day}일(${days[d.weekday - 1]}) $hh:$mm';
}

// 초대 코드 보여주고 복사하기
Future<void> showInviteCodeDialog(BuildContext context, String code) {
  return showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('팀 초대 코드'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(code,
              style: Theme.of(ctx).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold, letterSpacing: 4)),
          const SizedBox(height: 8),
          const Text('팀원들에게 이 코드를 알려주세요'),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            Clipboard.setData(ClipboardData(text: code));
            Navigator.pop(ctx);
            ScaffoldMessenger.of(context)
                .showSnackBar(const SnackBar(content: Text('초대 코드를 복사했어요')));
          },
          child: const Text('복사'),
        ),
        FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('확인')),
      ],
    ),
  );
}

String roleLabel(String? role) => switch (role) {
  'MANAGER' => '총무',
  'COACH' => '감독',
  _ => '팀원',
};