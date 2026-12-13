# The poetry library (مكتبة الدواوين): data

This tool builds the data of the library: a catalog of every poet and
diwan, and one content pack per diwan. The library is for reading; nothing
here analyses the meter of the diwans.

## Sources and what is taken

Only poets who died before 1900 (up to 1317 AH), and only poetry diwans of
one poet. `selection.json` holds every rule and every exception, with its
reason.

- **OpenITI**, release 2025.1.9 (Zenodo, doi:10.5281/zenodo.17767721),
  CC BY-NC-SA 4.0 (non-commercial): the app that uses the library is free,
  with no advertising and nothing for sale. The release metadata is downloaded, the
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

## Commentaries

`selection.json` (`commentaries`) lists the OpenITI commentaries on the core
diwans by commentators who died up to 1317 AH, the version of each that is
read, and those left out with the reason. `commentary.py` reads the poet's
verses out of a commentary: the verses that rhyme with their poem and are
not introduced as someone else's («قال الشاعر:», «وقال الآخر:», another
poet's name) are the poet's, grouped into poems at headings and at lines
that introduce a poem («وقال يمدح ...»); a short run of verses on another
rhyme, or a verse much shorter or longer than the rest of its poem, is a
quotation (شاهد) and stays in the commentary. Each verse keeps the
commentary that follows it; what comes between a heading and a poem (a
modern editor's introduction) and footnotes are dropped.

A book's own front matter (al-Wahidi's preface, Abu Murshid's
introduction, al-Isbahani's dedication, and the modern editor's
introduction and lives of the poets in al-Zuzani) is not read: it quotes
verses with prose after them, which would read as a poem and its
commentary (`frontMatter` in `selection.json`). A heading followed by prose
(a life of the poet) does not title the poem after it; the end of the
prose does when it introduces the poem («من أول قوله في الصبا»). The
introduction of the next poem run on at the end of a commentary («... مما
سيخلقه وقال أيضا في صباه», 77 times in al-Wahidi) begins that poem, so a
short poem is not taken for a quotation.

A cue names another poet only when it ends the line («كقول الشاعر:»); when
the quotation follows on the same line («وهذا كقول فلان، إن الفتوح ...،»),
the verse after is the poet's. The names of poets that are also common
words (كثير، جميل، مسلم، حبيب) cue only after «قول». The rhyme letter of a
verse leaves aside a lengthening letter after it, and the waw and alif of a
plural verb («لا تبعدوا» rhymes on د); a maqsura, whose verses end in an
alif after any letter («الهيذبى، المشا، هذى»), rhymes on the alif. A verse that the rules take for a quotation
(its rhyme letter miscopied, or a little short) is put back in its place
when another commentary of the poet has it there, later in the same poem,
and this one does not (`commentary.restore`). `audit.py` flags any
commentary of a verse that holds a later verse of the same poem with no
commentary of its own, exactly or nearly (trigrams of the letters agreeing
at 0.8), against the diwan and every source's version of the poem; the
build reports what was put back.

Each commentary is keyed to the verses of the poet's final diwan pack by
the letters of their first halves. The one that reaches most verses gets a
pack (`<diwan>.sharh-<commentator>.db.gz`: table `comment`, the commentary
of a verse by its `verse_id` and `poem_id` in the diwan pack); the others
are listed in the catalog without one. A commentary also gives a diwan its
poems (`diwanSources`) when it was found, against the poet's Wikisource
pages (evaluation only, nothing of them shipped), to cover at least three
quarters of his poems with no verse of another poet's; then its poems are
deduplicated with the others as any source.

## Hosting

The packs that are not bundled are the assets of releases of the data
repository, https://github.com/Denver6-d/mizan-alarood-library; the catalog
gives each its URL, size and sha256. A pack carries the release's date
(`release.built`), so a pack built again from the same sources is the same
file. `published.json` holds the release of every pack published: a pack
the build writes the same again keeps its URL there; a changed or new one
goes to the release named in `selection.json`, which holds only those
(listed in `release-new.txt` beside the packs). Earlier releases stay as
they are.
`publish` writes the repository's list of packs and their licences
(`PACKS.md`, `packs.json`) and its notice; then:

    gh release create <tag> --repo Denver6-d/mizan-alarood-library $(cat <packs>/release-new.txt)

then `publish` (which records the packs in `published.json`).

The Wikisource User-Agent names the data repository (`contact` in
`selection.json`).

## Text

Halves are kept as written, letters and marks alike. Dropped: page
markers, milestones, verse and footnote numbers, the editors' meter labels
(which only mark where a poem begins), variant readings in footnotes,
justification tatweel. A word split across the halves with tatweel
(الـ / ـسوداء) keeps its split for display and is joined for the search.

Leftovers of the editions are removed by `clean.py`, each rule checked
against the OpenITI sources and counted in `report.json` (`cleanedDiwans`,
`cleanedCommentaries`): footnote numbers at the end of a word («جودا1»; in
a commentary only al-Zuzani's edition numbers its footnotes so, and a digit
within a word, as in al-Wahidi's «مصا6ر», is a letter misread and stays),
the manuscript folios of al-Sukkari's Abu al-Aswad («[2 / ب]»), Latin
letters (an annotator's «CHECK»), the editor's note of a missing verse
(«سقط بيت ص»), stray paragraph marks and slashes, verse numbers, and a
number, a meter label, the name of the book or a letter alone (al-Sharif
al-Radi's «غ», a mark between sections) standing as a title. A
bracket with no partner is counted and left: a quotation or a dialogue may
open in one verse or paragraph and close in another. A letter standing
alone is left: in the verses it is a word split
across the halves, or a word the source spaced wrongly; the one stray found
in the commentaries («فداءص ل» in al-Wahidi) is a correction of its book
(`corrections`). Nothing is added: a text without punctuation stays without
it. The Sham19Y conversions start a paragraph after a page marker within a
line («... PageV01P006 # لقد بخلت ...»), so two verses are not read as one.
A page marker or a milestone within a verse («ورق فنحن ms296 نفزغ») leaves
one space where it stood: two spaces set a commentary off from its verse.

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
    python -I tool/library/library.py fetch-wikisource --cache ~/Projects/mizan_spike/library/cache
    python -I tool/library/library.py build --cache ~/Projects/mizan_spike/library/cache \
        --packs ~/Projects/mizan_spike/library/packs --assets assets/library
    python -I tool/library/library.py publish --packs ~/Projects/mizan_spike/library/packs         --out ~/Projects/mizan-alarood-library

`build` also writes `report.json` next to the packs: counts, duplicates,
and every page or book left out with its reason.
