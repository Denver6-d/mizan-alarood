# ميزان العروض (mizan_alarood)

A Flutter app (Android and iOS) for analyzing the prosody (ʿarūḍ) of Arabic
poetry. The interface is Arabic and right-to-left.

## Layout

- `lib/` - the Flutter app. For now it is a single empty home screen.
- `packages/arood_engine/` - a pure Dart package (no Flutter dependency) that
  holds all the prosody logic. The app uses it through a path dependency.

## The engine

Only the first stage exists so far: a fully diacritized verse is turned into
its ʿarūḍī writing (what is pronounced is written, what is silent is dropped)
and into a string of symbols, `/` for a moving letter (متحرك) and `0` for a
sakin one (ساكن).

```dart
import 'package:arood_engine/arood_engine.dart';

const writer = AroodiWriter();
final verse = writer.convertVerse(
  sadr: 'قِفَا نَبْكِ مِنْ ذِكْرَى حَبِيبٍ وَمَنْزِلِ',
  ajuz: 'بِسِقْطِ اللِّوَى بَيْنَ الدَّخُولِ فَحَوْمَلِ',
);

print(verse.sadr.aroodiText); // قِفَا نَبْكِ مِنْ ذِكْرَى حَبِيبِنْ وَمَنْزِلِي
print(verse.sadr.symbols); // //0/0//0/0/0//0/0//0//0
```

Each half also gives its list of units (letter, moving or sakin, haraka,
source word) and a list of `ambiguities`: every place where the engine had to
pick a default, with the rule involved, the word, and the default that was
applied.

Some letters may or may not be pronounced, and only the meter can tell: the
long vowel after the pronoun ha, after a mim al-jam written with a damma, and
the final alif of أنا. Their units are marked `isOptional`. `aroodiText` and
`symbols` give the default reading; `readings()` returns the combinations,
the default first, and `readingCount` tells how many there are.

## Running the tests

Engine:

```sh
cd packages/arood_engine
dart pub get
dart analyze
dart test
```

App:

```sh
flutter pub get
flutter analyze
flutter test
```

The verse tests in `packages/arood_engine/test/verses.dart` take their
expected symbols from the feet (تفعيلات) of each verse's meter, not from the
engine's output. Those lines are marked `// VERIFY`.
