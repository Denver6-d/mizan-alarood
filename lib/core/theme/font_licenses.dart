import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The bundled fonts and where the license of each is kept.
const Map<String, String> fontLicenseAssets = {
  'Amiri': 'assets/fonts/amiri/OFL.txt',
  'IBM Plex Sans Arabic': 'assets/fonts/ibm_plex_sans_arabic/OFL.txt',
  'IBM Plex Mono': 'assets/fonts/ibm_plex_mono/OFL.txt',
};

/// Adds the SIL Open Font License of each bundled font to the licenses the
/// app shows. Call once, before the app starts.
void registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final MapEntry(key: font, value: asset) in fontLicenseAssets.entries) {
      final text = await rootBundle.loadString(asset);
      yield LicenseEntryWithLineBreaks([font], text);
    }
  });
}
