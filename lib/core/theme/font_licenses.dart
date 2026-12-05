import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// OFL texts of the bundled brand fonts (`assets/fonts/*/OFL.txt`).
const _fontLicenses = {
  'Alexandria': 'assets/fonts/alexandria/OFL.txt',
  'IBM Plex Sans Arabic': 'assets/fonts/ibm_plex_sans_arabic/OFL.txt',
};

var _registered = false;

/// Adds the fonts' SIL Open Font License to Flutter's [LicenseRegistry], so
/// they show on the licenses page next to the packages (the OFL asks that
/// the license travels with the fonts). Texts load lazily, only when the
/// page is opened. Safe to call more than once.
void registerFontLicenses() {
  if (_registered) return;
  _registered = true;
  LicenseRegistry.addLicense(() async* {
    for (final MapEntry(key: family, value: path) in _fontLicenses.entries) {
      final text = await rootBundle.loadString(path);
      yield LicenseEntryWithLineBreaks([family], text);
    }
  });
}
