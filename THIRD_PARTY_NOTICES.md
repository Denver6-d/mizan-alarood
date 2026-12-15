# Third-party notices

The code of this repository is under the MIT License (see [LICENSE](LICENSE),
Copyright (c) 2026 Denver). That licence covers the code only. The data, the
model and the fonts that come with the app keep their own licences, listed
here. Where this file and a licence file in `assets/` differ, the file in
`assets/` is the one that applies.

## The library's texts

The poems and commentaries of the library: the catalog and the twenty core
diwans in `assets/library/`, the packs the app downloads (published at
<https://github.com/Denver6-d/mizan-alarood-library>), and any verses of
them quoted in the tests. Full notice, in Arabic and English:
[`assets/library/NOTICE.txt`](assets/library/NOTICE.txt). The app shows it
under «المصادر والتراخيص».

The poets and the commentators all died before 1900. The texts were taken
from the two sources below, parsed into poems, verses and halves, and
cleared of editorial matter (page markers, verse numbers, the editors' meter
labels and footnotes); letters and marks are kept as the sources write them.
Each poem and commentary records the source and the version it was taken
from. The texts as changed are shared under the licence of their source.

| Source | Licence | Attribution |
|---|---|---|
| [OpenITI](https://doi.org/10.5281/zenodo.17767721): a Machine-Readable Corpus of Islamicate Texts, release 2025.1.9 | [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/) | Lorenz Nigst, Maxim Romanov, Sarah Bowen Savant, Masoumeh Seydi and Peter Verkinderen. Zenodo, 2025. |
| [Arabic Wikisource](https://ar.wikisource.org) (ويكي مصدر العربية) | [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/) | The contributors of each page, listed in its history on Wikisource. |

Of the 152 diwans in the catalog, 132 come from OpenITI, 6 from Wikisource
and 14 from both; every commentary comes from OpenITI. The catalog names
the licence of each.

**The OpenITI licence does not allow commercial use.** The app is free,
carries no advertising and sells nothing. Anyone who reuses the code under
the MIT License in a commercial product must leave these texts out, or keep
only those under CC BY-SA 4.0.

## The diacritization model

`assets/models/shakkala_v3_f16.tflite` is the Shakkala model (version 3) by
Ahmad Barqawi, <https://github.com/Barqawiz/Shakkala>, converted to
TensorFlow Lite with builtin ops and float16 weights
(`tool/shakkala/convert_tflite.py`). Shakkala is under the MIT License,
"Copyright (c) 2017 Shakkala Project", with the request that the original
project name, Shakkala, be mentioned as the base model. Licence text:
[`assets/models/LICENSE-shakkala.txt`](assets/models/LICENSE-shakkala.txt).
`test/fixtures/shakkala_reference.json` holds outputs of the same model.

The model runs with LiteRT (TensorFlow Lite) by Google, through the
`flutter_litert` package. LiteRT is under the Apache License 2.0:
[`assets/models/LICENSE-litert.txt`](assets/models/LICENSE-litert.txt); the
notices of the third-party code compiled into it are in
[`assets/models/NOTICE-litert.txt`](assets/models/NOTICE-litert.txt).

## Fonts

All three are under the SIL Open Font License 1.1; each folder has its
`OFL.txt`. The same fonts are drawn into the test pictures in
`test/goldens/` and `docs/screenshots/`, and into the branding image of the
splash.

| Font | Copyright | Files |
|---|---|---|
| Amiri | Copyright 2010-2022 The Amiri Project Authors (<https://github.com/aliftype/amiri>) | `assets/fonts/amiri/` |
| IBM Plex Sans Arabic | Copyright © 2017 IBM Corp. with Reserved Font Name "Plex" | `assets/fonts/ibm_plex_sans_arabic/` |
| IBM Plex Mono | Copyright © 2017 IBM Corp. with Reserved Font Name "Plex" | `assets/fonts/ibm_plex_mono/` |

## Packages

The Flutter SDK and the packages named in `pubspec.yaml` are not part of
this repository; each is under its own licence. The app lists them, with
the licences above, on its licences page (الإعدادات).
