// The store of bookmarked verses. It has no button yet: the bookmark comes
// with the library. What it keeps now will be there then.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mizan_alarood/core/storage/preferences.dart';
import 'package:mizan_alarood/features/analyzer/verse_text.dart';
import 'package:mizan_alarood/features/saved/saved_verses.dart';

import 'helpers.dart';

Future<ProviderContainer> containerWith([
  Map<String, Object> stored = const {},
]) async {
  final preferences = await memoryPreferences(stored);
  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  const verse = VerseText(qifaSadr, qifaAjuz);
  const other = VerseText(brokenSadr, qifaAjuz);

  test('keeps a verse, newest first, and lets go of it', () async {
    final container = await containerWith();
    final saved = container.read(savedVersesProvider.notifier);
    expect(container.read(savedVersesProvider), isEmpty);

    saved.toggle(verse);
    saved.toggle(other);
    expect(container.read(savedVersesProvider), [other, verse]);
    expect(saved.isSaved(verse), isTrue);

    saved.toggle(verse);
    expect(container.read(savedVersesProvider), [other]);
    expect(saved.isSaved(verse), isFalse);
  });

  test('what it keeps is on the device', () async {
    final container = await containerWith();
    container.read(savedVersesProvider.notifier).toggle(verse);
    final preferences = container.read(sharedPreferencesProvider);
    expect(preferences.getString(PreferenceKeys.saved), contains(qifaAjuz));

    // A new start reads it back.
    final again = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
    );
    addTearDown(again.dispose);
    expect(again.read(savedVersesProvider), [verse]);
  });

  test('anything unreadable is left out', () async {
    final container = await containerWith({
      PreferenceKeys.saved:
          '[{"sadr":"$qifaSadr","ajuz":"$qifaAjuz"},'
          '{"bad":1},7]',
    });
    expect(container.read(savedVersesProvider), [verse]);
    final broken = await containerWith({PreferenceKeys.saved: '{nope'});
    expect(broken.read(savedVersesProvider), isEmpty);
  });
}
