List<Map<String, dynamic>> htmlToDelta(String html) {
  final ops = <Map<String, dynamic>>[];
  final lists = <String>[];
  final inline = <String, int>{'bold': 0, 'italic': 0, 'underline': 0};
  const names = {
    'b': 'bold', 'strong': 'bold', 'i': 'italic', 'em': 'italic',
    'u': 'underline',
  };
  var quote = 0;
  var hasText = false;

  void endLine() {
    ops.add({
      'insert': '\n',
      if (quote > 0)
        'attributes': {'blockquote': true}
      else if (lists.isNotEmpty)
        'attributes': {'list': lists.last},
    });
    hasText = false;
  }

  for (final match in RegExp(r'<[^>]*>|[^<]+').allMatches(html)) {
    final token = match.group(0)!;
    if (!token.startsWith('<')) {
      final text = token
          .replaceAll('\n', '')
          .replaceAll('&nbsp;', ' ')
          .replaceAll('&lt;', '<')
          .replaceAll('&gt;', '>')
          .replaceAll('&quot;', '"')
          .replaceAll('&#39;', "'")
          .replaceAll('&amp;', '&');
      if (text.isEmpty) continue;
      final active = {
        for (final e in inline.entries)
          if (e.value > 0) e.key: true,
      };
      ops.add({'insert': text, if (active.isNotEmpty) 'attributes': active});
      hasText = true;
      continue;
    }

    final tag = RegExp(r'^</?([a-zA-Z]+)').firstMatch(token)?.group(1);
    if (tag == null) continue;
    final closing = token.startsWith('</');
    final step = closing ? -1 : 1;

    if (tag == 'br') {
      endLine();
    } else if (names.containsKey(tag)) {
      inline[names[tag]!] = inline[names[tag]!]! + step;
    } else {
      if (hasText) endLine();
      if (tag == 'blockquote') quote += step;
      if (tag == 'ul' || tag == 'ol') {
        if (!closing) {
          lists.add(tag == 'ul' ? 'bullet' : 'ordered');
        } else if (lists.isNotEmpty) {
          lists.removeLast();
        }
      }
    }
  }

  if (hasText || ops.isEmpty) endLine();
  return ops;
}