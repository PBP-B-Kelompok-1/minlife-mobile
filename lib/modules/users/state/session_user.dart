import 'package:flutter/foundation.dart';

/// Who is logged in right now. Other modules (e.g. weekly challenge) can read
/// this to check `isLoggedIn` or `isModerator`:
///
///   final session = `context.watch<SessionUser>()`;
class SessionUser extends ChangeNotifier {
  String? id;
  String? username;
  String? avatarUrl;
  bool isModerator = false;

  bool get isLoggedIn => id != null;

  void setUser({
    required String id,
    required String username,
    required bool isModerator,
    String? avatarUrl,
  }) {
    this.id = id;
    this.username = username;
    this.avatarUrl = avatarUrl;
    this.isModerator = isModerator;
    notifyListeners();
  }

  void setAvatarUrl(String avatarUrl) {
    this.avatarUrl = avatarUrl;
    notifyListeners();
  }

  void clear() {
    id = null;
    username = null;
    avatarUrl = null;
    isModerator = false;
    notifyListeners();
  }
}