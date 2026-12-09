import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:minlife_mobile/app/api/api_client.dart' show ApiClient;
import 'package:minlife_mobile/app/ui/base_page.dart';
import 'package:minlife_mobile/modules/journal/data/journal_api.dart';
import 'package:minlife_mobile/modules/journal/models/journal_entry.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';
import 'package:provider/provider.dart';

const navy = Color(0xFF25243A);
const accent = Color(0xFF6C7AF5);
const tint = Color(0xFFEEF0FF);
const soft = Color(0xFFF7F7FB);
const gray = Color(0xFF6B6A7C);
const line = Color(0xFFE8E8F1);

const _months = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];
const _days = [
  'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu',
];

String apiDate(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

String dayLabel(DateTime d) =>
    '${_days[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]}';

class JournalPage extends StatefulWidget {
  const JournalPage({super.key});

  @override
  State<JournalPage> createState() => _JournalPageState();
}

class _JournalPageState extends State<JournalPage> {
  DateTime _selected = DateUtils.dateOnly(DateTime.now());
  late Future<List<JournalEntry>> _entries;

  @override
  void initState() {
    super.initState();
    _entries = _load();
  }

  Future<List<JournalEntry>> _load() => JournalApi(
    context.read<CookieRequest>(),
    context.read<ApiClient>(),
  ).getMonth(_selected.year, _selected.month);

  void _select(DateTime date) {
    final newMonth =
        date.month != _selected.month || date.year != _selected.year;
    setState(() {
      _selected = date;
      if (newMonth) _entries = _load();
    });
  }

  void _reload() {
    setState(() {
      _entries = _load();
    });
  }

  Future<void> _openEditor() async {
    await context.push('/journal/${apiDate(_selected)}/edit');
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return BasePage(
      body: ColoredBox(
        color: Colors.white,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('my journal', style: Theme.of(context).textTheme.displayLarge),
            const SizedBox(height: 4),
            const Text(
              'Satu catatan untuk setiap hari. Ketuk tanggal untuk menulis '
              'atau membaca entry-mu.',
              style: TextStyle(color: gray),
            ),
            const SizedBox(height: 16),
            FutureBuilder<List<JournalEntry>>(
              future: _entries,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Column(
                    children: [
                      Text('${snapshot.error}'),
                      FilledButton(
                        onPressed: () => context.pushNamed('login'),
                        child: const Text('Login'),
                      ),
                      TextButton(
                        onPressed: _reload,
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  );
                }
                final entries = {for (final e in snapshot.data!) e.date: e};
                return Column(
                  children: [
                    _box(_calendar(entries)),
                    const SizedBox(height: 16),
                    _box(_preview(entries[apiDate(_selected)])),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _box(Widget child) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: line),
      boxShadow: const [
        BoxShadow(
          color: Color(0x1425243A),
          blurRadius: 24,
          offset: Offset(0, 8),
        ),
      ],
    ),
    child: child,
  );

  Widget _arrow(IconData icon, int step) => IconButton.outlined(
    style: IconButton.styleFrom(side: const BorderSide(color: line)),
    onPressed: () =>
        _select(DateTime(_selected.year, _selected.month + step)),
    icon: Icon(icon, color: navy),
  );

  Widget _calendar(Map<String, JournalEntry> entries) {
    final first = DateTime(_selected.year, _selected.month);
    final daysInMonth = DateUtils.getDaysInMonth(first.year, first.month);
    final cells = ((first.weekday - 1 + daysInMonth) / 7).ceil() * 7;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${_months[first.month - 1]} ${first.year}',
                style: Theme.of(context).textTheme.displaySmall,
              ),
            ),
            _arrow(Icons.chevron_left, -1),
            const SizedBox(width: 8),
            _arrow(Icons.chevron_right, 1),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            for (final name in _days)
              Expanded(
                child: Center(
                  child: Text(
                    name.substring(0, 3),
                    style: const TextStyle(color: gray, fontSize: 12),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 6,
          crossAxisSpacing: 6,
          children: [
            for (var i = 0; i < cells; i++)
              _day(
                DateTime(first.year, first.month, i - first.weekday + 2),
                entries,
              ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 16,
          children: [
            _legend('ada entry', accent, BoxShape.circle),
            _legend('hari ini', Colors.white, BoxShape.rectangle, accent),
            _legend('dipilih', navy, BoxShape.rectangle),
          ],
        ),
      ],
    );
  }

  Widget _day(DateTime date, Map<String, JournalEntry> entries) {
    final inMonth = date.month == _selected.month;
    final selected = DateUtils.isSameDay(date, _selected);
    final today = DateUtils.isSameDay(date, DateTime.now());
    final hasEntry = entries.containsKey(apiDate(date));

    var background = hasEntry ? tint : soft;
    if (!inMonth) background = Colors.transparent;
    if (today) background = Colors.white;
    if (selected) background = navy;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => _select(date),
      child: Container(
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(12),
          border: today && !selected
              ? Border.all(color: accent, width: 2)
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${date.day}',
              style: TextStyle(
                color: selected
                    ? Colors.white
                    : (inMonth ? navy : const Color(0xFFBDBCCD)),
              ),
            ),
            if (hasEntry)
              Icon(
                Icons.circle,
                size: 5,
                color: selected ? Colors.white : accent,
              ),
          ],
        ),
      ),
    );
  }

  Widget _legend(String label, Color color, BoxShape shape, [Color? border]) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: shape,
            border: border == null ? null : Border.all(color: border, width: 2),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(color: gray, fontSize: 12)),
      ],
    );
  }

  Widget _preview(JournalEntry? entry) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                dayLabel(_selected),
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
            if (entry != null)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: navy,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  entry.isPublic ? 'Public' : 'Private',
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          entry?.snippet ?? 'Belum ada entry di tanggal ini.',
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: _openEditor,
          child: Text(entry == null ? 'Tulis entry' : 'Buka & edit entry'),
        ),
      ],
    );
  }
}