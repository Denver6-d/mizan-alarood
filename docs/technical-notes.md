# Technical notes

Working notes on the app and the engine, in more detail than the
[README](../README.md): the screens, the layout of the code, the engine's
stages and API, the calibration tools and the tests. The builder of the
library's data has its own notes in
[`tool/library/README.md`](../tool/library/README.md), and the model's
conversion in [`tool/shakkala/README.md`](../tool/shakkala/README.md).

The app is for Android. The interface is Arabic and right-to-left, with a
light and a dark theme. It needs no account; only the library's downloads
use the network.

## The app

- **الميزان** - type the two halves of a verse and tap «زِنِ البيت». A bar
  of eight diacritics is docked above the keyboard while a half is being
  typed; the keys of the marks the letter before the cursor carries are lit.
  «جرّب بيتاً مشهوراً» fills in a well-known verse, and «آخر ما وزنت» keeps
  the last twenty verses on the device.
- **النتيجة** - one of three states:
  - a verse that fits: the meter, its form, the عروض and the ضرب, and
    whether the verse is مصرّع; the feet of each half with their changes (tap
    a foot to see the words it covers); the ʿarūḍī writing; the قافية row by
    row; and notes on every reading the analysis had to choose. If a few
    words lack tashkeel, a banner names them;
  - a broken verse: the nearest meter, which half is sound, and for each
    broken half the word where it breaks and what the meter expects there;
  - a verse that has to be vowelled first: when more than 40% of its words
    lack tashkeel, or when it fits no meter and any word does. The bare words
    are marked, and «أكمل التشكيل» goes back to the input with the cursor in
    the first of them.
- **البحور** - the sixteen meters, the eight most used first, with a search
  by name or by foot. Each page shows the mnemonic verse of the meter, from
  the poem of صفي الدين الحلي, the feet of a half, each عروض with its أضرب,
  and what every foot of the حشو may become, all generated from the engine's
  tables.
- **الإعدادات** - theme (system, light, dark), clearing the history, the
  version, the licenses of the bundled fonts and the privacy policy.

### Running it

```sh
flutter pub get
flutter devices          # find the id of your phone
flutter run -d <id>
```

Fonts are bundled, not downloaded: Amiri for verses, IBM Plex Sans Arabic
for the interface and IBM Plex Mono for the symbols, all under the SIL Open
Font License (`assets/fonts/`).

### Diacritization model

A verse typed without its marks is given to **Shakkala** (v3, by Ahmad
Barqawi; <https://github.com/Barqawiz/Shakkala>, MIT, "Copyright (c) 2017
Shakkala Project"), the base model of the suggestion. Its original Keras
file (`shakkala/model/second_model6.h5`) is converted to TensorFlow Lite with
builtin ops only and float16 weights (`tool/shakkala/convert_tflite.py`) and
bundled as `assets/models/shakkala_v3_f16.tflite`. It runs on the device
with **LiteRT** (TensorFlow Lite, Apache 2.0, Google) through the
`flutter_litert` package. The licenses of Shakkala and of LiteRT, with the
third-party notices of the code compiled into LiteRT, are shown on the
licenses page. `tool/shakkala/` has the scripts that made the model file,
the vocabulary constants and the reference outputs the app is tested
against.

The model is loaded the first time a suggestion is needed, in the analyzer's
worker isolate, never at start. `integration_test/set_a_test.dart` runs it on
a phone on the 69 verses of set A and reports its timings (see the comment at
its top for the phone settings it needs):

    flutter drive --profile -d <device> \
      --driver=test_driver/integration_test.dart \
      --target=integration_test/set_a_test.dart

On Android, debug and profile builds are an app of their own,
`com.zulfiqarhashim.mizanalarood.dev`, named «ميزان (تطوير)»: running or
testing one installs beside the release build
(`com.zulfiqarhashim.mizanalarood`) and never replaces it or its data.

LiteRT needs Android 7.0 (API 24) or newer.

### The design

Every color, text style, gap, radius and size is a token in
`lib/core/theme/app_theme.dart`; the widgets name none of their own. A color
means one thing: the danger color marks what is broken, the warn color a
zihaf, an illa or missing tashkeel, and what is sound has no color. Nothing
casts a shadow but the thumb of the segmented control. The shared pieces the
screens are built from (cards, buttons, the top and bottom bars, the
segmented control, the search field) are in `lib/core/widgets/`.

The launcher icon and the splash of Android are one drawing, «فعولن» in the
symbols of its scansion (`//0/0`, read from the right), in
`tool/identity/drawing.dart`.
`flutter test tool/identity/identity_test.dart` writes from it the vector
drawables (the foreground of the adaptive icon, which is its monochrome
layer too, and the splash icon), the legacy icons of every density, and the
branding image of the splash by day and by night; the colors, the themes
and the launch background are in `android/app/src/main/res`.
`test/identity_test.dart` checks that the resources are those the drawing
gives.

## Layout

- `lib/core/` - the theme, the shared widgets, the router, the strings, and
  what is kept on the device.
- `lib/features/analyzer/` - the input screen, the tashkeel bar, and the
  result screen. `result/result_mapper.dart` is the one place where engine
  results become what the screen shows, and `ResultState.select` in
  `result/result_models.dart` decides which of its states the screen is in.
- `lib/features/meters/`, `lib/features/history/`, `lib/features/saved/`,
  `lib/features/settings/`.
- `packages/arood_engine/` - a pure Dart package (no Flutter dependency) that
  holds all the prosody logic. The app uses it through a path dependency.

State is managed with Riverpod, navigation with go_router, and the history,
the bookmarked verses and the theme mode are saved with shared_preferences.
A result is shared as plain text through share_plus.

Verses are analyzed off the UI thread, in one worker isolate that lives as
long as the app (`lib/features/analyzer/result/analyzer_service.dart`). It
is spawned by `main()` behind the splash, which stays until it is warm (0.8
to 2 seconds from the start of the process), and warms itself on one verse, which builds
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

One half can also be weighed on its own, as a poet checks a sadr or an
ajuz while composing, or a line of a مشطور or a منهوك:

```dart
final half = analyzeHalf('الْحَمْدُ لِلَّهِ الْوَهُوبِ الْمُجْزِلِ');
final first = half.best!;
print('${first.form.name} ${first.meter.name}'); // مشطور الرجز
print(half.halves.first.form.name); // تام: also a half of الرجز التام
```

The lines of the single-line forms come first, then the halves of the other
forms, each with its role (`HalfRole.line`, `sadr`, `ajuz`) and ranked as
the candidates of a verse are; `rolesIn(meter)` says which halves of a meter
it can be. A half that fits nothing is set against its nearest line or half,
and is near when within two symbols, the limit each half of a verse is held
to. A lone half with a slip is often as near to several meters: the most
common of them is named (`meterFrequency`: the poems of each meter among
the 18,357 whose meter is recorded in the diwans the library is built
from), the others are in `MeterBreak.tied`, and the app names three of
them under the first. A meter strictly nearer is always named first,
however rare.
`GuidedDiacritizer.analyze` and `MarkRepairer.find` take `oneHalf: true`
for a half typed without its marks or with a mark wrong.
`dart run tool/half_calibration.dart` (in the engine package) gives the
numbers on set A.

The single-line forms and their last feet follow al-Khalil as al-Damamini
gives them (al-ʿUyun al-ghamiza): مشطور الرجز and منهوك الرجز (مستفعلن,
its عروض its ضرب); مشطور السريع (مفعولانْ or مفعولن, with خبن: فعولانْ،
فعولن); منهوك المنسرح (مفعولانْ or مفعولن).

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

Beside the stages, `missingTashkeelWords(half)` names the words of a half
that were typed without their harakat, by their index among its words:

```dart
missingTashkeelWords('قِفَا نَبْكِ من ذكرى حَبِيبٍ ومنزل'); // [2, 3, 5]
```

A letter is missing its mark when it has neither a haraka nor a sukun and
nothing around it says how it is read. A long vowel and the letter before
it, a hamzat al-wasl and the lam of the article are never missing, and a
bare letter after a moving one is taken as sakin: a sukun left out is no
fault. What is left is: the first letter of a word, a letter after a sakin
or another bare letter, a bare letter before a sakin one, and a doubled
letter with no vowel.

`GuidedDiacritizer` goes the other way, for a verse typed without its
marks. It knows no model: it takes, for each character of
`sadr + ' ' + ajuz`, the probabilities a diacritizer gives the fifteen
`TashkeelClass`es (none, the seven harakat, shadda, and shadda with each
vowel), and returns the meters the verse can be read in, best first, each
with its best fully marked reading:

```dart
final result = GuidedDiacritizer.analyze(sadrBase, ajuzBase, probs);
result.confidence; // certain, likely (show the first two) or none
result.best?.meter.name; // الطويل
result.best?.sadr; // the first half, marked
```

Each letter keeps its three most probable prosodic groups (sakin, moving,
tanween, and each with a shadda); the readings of each half are enumerated
from the most probable down, at most 2,000 per half, and the five most
probable pairs the engine scans are ranked by log-probability less a quarter
of the engine's cost for their زحافات and علل. The answer is certain when it
leads the next meter by 6 or more. `MeterPatterns` gives the patterns behind
this: the shapes a first half, a second half or a single line can take, by
their symbols.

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

The app tests cover the design tokens, the tashkeel rules, the mapping from
engine results to the screens and the choice of the state of a result, the
history, and the screens themselves: each in the light and in the dark theme
on a 360x640 and a 412x915 screen at normal and at 1.3 text size, and each
with 48 pixels kept by the system at the bottom of the screen, where nothing
may be left under the navigation bar.

`test/golden_test.dart` compares the screens, set in the bundled fonts, with
the pictures in `test/goldens/`. They are compared pixel by pixel, so they
depend on the platform the tests run on; leave them out with
`flutter test --exclude-tags golden`, and make them anew after a change that
is meant to be seen with:

```sh
flutter test --update-goldens test/golden_test.dart
```

`packages/arood_engine/test/fixtures/guided_set_a.json` holds the verses of
the engine's tests and the sixteen mnemonics with the probabilities a
diacritizer gave their letters once the marks were taken away, and what the
reference implementation of the guided search chose from them; the engine's
search must choose the same. `dart compile exe tool/guided_benchmark.dart` in
the engine times it on those verses.

The verse tests in `packages/arood_engine/test/verses.dart` take their
expected symbols from the feet (تفعيلات) of each verse's meter, not from the
engine's output, and the verses in `test/meter_verses.dart` carry the meter
each is known to be in. The meters, forms and feet were checked against
prosody books and edited diwans. A line still marked `// VERIFY` is one that
has not been checked, or that the sources do not agree on: two verses in
`test/meter_verses.dart`, and the rhyme terms in `test/qafiya_test.dart`.
