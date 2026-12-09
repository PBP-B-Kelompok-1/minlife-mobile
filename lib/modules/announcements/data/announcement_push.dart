import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:minlife_mobile/modules/announcements/data/announcements_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Registers this Android installation with the same DRF API as the website.
class AnnouncementPush {
  AnnouncementPush._(this._messaging);

  static AnnouncementPush? instance;
  static const _subscriptionKey = 'announcements.fcm.subscription';
  static const _registrationTimeout = Duration(seconds: 20);
  static final _uuid = RegExp(
    r'^[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}$',
    caseSensitive: false,
  );

  final FirebaseMessaging _messaging;
  final _preferences = SharedPreferencesAsync();

  static Future<AnnouncementPush?> initialize() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
    try {
      await Firebase.initializeApp();
      return instance = AnnouncementPush._(FirebaseMessaging.instance);
    } on FirebaseException catch (error) {
      // The app can still browse and manage announcements without Firebase.
      debugPrint('Announcement push unavailable (${error.code}).');
      return null;
    } on PlatformException catch (error) {
      debugPrint('Android Firebase configuration unavailable (${error.code}).');
      return null;
    }
  }

  Future<void> listen({
    required void Function(String id) onOpen,
    required void Function(String id, String title) onForeground,
  }) async {
    void open(RemoteMessage message) {
      final id = _announcementId(message);
      if (id != null) onOpen(id);
    }

    FirebaseMessaging.onMessageOpenedApp.listen(open);
    FirebaseMessaging.onMessage.listen((message) {
      final id = _announcementId(message);
      if (id != null) {
        onForeground(id, message.notification?.title ?? 'New announcement');
      }
    });
    final initial = await _messaging.getInitialMessage();
    if (initial != null) open(initial);
  }

  static String? _announcementId(RemoteMessage message) {
    final id = message.data['announcement_id'];
    return id is String && _uuid.hasMatch(id) ? id : null;
  }

  Future<bool> isSubscribed(
    AnnouncementsRepository repository,
    String accountId,
  ) async => await _savedInstallation(repository, accountId) != null;

  Future<void> enable(
    AnnouncementsRepository repository,
    String accountId,
  ) async {
    final settings = await _messaging.requestPermission();
    if (settings.authorizationStatus != AuthorizationStatus.authorized &&
        settings.authorizationStatus != AuthorizationStatus.provisional) {
      throw const AnnouncementPushException(
        'Allow notifications in Android settings, then try again.',
      );
    }

    final oldInstallation = await _savedInstallation(repository, accountId);
    final installation = await _register();
    await repository.subscribe(installation);
    await _preferences.setStringList(_subscriptionKey, [
      repository.origin,
      accountId,
      installation,
    ]);
    if (oldInstallation != null && oldInstallation != installation) {
      await repository.unsubscribe(oldInstallation);
    }
  }

  Future<void> disable(
    AnnouncementsRepository repository,
    String accountId,
  ) async {
    final installation = await _savedInstallation(repository, accountId);
    if (installation == null) return;
    await repository.unsubscribe(installation);
    await _preferences.remove(_subscriptionKey);
    try {
      await _messaging.unregister().timeout(_registrationTimeout);
    } on Exception {
      // Django has already removed this device from announcement recipients.
      debugPrint('FCM could not unregister this device after unsubscribing.');
    }
  }

  Future<String?> _savedInstallation(
    AnnouncementsRepository repository,
    String accountId,
  ) async {
    final saved = await _preferences.getStringList(_subscriptionKey);
    if (saved == null ||
        saved.length != 3 ||
        saved[0] != repository.origin ||
        saved[1] != accountId) {
      return null;
    }
    return saved[2];
  }

  Future<String> _register() async {
    final registered = Completer<String>();
    final subscription = _messaging.onRegistered.listen(
      (id) {
        if (!registered.isCompleted) registered.complete(id);
      },
      onError: (Object error, StackTrace trace) {
        if (!registered.isCompleted) registered.completeError(error, trace);
      },
    );
    try {
      final results = await Future.wait<Object?>([
        registered.future,
        _messaging.register().then((_) => null),
      ], eagerError: true).timeout(_registrationTimeout);
      return results.first as String;
    } finally {
      await subscription.cancel();
    }
  }
}

class AnnouncementPushException implements Exception {
  const AnnouncementPushException(this.message);

  final String message;
}
