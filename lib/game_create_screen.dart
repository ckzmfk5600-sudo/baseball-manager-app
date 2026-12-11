import 'package:flutter/material.dart';
import 'api.dart';
import 'home_screen.dart';

class GameCreateScreen extends StatefulWidget {
  final int teamId;
  final Map<String, dynamic>? game;   // 있으면 수정 모드
  const GameCreateScreen({super.key, required this.teamId, this.game});

  @override
  State<GameCreateScreen> createState() => _GameCreateScreenState();
}

class _GameCreateScreenState extends State<GameCreateScreen> {
  final _opponentCtrl = TextEditingController();
  final _placeCtrl = TextEditingController();
  DateTime? _gameDate;
  DateTime? _deadline;
  bool _saving = false;

  bool get _isEdit => widget.game != null;

  @override
  void initState() {
    super.initState();
    final g = widget.game;
    if (g != null) {
      _opponentCtrl.text = g['opponent'] ?? '';
      _placeCtrl.text = g['place'] ?? '';
      _gameDate = DateTime.parse(g['gameDate']);
      _deadline = g['voteDeadline'] != null
          ? DateTime.parse(g['voteDeadline'])
          : DateTime(_gameDate!.year, _gameDate!.month, _gameDate!.day - 2, 23, 59);
    }
  }

  // 달력 → 시계 순서로 날짜와 시간 고르기
  Future<DateTime?> _pickDateTime(DateTime initial) async {
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return null;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null) return null;
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  Future<void> _pickGameDate() async {
    final now = DateTime.now();
    final picked = await _pickDateTime(
        _gameDate ?? DateTime(now.year, now.month, now.day + 1, 10, 0));
    if (picked == null) return;
    setState(() {
      _gameDate = picked;
      // 마감은 기본으로 경기 전날 23:59
      _deadline = DateTime(picked.year, picked.month, picked.day - 2, 23, 59);
    });
  }

  Future<void> _pickDeadline() async {
    final picked = await _pickDateTime(_deadline ?? DateTime.now());
    if (picked != null) setState(() => _deadline = picked);
  }

  Future<void> _save() async {
    // 입력값 확인
    String? error;
    if (_opponentCtrl.text.trim().isEmpty) {
      error = '상대팀을 입력하세요';
    } else if (_gameDate == null) {
      error = '경기 날짜를 선택하세요';
    } else if (_deadline!.isAfter(_gameDate!)) {
      error = '투표 마감은 경기 시작 전이어야 해요';
    }
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }

    setState(() => _saving = true);
    try {
      if (_isEdit) {
        await Api.updateGame(widget.game!['id'], _opponentCtrl.text.trim(),
            _gameDate!, _placeCtrl.text.trim(), _deadline!);
      } else {
        await Api.createGame(widget.teamId, _opponentCtrl.text.trim(), _gameDate!,
            _placeCtrl.text.trim(), _deadline!);
      }
      if (mounted) Navigator.pop(context, true);   // true = 등록됨
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    String fmt(DateTime? d) => d == null ? '선택하세요' : formatDate(d.toIso8601String());

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? '경기 수정' : '경기 등록')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _opponentCtrl,
            decoration: const InputDecoration(
                labelText: '상대팀', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _placeCtrl,
            decoration: const InputDecoration(
                labelText: '경기장', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          ListTile(
            shape: RoundedRectangleBorder(
                side: const BorderSide(color: Colors.grey),
                borderRadius: BorderRadius.circular(4)),
            leading: const Icon(Icons.event),
            title: const Text('경기 날짜·시간'),
            subtitle: Text(fmt(_gameDate)),
            onTap: _pickGameDate,
          ),
          const SizedBox(height: 12),
          ListTile(
            shape: RoundedRectangleBorder(
                side: const BorderSide(color: Colors.grey),
                borderRadius: BorderRadius.circular(4)),
            leading: const Icon(Icons.timer),
            title: const Text('투표 마감'),
            subtitle: Text(fmt(_deadline)),
            enabled: _gameDate != null,
            onTap: _pickDeadline,
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? '저장 중...' : (_isEdit ? '수정하기' : '등록하기')),
          ),
        ],
      ),
    );
  }
}