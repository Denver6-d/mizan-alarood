# ميزان العروض (mizan_alarood)

A Flutter app (Android and iOS) for analyzing the prosody (ʿarūḍ) of Arabic
poetry. The interface is Arabic and right-to-left, with a light and a dark
theme. It needs no account and no network.

## The app

- **الميزان** - type the two halves of a verse and tap «زِنِ البيت». A
  toolbar of diacritics sits above the keyboard while a half is being typed.
  «جرّب بيتاً» fills in a well-known verse, and «آخر ما وزنت» keeps the last
  twenty verses on the device.
- **النتيجة** - the meter, its form, the عروض and the ضرب, and whether the
  verse is مصرّع; the feet of each half with their changes (tap a foot to see
  the words it covers); the ʿarūḍī writing; the قافية and its letters; and
  notes on every reading the analysis had to choose. A broken verse shows the
  nearest meter, the word where it breaks, and what is wrong there.
- **البحور** - the sixteen meters. Each page shows the forms of the meter,
  each عروض with its أضرب, and what every foot may become, all generated from
  the engine's tables, with the mnemonic verse of the meter, from the poem
  of صفي الدين الحلي.
- **الإعدادات** - theme (system, light, dark), clearing the history, and the
  licenses of the bundled fonts.

### Running it

```sh
flutter pub get
flutter devices          # find the id of your phone
flutter run -d <id>
```

Fonts are bundled, not downloaded: Amiri for verses and IBM Plex Sans Arabic
for the interface, both under the SIL Open Font License (`assets/fonts/`).

## Layout

- `lib/core/` - the theme (`theme/app_theme.dart` holds every color, size and
  text style), the router, the strings, and what is kept on the device.
- `lib/features/analyzer/` - the input screen, the tashkeel toolbar, and the
  result screen. `result/result_mapper.dart` is the one place where engine
  results become what the screen shows.
- `lib/features/meters/`, `lib/features/history/`, `lib/features/settings/`.
- `packages/arood_engine/` - a pure Dart package (no Flutter dependency) that
  holds all the prosody logic. The app uses it through a path dependency.

State is managed with Riverpod, navigation with go_router, and the history
and theme mode are saved with shared_preferences.

Verses are analyzed off the UI thread, in one worker isolate that lives as
long as the app (`lib/features/analyzer/result/analyzer_service.dart`). It
is spawned after the first frame and warms itself on one verse, which builds
the meter tables, so that every analysis after that takes about a
millisecond. `tool/analyzer_benchmark.dart` times it:

```sh
dart compile exe tool/analyzer_benchmark.dart -o analyzer_benchmark.exe
./analyzer_benchmark.exe
```

## The engine

Stage 1 turns a fully diacritized verse into its ʿarūḍī writing (what is
pronounced is written, what is silent is dropped) and into a string of
symbols, `/` for a moving letter (متحرك) and `0` for a sakin one (ساكن).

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

Stage 2 matches that writing against the sixteen meters, with their زحافات
and علل, and says where a verse breaks when it fits none.

```dart
final analysis = analyzeVerse(
  'قِفَا نَبْكِ مِنْ ذِكْرَى حَبِيبٍ وَمَنْزِلِ',
  'بِسِقْطِ اللِّوَى بَيْنَ الدَّخُولِ فَحَوْمَلِ',
);

final best = analysis.best!;
print('${best.meter.name} ${best.form.name}'); // الطويل تام
print(best.sadrFeet.join(' ')); // فعولن مفاعيلن فعولن مفاعلن (قبض)
```

`analysis.candidates` lists every meter the verse fits, cheapest first: each
change in a foot costs 1, or 3 when it is a rare one, and equal costs are
settled by a fixed order of the meters. Every reading of each half is tried.
Each candidate gives the form, the عروض and the ضرب, whether the verse is
مصرّع, and the feet of both halves with the units they cover. Pass only the
first argument for a single-line form (مشطور، منهوك).

When nothing fits, `analysis.breakReport` names the nearest form, its closest
pattern, and for each broken half the first unit that leaves it, the word
that unit came from, and what is wrong there (a letter too many, a letter
missing, or a sakin where a moving letter is due and the reverse).

The meter tables are plain Dart data in
`packages/arood_engine/lib/src/meters/`.

Stage 3 reads the قافية of the verse, on the reading the best candidate
chose:

```dart
final qafiya = analysis.qafiya!;
print(qafiya.text); // حَوْمَلِي
print(qafiya.type!.label); // متدارك
print(qafiya.label); // لامية مكسورة
```

It gives the letters of the قافية by the definition of al-Khalil, its kind,
the rawi, and where they exist الوصل، الخروج، الردف، التأسيس and الدخيل. When
a verse ends in a long vowel the rawi can be that vowel or the consonant
before it: the consonant is given as `rawi` and the vowel as
`alternativeRawi`, with a note. If the first half ends on the same consonant
the rawi is confirmed and the alternative is dropped; otherwise only the
other verses of the poem can settle it.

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

The app tests cover the tashkeel rules, the mapping from engine results to
the screens, the history, and the screens themselves, including the dark
theme on a 360x640 and a 412x915 screen at normal and at 1.3 text size.

The verse tests in `packages/arood_engine/test/verses.dart` take their
expected symbols from the feet (تفعيلات) of each verse's meter, not from the
engine's output, and the verses in `test/meter_verses.dart` carry the meter
each is known to be in. Those lines are marked `// VERIFY`.
