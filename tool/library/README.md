# The poetry library (مكتبة الدواوين): data

This tool builds the data of the library: a catalog of every poet and
diwan, and one content pack per diwan. The library is for reading; nothing
here analyses the meter of the diwans.

## Sources and what is taken

Only poets who died before 1900 (up to 1317 AH), and only poetry diwans of
one poet. `selection.json` holds every rule and every exception, with its
reason.

- **OpenITI**, release 2025.1.9 (Zenodo, doi:10.5281/zenodo.17767721),
  CC BY-NC-SA 4.0 (non-commercial). The release metadata is downloaded, the
  Arabic texts whose title begins with «ديوان» (plus a few single-poet
  collections: the معلقات, «شعر أبي حية النميري», «قصيدة عنوان الحكم») are
  chosen, commentaries, anthologies of many poets and books called diwan
  that are not poetry are left out, and only the chosen files are
  downloaded from the release's GitHub mirror. Of the versions of a book,
  the one with the most verses split into halves is read; commentary
  editions only when there is nothing else; on a near tie, the version that
  keeps poems apart. OpenITI's texts carry no vowel marks.
- **Arabic Wikisource**, through the MediaWiki API (batched, POST for long
  title lists, `maxlag=5`, one request a second, a User-Agent naming the
  tool and a contact URL). Pages tagged «نصوص مجهولة المصدر» are the 2014
  bot import from adab.com (its operator said so on نقاش المستخدم:مخنف,
  21 November 2014); they are taken only when their header names a source
  that is neither adab.com nor aldiwan.net. Transcribed books (Index pages)
  are read from their proofread pages only (level 3 or 4); the others are
  raw OCR. In «الصارم القرضاب», the other poet's verses, quoted in red,
  are left out.

## Text

Halves are kept as written, letters and marks alike. Dropped: page
markers, milestones, verse and footnote numbers, the editors' meter labels
(which only mark where a poem begins), variant readings in footnotes,
justification tatweel. A word split across the halves with tatweel
(الـ / ـسوداء) keeps its split for display and is joined for the search.

Duplicates: two poems of the same poet are the same when the first half of
their first verse has the same letters (marks, spaces and hamza seats
aside). The copy with more of its letters marked is kept; on a near tie the
longer one, then Wikisource's.

## Output

- `assets/library/catalog.db` (bundled): `poet` (name, death AH and CE,
  era) and `diwan` (title, poems, verses, marked verses, pack id, size and
  sha256, core, attribution).
- One pack per diwan, `<pack>.db.gz` (gzip of SQLite): `meta`, `source`
  (per poem: source, licence, page or file, revision or version), `poem`,
  `verse` (sadr, ajuz), and `verse_fts`, a contentless FTS5 table over the
  verse as written (`text`) and without its marks (`plain`); its rowid is
  the verse's id.
- `assets/library/core/`: the packs of the core diwans (`core` in
  `selection.json`), bundled with the app. All the others are written to
  `--packs` only, outside the repository.
- `assets/library/NOTICE.txt`: the licences of the texts.
- `sources.lock.json`: exactly what was taken (OpenITI versions with their
  sha256, Wikisource pages with their revision ids). OpenITI is pinned to
  its release; a new Wikisource fetch takes the pages' latest revisions,
  and a build from the cache gives the same data again.

The app reads the packs with `package:sqlite3`, which bundles its own
SQLite compiled with FTS5 on every platform, Android included.

## Running

Python 3.10 or later, standard library only. Downloads are cached under
`--cache` and reused; keep it outside the repository.

    python -I tool/library/library.py fetch-openiti --cache ~/Projects/mizan_spike/library/cache
    python -I tool/library/library.py fetch-wikisource --cache ~/Projects/mizan_spike/library/cache --contact <URL>
    python -I tool/library/library.py build --cache ~/Projects/mizan_spike/library/cache \
        --packs ~/Projects/mizan_spike/library/packs --assets assets/library

`build` also writes `report.json` next to the packs: counts, duplicates,
and every page or book left out with its reason.
