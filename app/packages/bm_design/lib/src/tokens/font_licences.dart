import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The bundled font families and the file that holds each one's licence
/// (SIL Open Font License 1.1).
const List<(String, String)> _fonts = [('Inter', 'Inter-OFL.txt'), ('Cormorant Garamond', 'CormorantGaramond-OFL.txt')];

bool _registered = false;

/// The licences of the bundled fonts, one entry per family, as shipped in
/// `assets/fonts`.
Stream<LicenseEntry> bmFontLicences() async* {
  for (final (family, file) in _fonts) {
    final text = await rootBundle.loadString('packages/bm_design/assets/fonts/$file');
    yield LicenseEntryWithLineBreaks([family], text);
  }
}

/// Adds the bundled fonts' licences to the app's licence list. Flutter
/// collects the licences of packages by itself; fonts are assets, so they
/// are added here. Calling it again does nothing.
void registerFontLicences() {
  if (_registered) return;
  _registered = true;
  LicenseRegistry.addLicense(bmFontLicences);
}
