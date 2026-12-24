import 'dart:async';

import 'package:bm_api/bm_api.dart';
import 'package:bm_core/bm_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A push message as the app uses it: the text the server sent and the
/// values that say what it is about.
class PushMessage {
  const PushMessage({this.title = '', this.body = '', this.data = const {}});

  final String title;
  final String body;
  final Map<String, String> data;
}

/// Where push messages come from: Firebase Cloud Messaging in the app
/// (firebase.dart). Everything else is written against this interface, so it
/// is tested without Firebase.
abstract interface class PushSource {
  /// Asks the user to allow notifications (Android 13 and newer show a
  /// system dialog once). True when they are allowed.
  Future<bool> requestPermission();

  /// Registers this install of the app for push. The answer arrives on
  /// [registered].
  Future<void> register();

  /// The address messages for this install are sent to (its Firebase
  /// Installation ID): after [register], and again whenever Google replaces
  /// it.
  Stream<String> get registered;

  /// Messages that arrive while the app is open. Android shows no
  /// notification for these itself.
  Stream<PushMessage> get received;

  /// Messages the user tapped while the app was in the background.
  Stream<PushMessage> get opened;

  /// The message whose tap started the app, if one did.
  Future<PushMessage?> launchedBy();
}

/// Null in a build without a push source: nothing is asked or registered.
final pushSourceProvider = Provider<PushSource?>((ref) => null);

/// The tab screens. A tapped message switches to a tab and opens any other
/// screen over the one the user is on.
const Set<String> pushTabs = {
  BmRoutes.home,
  BmRoutes.favourites,
  BmRoutes.tagged,
  BmRoutes.dashboard,
  BmRoutes.myListings,
  BmRoutes.leads,
  BmRoutes.account,
};

/// The screen a tapped message opens for a user of [role], or null when the
/// message is about no screen (the app then opens where it was). The server
/// names the notification type in `type` and the records it is about beside
/// it (the backend's notify.PushArgs). Who may open the screen is decided by
/// the router as for any other address.
String? pushLocation(Map<String, String> data, UserRole role) {
  String? id(String key) {
    final value = data[key] ?? '';
    return value.isEmpty ? null : value;
  }

  final listing = id('listingId');
  switch (data['type']) {
    case 'leads':
      final lead = id('leadId');
      return lead == null ? BmRoutes.leads : BmRoutes.lead(lead);
    case 'savedSearch':
      return listing == null ? BmRoutes.savedSearches : BmRoutes.listing(listing);
    case 'listingStatus' || 'availability':
      return BmRoutes.myListings;
    case 'reviews':
      return BmRoutes.reviews;
    case 'support':
      final ticket = id('ticketId');
      return ticket == null ? null : BmRoutes.ticket(ticket);
    case 'plan':
      return BmRoutes.subscription(role == UserRole.tenant ? PlanAudience.tenant : PlanAudience.publisher);
    case 'refunds':
      return BmRoutes.invoices;
  }
  // Identity verification is on the account screen.
  return data['screen'] == 'kyc' ? BmRoutes.account : null;
}

/// Keeps this phone registered for push while someone is signed in, and
/// passes on the messages that arrive and the ones the user taps (NOTIF-01).
///
/// The server keeps one address per signed-in session and forgets it when
/// the session ends, so the address is sent again at every sign-in and every
/// start with a session. The last address is kept on the phone ([saved],
/// [save]) for a start on which Google does not report it again.
class PushCoordinator {
  PushCoordinator({
    required PushSource source,
    required Future<void> Function(String address) register,
    required void Function(PushMessage message) onReceived,
    required void Function(PushMessage message, {required bool launch}) onOpened,
    required void Function(String address) save,
    String? saved,
  }) : _source = source,
       _register = register,
       _onReceived = onReceived,
       _onOpened = onOpened,
       _save = save,
       _address = saved;

  final PushSource _source;
  final Future<void> Function(String address) _register;
  final void Function(PushMessage message) _onReceived;
  final void Function(PushMessage message, {required bool launch}) _onOpened;
  final void Function(String address) _save;
  final List<StreamSubscription<Object>> _subscriptions = [];
  bool _signedIn = false;

  /// This install's address, as last reported.
  String? _address;

  /// The address the server holds for the current session.
  String? _sent;

  void start() {
    _subscriptions
      ..add(_source.registered.listen(_registered))
      ..add(_source.received.listen(_onReceived))
      ..add(_source.opened.listen((message) => _onOpened(message, launch: false)));
    unawaited(_launch());
  }

  Future<void> _launch() async {
    try {
      final message = await _source.launchedBy();
      if (message != null) _onOpened(message, launch: true);
    } on Exception catch (e, stack) {
      reportError(e, stack);
    }
  }

  void _registered(String address) {
    if (address.isEmpty) return;
    if (address != _address) {
      _address = address;
      _save(address);
    }
    unawaited(_send());
  }

  /// A user is signed in: at sign-in, and at start with a kept session.
  Future<void> signedIn() async {
    _signedIn = true;
    _sent = null;
    try {
      // The address is registered whatever the answer: the user can allow
      // notifications later in the phone's settings.
      await _source.requestPermission();
      await _send();
      await _source.register();
    } on Exception catch (e, stack) {
      // Google Play services is missing or out of date on this phone.
      reportError(e, stack);
    }
  }

  /// Nobody is signed in. The server has already forgotten the address.
  void signedOut() {
    _signedIn = false;
    _sent = null;
  }

  Future<void> _send() async {
    final address = _address;
    if (!_signedIn || address == null || address == _sent) return;
    try {
      await _register(address);
      _sent = address;
    } on ApiException {
      // Offline or refused: the next start or the next report sends it again.
    }
  }

  void dispose() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _subscriptions.clear();
  }
}
