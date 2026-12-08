/// Arabic prosody (arud) engine.
///
/// The first stage, [AroodiWriter], turns a fully diacritized verse into its
/// arudi writing and the string of moving ("/") and sakin ("0") symbols.
library;

export 'src/aroodi_writer.dart' show AroodiWriter;
export 'src/model.dart';
export 'src/normalizer.dart' show normalizeArabic;
