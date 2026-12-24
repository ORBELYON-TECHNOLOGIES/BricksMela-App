import 'package:bm_core/bm_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'push.dart';

/// Starts Firebase with the project named in android/app/google-services.json
/// and switches on App Check. False when this build has no Firebase project:
/// the server would refuse its sign-in codes and payments (AUTH-10), so the
/// app says that it is not configured instead of starting.
///
/// A release build proves itself with Play Integrity. A debug build uses
/// Firebase's debug provider, whose token is registered by hand in the
/// Firebase console, so a development phone never needs a Play install.
Future<bool> startFirebase() async {
  try {
    await Firebase.initializeApp();
    await FirebaseAppCheck.instance.activate(
      providerAndroid: kReleaseMode ? const AndroidPlayIntegrityProvider() : const AndroidDebugProvider(),
    );
    return true;
  } on Exception catch (e, stack) {
    reportError(e, stack);
    return false;
  }
}

/// The App Check token sent with sensitive requests: proof from Google that
/// this is the genuine app on a genuine device. Null when the device cannot
/// produce one; the API client then refuses the request itself.
Future<String?> appCheckToken() async {
  try {
    return await FirebaseAppCheck.instance.getToken();
  } on Exception {
    return null;
  }
}

/// Push messages from Firebase Cloud Messaging, addressed by the Firebase
/// Installation ID of this install (the manifest switches that on with
/// firebase_messaging_installation_id_enabled). A message that arrives while
/// the app is closed or in the background is shown by Android itself, from
/// the title and body the server sent; nothing of the app runs for it.
class FirebasePush implements PushSource {
  const FirebasePush();

  FirebaseMessaging get _messaging => FirebaseMessaging.instance;

  @override
  Future<bool> requestPermission() async {
    final settings = await _messaging.requestPermission();
    return settings.authorizationStatus == AuthorizationStatus.authorized;
  }

  @override
  Future<void> register() => _messaging.register();

  @override
  Stream<String> get registered => _messaging.onRegistered;

  @override
  Stream<PushMessage> get received => FirebaseMessaging.onMessage.map(_message);

  @override
  Stream<PushMessage> get opened => FirebaseMessaging.onMessageOpenedApp.map(_message);

  @override
  Future<PushMessage?> launchedBy() async {
    final message = await _messaging.getInitialMessage();
    return message == null ? null : _message(message);
  }

  static PushMessage _message(RemoteMessage message) => PushMessage(
    title: message.notification?.title ?? '',
    body: message.notification?.body ?? '',
    data: {for (final entry in message.data.entries) entry.key: '${entry.value}'},
  );
}
