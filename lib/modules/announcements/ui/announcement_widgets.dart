import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:minlife_mobile/app/api/api_client.dart';
import 'package:minlife_mobile/app/ui/base_page.dart';
import 'package:minlife_mobile/app/ui/theme.dart';
import 'package:minlife_mobile/modules/announcements/models/announcement.dart';

const announcementMuted = Color(0xFF626A78);

class AnnouncementScaffold extends StatelessWidget {
  const AnnouncementScaffold({
    super.key,
    required this.child,
    this.form = false,
  });

  final Widget child;
  final bool form;

  @override
  Widget build(BuildContext context) => BasePage(
    appBar: BaseAppBar(
      menuIcon: SvgPicture.asset('assets/announcements/menu.svg'),
    ),
    body: ColoredBox(
      color: form ? AppColors.paperDim : AppColors.paper,
      child: SizedBox.expand(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: form ? 680 : 760),
            child: child,
          ),
        ),
      ),
    ),
  );
}

class AnnouncementHeading extends StatelessWidget {
  const AnnouncementHeading({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Announcements',
          style: text.displayMedium?.copyWith(
            fontSize: 26,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Community updates',
          style: text.bodyLarge?.copyWith(color: announcementMuted),
        ),
      ],
    );
  }
}

class AnnouncementCard extends StatelessWidget {
  const AnnouncementCard({
    super.key,
    required this.announcement,
    required this.onToggle,
    this.details,
  });

  final Announcement announcement;
  final VoidCallback onToggle;
  final Widget? details;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final expanded = details != null;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      elevation: 2,
      shadowColor: const Color(0x22000000),
      color: expanded ? const Color(0xFFEDF4EA) : AppColors.paper,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: expanded ? const Color(0xFFC8DCC5) : const Color(0xFFE4E7EB),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onToggle,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 100),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 19,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            announcement.title,
                            style: text.headlineMedium,
                            maxLines: expanded ? null : 2,
                            overflow: expanded ? null : TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            announcement.displayDate,
                            style: text.bodyMedium?.copyWith(
                              color: announcementMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      expanded ? Icons.keyboard_arrow_up : Icons.chevron_right,
                      color: AppColors.secondary,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (details case final body?)
            Padding(
              padding: const EdgeInsets.fromLTRB(19, 0, 19, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Divider(color: Color(0xFFD7E4D4)),
                  const SizedBox(height: 12),
                  body,
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: onToggle,
                    icon: const Icon(Icons.arrow_upward, size: 16),
                    label: const Text('Show less'),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class AnnouncementError extends StatelessWidget {
  const AnnouncementError(this.error, {super.key, required this.onRetry});

  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 24),
    child: Column(
      children: [
        Text(announcementErrorMessage(error), textAlign: TextAlign.center),
        TextButton(onPressed: onRetry, child: const Text('Try again')),
      ],
    ),
  );
}

String announcementErrorMessage(Object? error) => switch (error) {
  ApiException(statusCode: 404) =>
    'This announcement or page is no longer available.',
  ApiException(:final message) => message,
  _ => 'Could not load announcements. Please try again.',
};
