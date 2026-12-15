import 'package:flutter/material.dart';
import 'api.dart';
import 'home_screen.dart';

String _err(Object e) => e.toString().replaceFirst('Exception: ', '');

// ---------- 공지 목록 탭 ----------
class NoticesTab extends StatefulWidget {
  final Map<String, dynamic> team;
  final Map<String, dynamic> member;
  const NoticesTab({super.key, required this.team, required this.member});

  @override
  State<NoticesTab> createState() => _NoticesTabState();
}

class _NoticesTabState extends State<NoticesTab> {
  late Future<List<dynamic>> _notices;

  bool get _isManager => widget.member['role'] == 'MANAGER';

  @override
  void initState() {
    super.initState();
    _notices = Api.getNotices(widget.team['id']);
  }

  void _reload() => setState(() => _notices = Api.getNotices(widget.team['id']));

  Future<void> _open(Widget screen) async {
    final changed =
    await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => screen));
    if (changed == true) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: _isManager
          ? FloatingActionButton.extended(
        onPressed: () => _open(NoticeEditScreen(teamId: widget.team['id'])),
        icon: const Icon(Icons.edit),
        label: const Text('공지 작성'),
      )
          : null,
      body: FutureBuilder<List<dynamic>>(
        future: _notices,
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text(_err(snapshot.error!)));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final notices = snapshot.data!;
          if (notices.isEmpty) return const Center(child: Text('등록된 공지가 없어요'));
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView.separated(
              itemCount: notices.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final n = notices[i];
                final pinned = n['pinned'] == true;
                return ListTile(
                  leading: Icon(pinned ? Icons.push_pin : Icons.campaign,
                      color: pinned ? Theme.of(context).colorScheme.primary : null),
                  title: Text(n['title'],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontWeight: pinned ? FontWeight.bold : null)),
                  subtitle: Text('${n['authorName']} · ${formatDate(n['createdAt'])}'),
                  onTap: () => _open(NoticeDetailScreen(
                      notice: n, member: widget.member, teamId: widget.team['id'])),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

// ---------- 공지 상세 ----------
class NoticeDetailScreen extends StatelessWidget {
  final Map<String, dynamic> notice;
  final Map<String, dynamic> member;
  final int teamId;
  const NoticeDetailScreen(
      {super.key, required this.notice, required this.member, required this.teamId});

  bool get _isManager => member['role'] == 'MANAGER';

  Future<void> _edit(BuildContext context) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => NoticeEditScreen(teamId: teamId, notice: notice)),
    );
    if (changed == true && context.mounted) Navigator.pop(context, true);
  }

  Future<void> _delete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('공지 삭제'),
        content: const Text('이 공지를 삭제할까요?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('취소')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('삭제')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await Api.deleteNotice(notice['id']);
      if (context.mounted) Navigator.pop(context, true);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_err(e))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final edited = notice['updatedAt'] != notice['createdAt'];
    return Scaffold(
      appBar: AppBar(
        title: const Text('공지'),
        actions: _isManager
            ? [
          IconButton(icon: const Icon(Icons.edit), onPressed: () => _edit(context)),
          IconButton(icon: const Icon(Icons.delete), onPressed: () => _delete(context)),
        ]
            : null,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (notice['pinned'] == true)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Row(children: [
                Icon(Icons.push_pin, size: 16),
                SizedBox(width: 4),
                Text('고정된 공지'),
              ]),
            ),
          Text(notice['title'], style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text('${notice['authorName']} · ${formatDate(notice['createdAt'])}${edited ? ' (수정됨)' : ''}',
              style: const TextStyle(color: Colors.grey)),
          const Divider(height: 32),
          SelectableText(notice['content'],
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.6)),
        ],
      ),
    );
  }
}

// ---------- 공지 작성·수정 ----------
class NoticeEditScreen extends StatefulWidget {
  final int teamId;
  final Map<String, dynamic>? notice;   // 있으면 수정
  const NoticeEditScreen({super.key, required this.teamId, this.notice});

  @override
  State<NoticeEditScreen> createState() => _NoticeEditScreenState();
}

class _NoticeEditScreenState extends State<NoticeEditScreen> {
  final _titleCtrl = TextEditingController();
  final _contentCtrl = TextEditingController();
  bool _pinned = false;
  bool _saving = false;

  bool get _isEdit => widget.notice != null;

  @override
  void initState() {
    super.initState();
    final n = widget.notice;
    if (n != null) {
      _titleCtrl.text = n['title'];
      _contentCtrl.text = n['content'];
      _pinned = n['pinned'] == true;
    }
  }

  Future<void> _save() async {
    final title = _titleCtrl.text.trim();
    final content = _contentCtrl.text.trim();
    if (title.isEmpty || content.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('제목과 내용을 입력하세요')));
      return;
    }
    setState(() => _saving = true);
    try {
      if (_isEdit) {
        await Api.updateNotice(widget.notice!['id'], title, content, _pinned);
      } else {
        await Api.createNotice(widget.teamId, title, content, _pinned);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_err(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? '공지 수정' : '공지 작성')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _titleCtrl,
            maxLength: 100,
            decoration: const InputDecoration(labelText: '제목', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _contentCtrl,
            minLines: 6,
            maxLines: 12,
            decoration: const InputDecoration(
                labelText: '내용', alignLabelWithHint: true, border: OutlineInputBorder()),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('상단에 고정'),
            value: _pinned,
            onChanged: (v) => setState(() => _pinned = v),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? '저장 중...' : (_isEdit ? '수정하기' : '등록하기')),
          ),
        ],
      ),
    );
  }
}