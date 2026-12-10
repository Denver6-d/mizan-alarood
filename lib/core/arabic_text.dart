/// Writing symbols inside Arabic text. Pure Dart.
library;

/// [text] set apart as a left-to-right island inside right-to-left text, so
/// that the bidirectional algorithm keeps its characters in the order they
/// are written: "//0/0" is never shown as "0/0//".
///
/// For runs of symbols in plain text (what is shared, what is read out). On
/// screen such a run is a widget of its own; see MonoText.
String ltrIsolate(String text) => '\u2066$text\u2069';
