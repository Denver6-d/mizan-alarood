/// The verses the user bookmarked, kept on the device.
library;

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/preferences.dart';
import '../analyzer/verse_text.dart';

/// The bookmarked verses, newest first.
final savedVersesProvider =
    NotifierProvider<SavedVersesController, List<VerseText>>(
      SavedVersesController.new,
    );

class SavedVersesController extends Notifier<List<VerseText>> {
  /// Anything unreadable is left out.
  @override
  List<VerseText> build() {
    final raw = ref
        .read(sharedPreferencesProvider)
        .getString(PreferenceKeys.saved);
    if (raw == null) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final item in decoded)
          if (item is Map && item['sadr'] is String && item['ajuz'] is String)
            VerseText(item['sadr'] as String, item['ajuz'] as String),
      ];
    } on FormatException {
      return const [];
    }
  }

  bool isSaved(VerseText verse) => state.contains(verse);

  /// Bookmarks [verse], or takes its bookmark away.
  void toggle(VerseText verse) {
    state = isSaved(verse)
        ? [
            for (final other in state)
              if (other != verse) other,
          ]
        : [verse, ...state];
    ref
        .read(sharedPreferencesProvider)
        .setString(
          PreferenceKeys.saved,
          jsonEncode([
            for (final verse in state) {'sadr': verse.sadr, 'ajuz': verse.ajuz},
          ]),
        );
  }
}
