import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The diacritization model and its runtime, and where the license of each
/// is kept.
const Map<String, String> modelLicenseAssets = {
  'Shakkala': 'assets/models/LICENSE-shakkala.txt',
  'ONNX Runtime': 'assets/models/LICENSE-onnxruntime.txt',
};

/// Adds the license of the model (Shakkala, MIT) and of ONNX Runtime (MIT)
/// to the licenses the app shows. Call once, before the app starts.
void registerModelLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final MapEntry(key: name, value: asset)
        in modelLicenseAssets.entries) {
      final text = await rootBundle.loadString(asset);
      yield LicenseEntryWithLineBreaks([name], text);
    }
  });
}
