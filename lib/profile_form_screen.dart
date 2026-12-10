import 'package:flutter/material.dart';
import 'api.dart';
import 'home_screen.dart';
import 'session.dart';
/// team이 없으면 "새 팀 만들기", 있으면 "그 팀에 가입하기"
class ProfileFormScreen extends StatefulWidget {
  final Map<String, dynamic>? team;
  const ProfileFormScreen({super.key, this.team});

  @override
  State<ProfileFormScreen> createState() => _ProfileFormScreenState();
}

class _ProfileFormScreenState extends State<ProfileFormScreen> {
  final _teamNameCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _numberCtrl = TextEditingController();
  final _positionCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  bool _saving = false;

  bool get _isCreate => widget.team == null;

  void _toast(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _submit() async {
    if (_isCreate && _teamNameCtrl.text.trim().isEmpty) return _toast('팀 이름을 입력하세요');
    if (_nameCtrl.text.trim().isEmpty) return _toast('이름을 입력하세요');
    final pin = _pinCtrl.text.trim();
    if (!RegExp(r'^\d{4}$').hasMatch(pin)) return _toast('PIN은 숫자 4자리예요');

    final name = _nameCtrl.text.trim();
    final number = int.tryParse(_numberCtrl.text.trim());
    final position = _positionCtrl.text.trim();

    setState(() => _saving = true);
    try {
      Map<String, dynamic> team;
      Map<String, dynamic> member;

      if (_isCreate) {
        final result = await Api.createTeam(
            _teamNameCtrl.text.trim(), name, number, position, pin);
        team = result['team'];
        member = result['manager'];
      } else {
        team = widget.team!;
        member = await Api.joinTeam(team['inviteCode'], name, number, position, pin);
      }

      // 가입하자마자 로그인해서 출입증 저장
      final login = await Api.login(member['id'], pin);
      await Session.save(team, login['member'], login['token']);

      if (!mounted) return;
      if (_isCreate) await showInviteCodeDialog(context, team['inviteCode']);
      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => HomeScreen(team: team, member: login['member'])),
            (_) => false,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      _toast(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Widget _field(TextEditingController c, String label,
      {bool number = false, bool secret = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        obscureText: secret,
        maxLength: secret ? 4 : null,
        keyboardType: number ? TextInputType.number : TextInputType.text,
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isCreate ? '새 팀 만들기' : '${widget.team!['name']} 가입'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_isCreate) ...[
            _field(_teamNameCtrl, '팀 이름'),
            const Divider(height: 32),
            const Text('내 정보 (팀을 만든 사람은 총무가 돼요)'),
            const SizedBox(height: 12),
          ],
          _field(_nameCtrl, '이름'),
          _field(_numberCtrl, '등번호', number: true),
          _field(_positionCtrl, '포지션 (예: 투수, 내야수)'),
          _field(_pinCtrl, 'PIN (숫자 4자리, 로그인할 때 써요)', number: true, secret: true),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _saving ? null : _submit,
            child: Text(_saving ? '처리 중...' : (_isCreate ? '팀 만들기' : '가입하기')),
          ),
        ],
      ),
    );
  }
}