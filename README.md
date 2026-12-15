# ميزان العروض (Mizan al-Arood)

An Android app that scans Arabic poetry. Type a verse and it names the meter
(بحر), cuts the verse into its feet, reads the rhyme, and says where a verse
that does not scan goes wrong. It comes with a library of classical diwans
to read, search and weigh. The interface is Arabic and right-to-left, in a
light and a dark theme; there is no account, no advertising and no
analytics, and the analysis runs entirely on the phone.

Built with Flutter. The prosody is a separate pure Dart package with no
Flutter dependency.

## Download

The signed APK, for 64-bit Android 7.0 and later, is on the
[Releases page](https://github.com/Denver6-d/mizan-alarood/releases/latest),
with its SHA-256 listed there.

## Screenshots

| | | | |
|---|---|---|---|
| ![The input screen](docs/screenshots/01-input.png) | ![A sound verse: its meter, feet and rhyme](docs/screenshots/02-sound-verse.png) | ![An error in the marks, with a correction offered](docs/screenshots/03-mark-error.png) | ![Marks suggested for a verse typed without them](docs/screenshots/04-suggested-marks.png) |
| Input | A sound verse | An error in the marks | Suggested marks |
| ![One half weighed on its own](docs/screenshots/05-single-half.png) | ![The library](docs/screenshots/06-library.png) | ![A poem](docs/screenshots/07-poem.png) | ![The commentary of a verse](docs/screenshots/08-commentary.png) |
| A single half | The library | A poem | A commentary |

These are the app's own test pictures (`test/goldens/`), drawn by the
widget tests on a 412 x 915 screen.

## What it does

**Meter analysis.** A verse is typed with its diacritics (a bar of the
eight marks sits above the keyboard). The app answers with one of four
verdicts:

- **Sound.** The meter and its form, the last foot of each half (العروض
  and الضرب) and what changed in them, every foot with the words it covers
  and its زحافات and علل, the prosodic writing with its `/` and `0` symbols,
  and the قافية letter by letter.
- **An error in the marks.** The verse does not scan, but changing the marks
  of a word or two makes it scan. The words are shown and one tap corrects
  them.
- **An error in the words.** The verse is near a meter. The app names it,
  marks the word where the verse leaves it, and says in a plain sentence
  what is wrong there (a letter too many, a letter missing, a still letter
  where a moving one is due).
- **Unmetered.** The text is near no meter, as prose is.

**A single half.** A poet can weigh one half (شطر) while composing, before
the other exists. The app says which meters it can be a half of, and
whether as a first or a second half. It also knows the forms whose whole
verse is one line (مشطور الرجز، منهوك الرجز، مشطور السريع، منهوك
المنسرح), and reads their rhyme.

**Meter-guided diacritization.** A verse typed without its marks cannot be
scanned as it is. A small neural model proposes marks for each letter, and
the engine then searches the likely readings for one that scans, so the
meter settles what the model leaves open. The app shows the reading, the
meter it scans in and how sure it is, and never calls unmarked text
unmetered.

**The sixteen meters.** A reference to each meter: its feet, every form
with its endings, what each foot may become, and a mnemonic verse, all
generated from the same tables the analysis uses.

**The poetry library.** 152 diwans of poets who died before 1900: about
31,900 poems and 376,000 verses. Twenty diwans come with the app; the rest
are downloaded once and then work offline. Ten diwans have a classical
commentary (شرح) linked verse by verse. Search covers every downloaded
verse and reads Arabic the way a reader expects: marks are ignored, the
forms of alif and hamza agree, and a word can be found with the particles
and pronouns attached to it. Any verse can be sent to the analyzer with
one tap.

## How it works

- **The engine** (`packages/arood_engine`) is pure Dart. It turns the text
  into prosodic writing (what is pronounced, not what is written), then
  into moving and still letters, and matches those against tables of every
  meter, form and permitted change. A verse can have several readings (a
  pronoun's vowel read long or short, for one), and all are tried. When
  nothing fits, it measures the edit distance to every pattern to find the
  nearest meter and the place of the break. The meter tables are plain Dart
  data.
- **A worker isolate** runs every analysis off the UI thread. It is spawned
  behind the splash and warmed on one verse, after which an analysis takes
  about a millisecond. A request that fails does so on its own, and a
  worker that dies is replaced.
- **The model** is [Shakkala](https://github.com/Barqawiz/Shakkala)
  converted to TensorFlow Lite with float16 weights (5.2 MB). It runs on
  the device with LiteRT, inside the worker, and is loaded the first time
  it is needed. The engine reads its per-letter probabilities, keeps the
  most probable prosodic classes of each letter, and ranks the readings
  that scan.
- **The library** is SQLite. A catalog and the core diwans are bundled as
  gzipped databases; each diwan or commentary is a pack of its own. Search
  uses FTS5 over a normalized form of each verse.
- **Downloads** are verified: the catalog records the size and SHA-256 of
  every pack, and a download that does not match is thrown away.
- **The data** is built by scripts in `tool/library/` (Python, standard
  library only) from OpenITI and Arabic Wikisource, with the sources pinned
  in a lock file so a build can be repeated.

State is managed with Riverpod and navigation with go_router. More detail
is in [docs/technical-notes.md](docs/technical-notes.md).

## Tests

- Engine: 1,033 tests (`dart test` in `packages/arood_engine`), including
  classical verses for every form of every meter and calibration sets for
  the verdicts.
- App: 610 tests (`flutter test`): unit tests, widget tests of every
  screen in both themes on two screen sizes and at a larger text size, and
  pixel comparisons against the pictures in `test/goldens/`.
- A device test (`integration_test/`) runs the model and the library on a
  phone.

```sh
flutter analyze && flutter test
cd packages/arood_engine && dart analyze && dart test
```

## Building

Requires Flutter 3.50 or newer (Dart 3.14) and the Android SDK. The app
runs on Android 7.0 (API 24) and later.

```sh
flutter pub get
flutter run                                  # a debug build on a connected phone
flutter build apk --release --split-per-abi  # release APKs
```

Release signing is optional. With an `android/key.properties` file (git
ignores it) the release build is signed with your key:

```properties
storePassword=...
keyPassword=...
keyAlias=...
storeFile=/absolute/path/to/release.jks
```

Without it, the release build is signed with the debug key and Gradle
prints a warning, so the project builds as cloned. Debug builds install as
a separate app (`.dev`), beside a release build rather than over it.

## Licences

- **Code:** MIT, Copyright (c) 2026 Denver. See [LICENSE](LICENSE).
- **Library texts:** not MIT. Texts from OpenITI are under CC BY-NC-SA 4.0,
  which does not allow commercial use; texts from Arabic Wikisource are
  under CC BY-SA 4.0.
- **Model:** Shakkala, MIT, Copyright (c) 2017 Shakkala Project. LiteRT,
  Apache 2.0.
- **Fonts:** Amiri, IBM Plex Sans Arabic and IBM Plex Mono, SIL Open Font
  License 1.1.

Details and attributions are in
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) and
[assets/library/NOTICE.txt](assets/library/NOTICE.txt).
