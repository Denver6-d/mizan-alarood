import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../verse_text.dart';
import '../verse_words.dart';

/// A verse to put back in the fields of the input screen, with where the
/// cursor goes.
class VerseDraft {
  const VerseDraft({
    required this.verse,
    required this.half,
    required this.cursor,
    this.focus = true,
  });

  /// The verse with the cursor in the word [word] of its half [half]
  /// (0 the first, 1 the second); at the end of that half when it has no
  /// such word.
  factory VerseDraft.atWord(VerseText verse, {required int half, int? word}) {
    final text = half == 0 ? verse.sadr : verse.ajuz;
    final cursor = word == null ? null : cursorInWord(text, word);
    return VerseDraft(verse: verse, half: half, cursor: cursor ?? text.length);
  }

  final VerseText verse;

  /// The half that takes the focus: 0 the first, 1 the second.
  final int half;

  /// The offset of the cursor in that half, in UTF-16 code units.
  final int cursor;

  /// Whether that half takes the focus (and the keyboard comes up). A verse
  /// put back only to be there when the user returns does not.
  final bool focus;
}

/// The draft the input screen is asked to show next; null once it has.
final verseDraftProvider = NotifierProvider<VerseDraftController, VerseDraft?>(
  VerseDraftController.new,
);

class VerseDraftController extends Notifier<VerseDraft?> {
  @override
  VerseDraft? build() => null;

  /// Asks the input screen to show [draft].
  void show(VerseDraft draft) => state = draft;

  /// The draft has been shown.
  void clear() => state = null;
}
