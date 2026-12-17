import 'package:flutter/material.dart';
import 'api.dart';

class FeesTab extends StatefulWidget {
  final Map<String, dynamic> team;
  final Map<String, dynamic> member;
  const FeesTab({super.key, required this.team, required this.member});

  @override
  State<FeesTab> createState() => _FeesTabState();
}

class _FeesTabState extends State<FeesTab> {
  List<dynamic> _fees = [];
  Map<String, dynamic>? _selectedFee;
  Map<String, dynamic>? _status;
  bool _loading = true;

  bool get _isManager => widget.member['role'] == 'MANAGER';

  @override
  void initState() {
    super.initState();
    _loadFees();
  }

  Future<void> _loadFees() async {
    final fees = await Api.getFees(widget.team['id']);
    setState(() {
      _fees = fees;
      _selectedFee = fees.isNotEmpty ? fees.first : null;   // 최신 월이 맨 앞
    });
    await _loadStatus();
  }

  Future<void> _loadStatus() async {
    if (_selectedFee == null) {
      setState(() => _loading = false);
      return;
    }
    final s = await Api.getFeeStatus(_selectedFee!['id']);
    setState(() {
      _status = s;
      _loading = false;
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
      await _loadStatus();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  Future<void> _remind() async {
    try {
      final count = await Api.remindUnpaid(_selectedFee!['id']);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$count명에게 납부 알림을 보냈어요')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  Future<void> _showCreateDialog() async {
    final monthCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('월 회비 등록'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: monthCtrl,
              decoration: const InputDecoration(labelText: '월 (예: 2027-01)'),
            ),
            TextField(
              controller: amountCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: '1인당 금액'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('취소')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('등록')),
        ],
      ),
    );
    if (ok != true) return;
    final amount = int.tryParse(amountCtrl.text.trim());
    if (amount == null) return;
    await _run(() => Api.createFee(widget.team['id'], monthCtrl.text.trim(), amount));
    await _loadFees();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());

    return Scaffold(
      floatingActionButton: _isManager
          ? FloatingActionButton.extended(
        onPressed: _showCreateDialog,
        icon: const Icon(Icons.add),
        label: const Text('회비 등록'),
      )
          : null,
      body: _selectedFee == null
          ? const Center(child: Text('등록된 회비가 없어요'))
          : _buildStatus(),
    );
  }

  Widget _buildStatus() {
    final s = _status!;
    final paid = s['paid'] as List;
    final unpaid = s['unpaid'] as List;
    final progress = s['expectedAmount'] == 0
        ? 0.0
        : s['collectedAmount'] / s['expectedAmount'];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 월 선택
        DropdownButton<int>(
          value: _selectedFee!['id'],
          items: _fees
              .map((f) => DropdownMenuItem<int>(
            value: f['id'],
            child: Text('${f['yearMonth']} (${won(f['amount'])})'),
          ))
              .toList(),
          onChanged: (id) {
            setState(() => _selectedFee = _fees.firstWhere((f) => f['id'] == id));
            _loadStatus();
          },
        ),
        const SizedBox(height: 12),
        // 요약 카드
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${won(s['collectedAmount'])} / ${won(s['expectedAmount'])}',
                    style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                LinearProgressIndicator(value: progress.toDouble()),
                const SizedBox(height: 8),
                Text('${s['paidCount']} / ${s['memberCount']}명 납부'),
              ],
            ),
          ),
        ),

        if (_isManager && unpaid.isNotEmpty) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _remind,
            icon: const Icon(Icons.notifications_active),
            label: Text('미납자 ${unpaid.length}명에게 납부 알림 보내기'),
          ),
        ],
        const SizedBox(height: 16),
        if (_isManager)
          const Text('이름을 누르면 납부 체크/취소돼요',
              style: TextStyle(color: Colors.grey)),
        ...unpaid.map((m) => _memberTile(m, false)),
        ...paid.map((m) => _memberTile(m, true)),
      ],
    );
  }

  Widget _memberTile(dynamic m, bool isPaid) {
    final feeId = _selectedFee!['id'];
    return ListTile(
      leading: Icon(
        isPaid ? Icons.check_circle : Icons.radio_button_unchecked,
        color: isPaid ? Colors.green : Colors.grey,
      ),
      title: Text(m['name']),
      trailing: Text(isPaid ? '납부' : '미납',
          style: TextStyle(color: isPaid ? Colors.green : Colors.red)),
      onTap: !_isManager
          ? null
          : () => _run(() => isPaid
          ? Api.cancelPayment(feeId, m['id'])
          : Api.pay(feeId, m['id'])),
    );
  }
}

// 150000 → "150,000원"
String won(dynamic n) {
  final s = n.toString();
  final buf = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
    buf.write(s[i]);
  }
  return '${buf}원';
}