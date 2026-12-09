import 'package:flutter/material.dart';
import 'package:minlife_mobile/app/ui/theme.dart';

/// Profile picture, or the first letter of the username when there is none.
class UserAvatar extends StatelessWidget {
  final String url;
  final String username;
  final double radius;

  const UserAvatar({
    super.key,
    required this.url,
    required this.username,
    this.radius = 20,
  });

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) {
      final letter = username.isEmpty ? '?' : username[0].toUpperCase();
      return CircleAvatar(
        radius: radius,
        backgroundColor: AppColors.paperDim,
        child: Text(
          letter,
          style: const TextStyle(
            color: AppColors.accent,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.paperDim,
      backgroundImage: NetworkImage(url),
      onBackgroundImageError: (_, _) {},
    );
  }
}
