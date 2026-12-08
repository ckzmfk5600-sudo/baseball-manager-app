import 'package:flutter/material.dart';
import 'api.dart';
import 'home_screen.dart';

class GameDetailScreen extends StatefulWidget {
  final Map<String, dynamic> game;
  final Map<String, dynamic> member;
  const GameDetailScreen({super.key, required this.game, required this.member});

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

  @override
  Widget build(BuildContext context) {
    final g = widget.game;
    final s = _summary;

    return Scaffold(
      appBar: AppBar(title: Text('vs ${g['opponent']}')),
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