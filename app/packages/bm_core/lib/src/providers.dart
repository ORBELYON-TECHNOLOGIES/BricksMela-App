import 'dart:async';

import 'package:bm_api/bm_api.dart';
import 'package:bm_design/bm_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The backend. Overridden once at start-up with the HTTP implementation.
final apiProvider = Provider<BricksMelaApi>((ref) => throw UnimplementedError('apiProvider must be overridden'));

/// Fires when the stored session can no longer be refreshed.
final sessionExpiredProvider = Provider<Stream<void>>((ref) => const Stream<void>.empty());

final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPreferencesProvider must be overridden'),
);

/// The signed-in user, or null for a guest. Every screen reads the user from
/// here, so sign-in, sign-out and account changes update the whole app at once
/// and no screen can show another account's data.
class SessionController extends AsyncNotifier<AppUser?> {
  @override
  Future<AppUser?> build() async {
    final sub = ref.watch(sessionExpiredProvider).listen((_) => state = const AsyncData(null));
    ref.onDispose(sub.cancel);
    return ref.watch(apiProvider).auth.restoreSession();
  }

  void setUser(AppUser? user) => state = AsyncData(user);

  Future<void> signOut({bool allDevices = false}) async {
    await ref.read(apiProvider).auth.signOut(allDevices: allDevices);
    state = const AsyncData(null);
  }
}

final sessionProvider = AsyncNotifierProvider<SessionController, AppUser?>(SessionController.new);

/// The current user, or null while loading or signed out.
final currentUserProvider = Provider<AppUser?>((ref) => ref.watch(sessionProvider).valueOrNull);

/// Feature switches and limits (GET /v1/config), refreshed on app start.
final configProvider = FutureProvider<AppConfig>((ref) => ref.watch(apiProvider).account.config());

/// Config for building UI; falls back to launch values until loaded.
final appConfigProvider = Provider<AppConfig>((ref) => ref.watch(configProvider).valueOrNull ?? const AppConfig());

final catalogProvider = FutureProvider<Catalog>((ref) => ref.watch(apiProvider).account.catalog());

/// The server's record of the user's plan. Recomputed when the user changes,
/// so one account's plan is never shown to another.
final entitlementProvider = FutureProvider.family<Entitlement?, PlanAudience>((ref, audience) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return null;
  return ref.watch(apiProvider).billing.entitlement(audience);
});

/// True only for a tenant whose plan is active. The server still checks the
/// plan on every request; this only decides what the UI offers.
final hasTenantPlanProvider = Provider<bool>(
  (ref) => ref.watch(entitlementProvider(PlanAudience.tenant)).valueOrNull?.isActive ?? false,
);

@immutable
class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.haptics = true,
    this.compactResults = false,
    this.introSeen = false,
  });

  /// Follows the phone by default (Light / Dark / System in Account).
  final ThemeMode themeMode;
  final bool haptics;

  /// Large photo cards or the compact list; the choice is remembered.
  final bool compactResults;
  final bool introSeen;

  AppSettings copyWith({ThemeMode? themeMode, bool? haptics, bool? compactResults, bool? introSeen}) => AppSettings(
    themeMode: themeMode ?? this.themeMode,
    haptics: haptics ?? this.haptics,
    compactResults: compactResults ?? this.compactResults,
    introSeen: introSeen ?? this.introSeen,
  );
}

/// Device preferences. Nothing personal or secret is stored here.
class SettingsController extends Notifier<AppSettings> {
  static const String _theme = 'settings.theme';
  static const String _haptics = 'settings.haptics';
  static const String _compact = 'settings.compactResults';
  static const String _intro = 'settings.introSeen';

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  AppSettings build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final settings = AppSettings(
      themeMode: ThemeMode.values.asNameMap()[prefs.getString(_theme)] ?? ThemeMode.system,
      haptics: prefs.getBool(_haptics) ?? true,
      compactResults: prefs.getBool(_compact) ?? false,
      introSeen: prefs.getBool(_intro) ?? false,
    );
    BmHaptics.enabled = settings.haptics;
    return settings;
  }

  void setThemeMode(ThemeMode mode) {
    state = state.copyWith(themeMode: mode);
    unawaited(_prefs.setString(_theme, mode.name));
  }

  void setHaptics(bool enabled) {
    BmHaptics.enabled = enabled;
    state = state.copyWith(haptics: enabled);
    unawaited(_prefs.setBool(_haptics, enabled));
  }

  void setCompactResults(bool compact) {
    state = state.copyWith(compactResults: compact);
    unawaited(_prefs.setBool(_compact, compact));
  }

  void markIntroSeen() {
    state = state.copyWith(introSeen: true);
    unawaited(_prefs.setBool(_intro, true));
  }
}

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(SettingsController.new);

/// Cached-first read (SRS 22.1): hands the copy saved on the phone to
/// [onSaved] at once, then returns the fresh answer from the server. With no
/// connection the saved copy is the answer, so the screen still opens.
Future<T> cachedFirst<T>({
  required Future<T> Function(ReadFrom from) read,
  required void Function(T saved) onSaved,
}) async {
  T? saved;
  var hasSaved = false;
  try {
    final value = await read(ReadFrom.cache);
    saved = value;
    hasSaved = true;
    onSaved(value);
  } on CacheMiss {
    // First visit: nothing saved yet.
  }
  try {
    return await read(ReadFrom.network);
  } on ApiException catch (e) {
    if (hasSaved && e.code == ApiErrorCode.network) return saved as T;
    rethrow;
  }
}
