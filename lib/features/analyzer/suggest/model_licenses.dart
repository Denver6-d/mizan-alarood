import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The diacritization model and its runtime, and where their licenses are
/// kept: LiteRT's own license, and the notices of the third-party code
/// compiled into it, which its binaries must carry.
const List<(String, String)> modelLicenseAssets = [
  ('Shakkala', 'assets/models/LICENSE-shakkala.txt'),
  ('LiteRT', 'assets/models/LICENSE-litert.txt'),
  ('LiteRT', 'assets/models/NOTICE-litert.txt'),
];

/// Adds the license of the model (Shakkala, MIT) and those of LiteRT
/// (Apache 2.0, and its third-party notices) to the licenses the app shows.
/// Call once, before the app starts.
void registerModelLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final (name, asset) in modelLicenseAssets) {
      final text = await rootBundle.loadString(asset);
      yield LicenseEntryWithLineBreaks([name], text);
    }
  });
}
