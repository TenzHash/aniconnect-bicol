import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'repository.dart';

/// Push notifications are optional: if Firebase is not configured (no google-services.json),
/// init() fails quietly and the app still works with in-app alerts only.
class PushService {
  static bool _ready = false;
  static String? _token;
  static StreamSubscription<String>? _refreshSub;

  static Future<void> init() async {
    try {
      await Firebase.initializeApp();
      _ready = true;
    } catch (_) {
      _ready = false;
    }
  }

  /// Call after sign-in. Saves this device's token against the signed-in account.
  static Future<void> register(Repository repo) async {
    if (!_ready) return;
    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission();
      _token = await messaging.getToken();
      if (_token != null) await repo.saveDeviceToken(_token!);
      _refreshSub ??= messaging.onTokenRefresh.listen((t) {
        _token = t;
        repo.saveDeviceToken(t).catchError((_) {});
      });
    } catch (_) {}
  }

  /// Call before sign-out so the next user of this phone doesn't get this account's alerts.
  static Future<void> unregister(Repository repo) async {
    final t = _token;
    if (!_ready || t == null) return;
    try {
      await repo.removeDeviceToken(t);
    } catch (_) {}
  }
}
