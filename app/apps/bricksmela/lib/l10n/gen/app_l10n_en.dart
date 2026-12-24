// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_l10n.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppL10nEn extends AppL10n {
  AppL10nEn([String locale = 'en']) : super(locale);

  @override
  String get tabHome => 'Home';

  @override
  String get tabFavourites => 'Favourites';

  @override
  String get tabTagged => 'Tagged';

  @override
  String get tabAccount => 'Account';

  @override
  String get tabDashboard => 'Dashboard';

  @override
  String get tabListings => 'Listings';

  @override
  String get tabLeads => 'Leads';

  @override
  String get notFoundTitle => 'Page not found';

  @override
  String get notFoundBody => 'This link does not open anything in BricksMela.';

  @override
  String get goHome => 'Go to home';

  @override
  String get updateTitle => 'Update BricksMela';

  @override
  String get updateBody => 'This version is no longer supported. Please update to continue.';

  @override
  String get configMissingTitle => 'App not configured';

  @override
  String get configMissingBody =>
      'This build has no API address or no Firebase project. Build it with --dart-define=BM_API_BASE_URL=https://api.bricksmela.com/v1 and with android/app/google-services.json in place.';
}
