import 'package:flutter/material.dart';
import 'api.dart';
import 'home_screen.dart';
import 'game_create_screen.dart';

class GameDetailScreen extends StatefulWidget {
  final Map<String, dynamic> game;
  final Map<String, dynamic> member;
  final int teamId;
  const GameDetailScreen(
      {super.key, required this.game, required this.member, required this.teamId});

  @override
  State<GameDetailScreen> createState() => _GameDetailScreenState();
}

class _GameDetailScreenState extends State<GameDetailScreen> {
  Map<String, dynamic>? _summary;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = await Api.getAttendance(widget.game['id']);
    setState(() => _summary = s);
  }

  Future<void> _vote(String status) async {
    try {
      await Api.vote(widget.game['id'], widget.member['id'], status);
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  // 내가 현재 어디에 투표했는지
  String? get _myStatus {
    final name = widget.member['name'];
    if (_summary == null) return null;
    if ((_summary!['attend'] as List).contains(name)) return 'ATTEND';
    if ((_summary!['absent'] as List).contains(name)) return 'ABSENT';
    if ((_summary!['undecided'] as List).contains(name)) return 'UNDECIDED';
    return null;
  }

  bool get _isManager => widget.member['role'] == 'MANAGER';

  Future<void> _edit() async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => GameCreateScreen(teamId: widget.teamId, game: widget.game),
      ),
    );
    if (changed == true && mounted) Navigator.pop(context, true);   // 목록으로 돌아가서 새로고침
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('경기 삭제'),
        content: Text('vs ${widget.game['opponent']} 경기를 삭제할까요?\n참석 투표도 함께 지워져요.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('취소')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('삭제')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Api.deleteGame(widget.game['id']);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.game;
    final s = _summary;

    return Scaffold(
      appBar: AppBar(
        title: Text('vs ${g['opponent']}'),
        actions: _isManager
            ? [
          IconButton(icon: const Icon(Icons.edit), tooltip: '수정', onPressed: _edit),
          IconButton(icon: const Icon(Icons.delete), tooltip: '삭제', onPressed: _delete),
        ]
            : null,
      ),
      body: s == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(formatDate(g['gameDate']),
              style: Theme.of(context).textTheme.titleLarge),
          Text(g['place'] ?? ''),
          Text('투표 마감: ${formatDate(g['voteDeadline'])}',
              style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 24),
          const Text('내 참석 여부'),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'ATTEND', label: Text('참석')),
              ButtonSegment(value: 'ABSENT', label: Text('불참')),
              ButtonSegment(value: 'UNDECIDED', label: Text('미정')),
            ],
            selected: {if (_myStatus != null) _myStatus!},
            emptySelectionAllowed: true,
            onSelectionChanged: (v) {
              if (v.isNotEmpty) _vote(v.first);
            },
          ),
          const SizedBox(height: 24),
          _group('참석', s['attend'], Colors.green),
          _group('불참', s['absent'], Colors.red),
          _group('미정', s['undecided'], Colors.orange),
          _group('미투표', s['notVoted'], Colors.grey),
        ],
      ),
    );
  }

  Widget _group(String title, List<dynamic> names, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$title ${names.length}명',
                style: TextStyle(color: color, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: names.map((n) => Chip(label: Text(n))).toList(),
            ),
          ],
        ),
      ),
    );
  }
}