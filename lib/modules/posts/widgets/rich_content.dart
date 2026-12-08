import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart' as flutter_html;
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_quill_delta_from_html/flutter_quill_delta_from_html.dart';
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

Document quillDocumentFromHtml(String html) =>
    Document.fromJson(HtmlToDelta().convert(html).toJson());

String quillDocumentToHtml(Document document) => QuillDeltaToHtmlConverter(
  document.toDelta().toJson(),
  ConverterOptions(
    converterOptions: OpConverterOptions(
      customTag: (format, op) =>
          format == 'header' && op.attributes.header == 1 ? 'h2' : null,
    ),
  ),
).convert();
