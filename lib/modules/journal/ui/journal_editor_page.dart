import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:go_router/go_router.dart';
import 'package:minlife_mobile/app/api/api_client.dart' show ApiClient;
import 'package:minlife_mobile/app/ui/base_page.dart';
import 'package:minlife_mobile/modules/journal/data/journal_api.dart';
import 'package:minlife_mobile/modules/journal/ui/html_to_delta.dart';
import 'package:minlife_mobile/modules/journal/ui/journal_page.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';
import 'package:vsc_quill_delta_to_html/vsc_quill_delta_to_html.dart';

class JournalEditorPage extends StatefulWidget {
  const JournalEditorPage({super.key, required this.date});

  final String date; // YYYY-MM-DD

  @override
  State<JournalEditorPage> createState() => _JournalEditorPageState();
}

class _JournalEditorPageState extends State<JournalEditorPage> {
  final _controller = QuillController.basic();
  late final JournalApi _api;
  bool _loading = true;
  bool _busy = false;
  bool _exists = false;
  bool _isPublic = false;
  String _updated = '';
  String? _error;

  @override
  void initState() {
    super.initState();
    _api = JournalApi(context.read<CookieRequest>(), context.read<ApiClient>());
    _load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final entry = await _api.getEntry(widget.date);
      if (!mounted) return;
      setState(() {
        _controller.document = Document.fromJson(htmlToDelta(entry.content));
        _exists = entry.exists;
        _isPublic = entry.isPublic;
        _updated = entry.updated;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  void _back() {
    context.canPop() ? context.pop() : context.goNamed('journal');
  }

  Future<void> _run(Future<void> Function() action, String success) async {
    setState(() => _busy = true);
    try {
      await action();
      if (!mounted) return;
      _message(success);
      _back();
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      _message('$e');
    }
  }

  Future<void> _save() async {
    if (_controller.document.toPlainText().trim().isEmpty) {
      _message('Isi entry tidak boleh kosong.');
      return;
    }
    final html = QuillDeltaToHtmlConverter(
      _controller.document.toDelta().toJson(),
    ).convert();
    await _run(
      () => _api.saveEntry(
        widget.date,
        html,
        _isPublic ? 'public' : 'private',
      ),
      'Entry tersimpan',
    );
  }

  Future<void> _delete() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus entry ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    await _run(() => _api.deleteEntry(widget.date), 'Entry dihapus');
  }

  @override
  Widget build(BuildContext context) {
    return BasePage(
      body: ColoredBox(
        color: Colors.white,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error!),
                    TextButton(onPressed: _back, child: const Text('Kembali')),
                  ],
                ),
              )
            : _form(),
      ),
    );
  }

  Widget _form() {
    final date = DateTime.parse(widget.date);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            IconButton.outlined(
              onPressed: _back,
              style: IconButton.styleFrom(side: const BorderSide(color: line)),
              icon: const Icon(Icons.chevron_left, color: navy),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${dayLabel(date)} ${date.year}',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  Text(
                    _exists
                        ? 'Tersimpan · diperbarui $_updated'
                        : 'Belum tersimpan',
                    style: const TextStyle(color: gray, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        ListenableBuilder(
          listenable: _controller,
          builder: (context, _) => Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _tool('B', Attribute.bold),
              _tool('I', Attribute.italic),
              _tool('U', Attribute.underline),
              _tool('•', Attribute.ul),
              _tool('1.', Attribute.ol),
              _tool('”', Attribute.blockQuote),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          height: 320,
          decoration: BoxDecoration(
            color: soft,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: line),
          ),
          child: QuillEditor.basic(
            controller: _controller,
            config: const QuillEditorConfig(
              padding: EdgeInsets.all(16),
              placeholder: 'Tulis apa yang kamu rasakan hari ini...',
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text('Visibilitas'),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: soft,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Row(
            children: [_choice('Private', false), _choice('Public', true)],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          _isPublic
              ? 'Entry ini ditandai publik.'
              : 'Hanya kamu yang bisa melihat entry ini.',
          style: const TextStyle(color: gray, fontSize: 12),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            if (_exists) ...[
              OutlinedButton(
                onPressed: _busy ? null : _delete,
                style: OutlinedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFF5F6),
                  foregroundColor: const Color(0xFFC0475A),
                  side: const BorderSide(color: Color(0xFFF0C9CF)),
                ),
                child: const Text('Hapus'),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: FilledButton(
                onPressed: _busy ? null : _save,
                child: Text(_busy ? 'Menyimpan...' : 'Simpan'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _tool(String label, Attribute attribute) {
    final active =
        _controller.getSelectionStyle().attributes[attribute.key]?.value ==
        attribute.value;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => _controller.formatSelection(
        active ? Attribute.clone(attribute, null) : attribute,
      ),
      child: Container(
        width: 42,
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? navy : soft,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : navy,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _choice(String label, bool value) {
    final active = _isPublic == value;

    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(30),
        onTap: () => setState(() => _isPublic = value),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? navy : Colors.transparent,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Text(
            label,
            style: TextStyle(color: active ? Colors.white : gray),
          ),
        ),
      ),
    );
  }
}