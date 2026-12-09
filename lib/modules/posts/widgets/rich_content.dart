import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_quill_delta_from_html/flutter_quill_delta_from_html.dart';
import 'package:vsc_quill_delta_to_html/vsc_quill_delta_to_html.dart';

class RichContent extends StatelessWidget {
  const RichContent({super.key, required this.html});

  final String html;

  @override
  Widget build(BuildContext context) => 
    LayoutBuilder(
      builder: (context, constraints) => Html(
      data: html,
      shrinkWrap: true,
      style: {
        'body': Style(
          margin: Margins.zero,
          padding: HtmlPaddings.zero,
          color: Theme.of(context).textTheme.bodyMedium?.color,
        ),
        'figure': Style(
          width: Width(constraints.maxWidth, Unit.px),
        ),
        'img': Style(
          width: Width(constraints.maxWidth, Unit.px),
          // flutter_html problems:
          // - Width.auto() doesnt work (always resolves to 0)
          // - no radius style
          // verdict: ignore because this is wasting too much of my time
        ),
      },
    ),
  );
}

quill.Document quillDocumentFromHtml(String html) =>
    quill.Document.fromJson(HtmlToDelta().convert(html).toJson());

String quillDocumentToHtml(quill.Document document) => QuillDeltaToHtmlConverter(
  document.toDelta().toJson(),
  ConverterOptions(
    converterOptions: OpConverterOptions(
      customTag: (format, op) =>
          format == 'header' && op.attributes.header == 1 ? 'h2' : null,
    ),
  ),
).convert();
