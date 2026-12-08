import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart' as flutter_html;
import 'package:flutter_quill/flutter_quill.dart';
import 'package:vsc_quill_delta_to_html/vsc_quill_delta_to_html.dart';

class RichContent extends StatelessWidget {
  const RichContent({super.key, required this.html});

  final String html;

  @override
  Widget build(BuildContext context) => flutter_html.Html(
    data: html,
    style: {
      'body': flutter_html.Style(
        margin: flutter_html.Margins.zero,
        padding: flutter_html.HtmlPaddings.zero,
        color: Theme.of(context).textTheme.bodyMedium?.color,
      ),
    },
  );
}

String quillDocumentToHtml(Document document) =>
    QuillDeltaToHtmlConverter(document.toDelta().toJson()).convert();
