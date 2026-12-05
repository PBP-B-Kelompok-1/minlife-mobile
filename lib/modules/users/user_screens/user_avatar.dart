import 'package:flutter/material.dart';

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
      return CircleAvatar(radius: radius, child: Text(letter));
    }
    return CircleAvatar(
      radius: radius,
      backgroundImage: NetworkImage(url),
      onBackgroundImageError: (_, _) {},
    );
  }
}