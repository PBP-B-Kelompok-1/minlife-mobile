import 'package:flutter/material.dart';
import 'package:minlife_mobile/app/ui/theme.dart';

/// Temporary toolbar shell for the rich-text editor integration.
/// TODO!
class RichTextToolbar extends StatelessWidget {
  const RichTextToolbar({super.key});

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: AppColors.paperDim,
      borderRadius: BorderRadius.circular(AppTheme.radius),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Bold',
          onPressed: () {},
          icon: const Icon(Icons.format_bold_rounded),
        ),
        IconButton(
          tooltip: 'Italic',
          onPressed: () {},
          icon: const Icon(Icons.format_italic_rounded),
        ),
        IconButton(
          tooltip: 'Bullet list',
          onPressed: () {},
          icon: const Icon(Icons.format_list_bulleted_rounded),
        ),
        IconButton(
          tooltip: 'Insert link',
          onPressed: () {},
          icon: const Icon(Icons.link_rounded),
        ),
      ],
    ),
  );
}
