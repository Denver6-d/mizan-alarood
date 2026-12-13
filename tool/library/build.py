"""From the cached sources to the library: poems parsed, poets dated and
matched across sources, duplicates removed, one content pack per diwan,
the catalog, and the core packs bundled with the app."""
import gzip
import hashlib
import os
import re
import shutil
import sqlite3
from collections import Counter, defaultdict

import openiti
import wikisource
from common import (MARKED_VERSE, TOOL_DIR, join_halves, letter_counts, mark_share,
                    read_json, search_form, strip_marks, tidy, verse_key, write_json)

FORMAT = 1
OPENITI_LICENCE = 'CC BY-NC-SA 4.0'
WIKISOURCE_LICENCE = 'CC BY-SA 4.0'

ERAS = [  # OpenITI's genre tags, then its JK library's era tags
    ('_SHICR_JAHILI', 'جاهلي'), ('_SHICR_UMAWI', 'أموي'), ('_SHICR_CABBASI', 'عباسي'),
    ('_SHICR_ANDALUSI', 'أندلسي'), ('_SHICR_CUTHMANI', 'عثماني'),
]
JK_ERAS = ['جاهلي', 'مخضرم', 'إسلامي', 'أموي', 'عباسي', 'أندلسي', 'فاطمي', 'أيوبي',
           'مملوكي', 'عثماني', 'حديث']


def era_of(died_ah, tags=''):
    for era in JK_ERAS:
        if f'JK@{era}' in tags:
            return era
    for tag, era in ERAS:
        if tag in tags:
            return era
    if died_ah is None:
        return 'جاهلي'
    if died_ah <= 40:
        return 'صدر الإسلام'
    if died_ah <= 132:
        return 'أموي'
    if died_ah <= 656:
        return 'عباسي'
    if died_ah <= 922:
        return 'مملوكي'
    if died_ah <= 1213:
        return 'عثماني'
    return 'النهضة'


def ce_of(ah):
    """The year of the common era in which most of the hijri year falls."""
    return int(ah * 0.970229 + 621.5643 + 0.5) if ah else None


_FOLD_NAME = str.maketrans({'أ': 'ا', 'إ': 'ا', 'آ': 'ا', 'ى': 'ي', 'ة': 'ه'})


def name_key(name):
    name = strip_marks(name or '').translate(_FOLD_NAME)
    name = name.split('::')[0]
    name = re.sub(r'\(.*?\)', '', name)
    return re.sub(r'[^ء-ي]', '', name)


# ---------------------------------------------------------------- poems

class Poem:
    __slots__ = ('title', 'verses', 'source', 'ref', 'version', 'licence', 'order', 'work')

    def __init__(self, title, verses, source, ref, version, licence, work=''):
        self.title = tidy(title or '')
        self.verses = [(tidy(s), tidy(a)) for s, a in verses if tidy(s) or tidy(a)]
        self.source, self.ref, self.version, self.licence = source, ref, version, licence
        # The work the poem was taken from, as the reader names it:
        # «ديوان أبي فراس الحمداني», «شرح ديوان المتنبي» للواحدي.
        self.work = work

    def key(self):
        """What makes two copies the same poem of the same poet: the first
        half of its first verse (editions differ in the second, as in
        Tarafa's «لخولة أطلال ببرقة ثهمد»), or the whole verse when that
        half is too short to tell."""
        sadr, ajuz = self.verses[0]
        key = verse_key(sadr)
        return key if len(key) >= 10 else verse_key(sadr + ajuz)

    def marks(self):
        return mark_share(' '.join(s + ' ' + a for s, a in self.verses))


def _short_name(path):
    with open(path, encoding='utf-8-sig') as f:
        head = f.read(20000)
    m = re.search(r'#META# auth:\s*([^\n]+)', head)
    return clean_name(m.group(1)) if m else None


def clean_name(name):
    """An author's name as the metadata gives it, without the editor's
    additions: other forms after ::, dates in brackets, «المتوفى ...»,
    descriptions."""
    name = name.split('::')[0]
    name = re.sub(r'\(.*?\)', '', name)
    name = re.split(r'\s+(?:المتوفى|المتوفي|توفي|شاعر|والمعروفة|والمعروف|وكنيته)', name)[0]
    return tidy(name.strip(' ،,.'))


def _book_title(path):
    """(the Shamela title, the metadata title) of a version: the first is
    the better Arabic («ديوان أبي فراس» where the other has «ديوان أبو
    فراس»)."""
    with open(path, encoding='utf-8-sig') as f:
        head = f.read(20000)
    shamela = re.search(r'#META# bk:\s*([^\n]+)', head)
    meta = re.search(r'#META# 020\.BookTITLE\s*::\s*([^\n]+)', head)
    return (tidy(shamela.group(1)) if shamela else None,
            tidy(meta.group(1)) if meta else None)


def openiti_poets(cache, selection, report):
    """poet key -> {'name', 'diedAh', 'era', 'books': [(title, [Poem])]}"""
    man = openiti.manifest(cache)
    root = os.path.join(cache, 'openiti')
    versions = defaultdict(list)
    for v in man['versions']:
        if v.get('kind') == 'commentary':
            continue
        versions[v['book']].append(v)
    overrides = selection['openiti']['poetOfBook']
    poets = {}
    chosen_versions = []
    for book, vs in sorted(versions.items()):
        parsed = []
        for v in vs:
            r = openiti.parse(os.path.join(root, v['file']))
            n = sum(len(p['verses']) for p in r['poems'])
            parsed.append((v, r, n))
        # A commentary edition (as much prose as verse) only when there is
        # nothing else; then the most verses; on a near tie, the version
        # that keeps the poems apart.
        usable = [x for x in parsed if x[2] > 0]
        if not usable:
            report['openitiUnreadable'].append(book)
            continue
        plain = [x for x in usable if x[1]['prose'] <= 0.5 * x[2]] or usable
        most = max(x[2] for x in plain)
        near = [x for x in plain if x[2] >= 0.98 * most]
        v, r, n = max(near, key=lambda x: (len(x[1]['poems']), x[0]['status'] == 'pri'))
        chosen_versions.append({'versionUri': v['versionUri'], 'sha256': v['sha256'],
                                'path': v['path']})
        override = overrides.get(book)
        key = book.split('.')[0] if not override else f'{override["diedAh"]:04d}' + book.split('.')[1]
        died = override['diedAh'] if override else v['diedAh']
        died = None if died <= 1 else died  # 0001: before Islam, date unknown
        short = None
        for x in vs:
            short = short or _short_name(os.path.join(root, x['file']))
        shortest = min((clean_name(x['poet']) for x in vs if x['poet'].strip()), key=len,
                       default=clean_name(v['poet']))
        name = (selection.get('poetNames', {}).get(key) or (override or {}).get('name') or
                short or shortest)
        poet = poets.setdefault(key, {
            'key': key, 'name': name,
            'diedAh': died, 'diedCe': None, 'era': era_of(died, v['tags']), 'books': [],
        })
        titles = [_book_title(os.path.join(root, x['file'])) for x in vs]
        title = (selection.get('diwanTitles', {}).get(book) or
                 next((s for s, _ in titles if s), None) or
                 next((m for _, m in titles if m), None))
        version = f'OpenITI {man["release"]} {v["versionUri"]} sha256:{v["sha256"][:16]}'
        work = f'«{title or v["title"]}»'
        poems = [Poem(p['title'], p['verses'], 'openiti', v['versionUri'], version, OPENITI_LICENCE,
                      work) for p in r['poems']]
        poems = [p for p in poems if p.verses]
        mucallaqa = book.endswith('.Mucallaqa')
        poet['books'].append({'title': title or v['title'], 'poems': poems,
                              'minor': mucallaqa or book.endswith('.Shicr') and False,
                              'book': book})
    report['openitiVersions'] = chosen_versions
    return poets


def wikisource_poets(cache, selection, report):
    """name -> {'name', 'diedAh', 'diedCe', 'books': [...]}"""
    rules = selection['wikisource']
    man = wikisource.manifest(cache)
    authors = man['poets']
    poets = {}

    def poet(name):
        if name not in poets:
            a = authors.get(name, {})
            poets[name] = {'key': 'ws:' + name, 'name': name, 'diedAh': a.get('diedAh'),
                           'diedCe': a.get('diedCe'), 'era': None, 'books': [],
                           'authorRev': a.get('revid')}
        return poets[name]

    loose = defaultdict(list)
    for page in man['poems']:
        if not page['poet']:
            report['wikisourceNoPoet'].append(page['title'])
            continue
        content = wikisource.page_content(cache, page['pageid'])
        title = wikisource.header_params(content).get('عنوان') or page['title']
        title = wikisource.clean(title)
        version = f'revision {page["revid"]} ({page["timestamp"][:10]})'
        for p in wikisource.poems_of(content, title):
            poem = Poem(p['title'] or title, p['verses'], 'wikisource', page['title'], version,
                        WIKISOURCE_LICENCE, f'«{page["title"]}»')
            if poem.verses:
                loose[page['poet']].append(poem)
    for name, poems in loose.items():
        poet(name)['books'].append({'title': None, 'poems': poems, 'minor': True,
                                    'book': 'wikisource:poems'})

    for book in man['books']:
        quality = rules['minQuality']
        pages = [e for e in book['pages'] if (e['quality'] or 0) >= quality]
        if not pages:
            report['wikisourceEmptyBooks'].append(book['index'])
            continue
        book = {**book, 'pages': pages}
        parts = []
        if book.get('subpages'):
            config = book.get('subpages') or {}
            for sub in book['subpages']:
                if not sub['range'] or sub['range']['from'] is None:
                    continue
                suffix = sub['title'].split('/', 1)[1]
                target = rules_sub(selection, book['index'], suffix)
                if target is False:
                    continue
                rng = sub['range']
                text = wikisource.book_text(cache, book, rng['from'], rng['to'] or rng['from'],
                                            rng['fromSection'], rng['toSection'])
                revs = ','.join(f'{e["page"]}:{e["revid"]}' for e in pages
                                if rng['from'] <= e['page'] <= (rng['to'] or rng['from']))
                parts.append((target or {'poet': book['poet'], 'title': book['title']},
                              sub['title'], text, revs, suffix))
        else:
            text = wikisource.book_text(cache, book, pages[0]['page'], pages[-1]['page'])
            revs = ','.join(f'{e["page"]}:{e["revid"]}' for e in pages)
            parts.append(({'poet': book['poet'], 'title': book['title']}, book['index'], text,
                          revs, ''))
        for target, ref, text, revs, suffix in parts:
            default = '' if suffix.startswith(('قافية', 'حرف')) else suffix
            poems = [Poem(p['title'] or default, p['verses'], 'wikisource', ref,
                          f'pages {revs}', WIKISOURCE_LICENCE, f'«{target["title"]}»')
                     for p in wikisource.poems_of(text)]
            poems = [p for p in poems if p.verses]
            if poems:
                poet(target['poet'])['books'].append({'title': target['title'], 'poems': poems,
                                                      'minor': False, 'book': book['index']})
    return poets


def rules_sub(selection, index, suffix):
    for book in selection['wikisource']['books']:
        if book['index'] == index:
            subs = book.get('subpages') or {}
            if suffix in subs:
                return False if subs[suffix] is None else subs[suffix]
    return None


# ---------------------------------------------------------------- merging

def merge(openiti_poets_, wiki_poets, selection, report):
    """One poet per person, whichever sources name them: Wikisource poets
    are matched to OpenITI ones by name (and aliases)."""
    aliases = {name_key(k): v for k, v in selection.get('poetAliases', {}).items()}
    by_name = {}
    for p in openiti_poets_.values():
        by_name.setdefault(name_key(p['name']), p)
    poets = dict(openiti_poets_)
    for name, wp in wiki_poets.items():
        target_key = aliases.get(name_key(name))
        target = openiti_poets_.get(target_key) if target_key else by_name.get(name_key(name))
        if target:
            target['books'] += wp['books']
            target['wikisourceName'] = name
            if wp['diedAh'] and not target['diedAh']:
                target['diedAh'] = wp['diedAh']
            target['diedCe'] = target['diedCe'] or wp['diedCe']
            report['poetMatches'].append((name, target['key'], target['name']))
        else:
            if not wp['diedAh'] and not wp['diedCe']:
                wp['diedAh'] = selection.get('poetDates', {}).get(name, {}).get('diedAh')
            wp['era'] = era_of(wp['diedAh'] or (int((wp['diedCe'] - 621.57) / 0.970229)
                                                if wp['diedCe'] else None))
            poets[wp['key']] = wp
            report['wikisourceOnlyPoets'].append(name)
    # Before 1900 only.
    kept = {}
    for key, p in poets.items():
        ah, ce = p['diedAh'], p['diedCe']
        if ah is None and ce is None and not key[:4].isdigit():
            report['undatedPoets'].append(p['name'])
            continue
        if (ah and ah > selection['maxDiedAh']) or (ce and ce > selection['maxDiedCe']):
            report['diedTooLate'].append((p['name'], ah, ce))
            continue
        p['diedCe'] = ce or ce_of(ah)
        kept[key] = p
    return kept


def dedupe(poet, report):
    """The poems of a poet across books and sources, each once: the copy
    with more of its letters marked kept (on a near tie, the longer, then
    Wikisource), in the place of the first."""
    books = sorted(poet['books'], key=lambda b: (b['minor'], -sum(len(p.verses) for p in b['poems'])))
    order = []
    best = {}
    for book in books:
        for poem in book['poems']:
            key = poem.key()
            if not key:
                continue
            if key not in best:
                best[key] = poem
                order.append(key)
                continue
            report['duplicates'] += 1
            report['duplicatesBySource'][f'{best[key].source}/{poem.source}'] += 1
            old = best[key]
            a, b = poem.marks(), old.marks()
            better = (a > b + 0.05 or (abs(a - b) <= 0.05 and (
                len(poem.verses) > len(old.verses) or
                (len(poem.verses) == len(old.verses) and poem.source == 'wikisource' and
                 old.source != 'wikisource'))))
            if better:
                best[key] = poem
    title = next((b['title'] for b in books if b['title'] and not b['minor']), None)
    # Verses already given by an earlier poem: two sources that begin a
    # poem at different verses keep the overlap once. A poem left with less
    # than half its verses is a duplicate as a whole.
    seen = set()
    kept = []
    for poem in (best[k] for k in order):
        fresh = [v for v in poem.verses if verse_key(v[0]) not in seen or len(verse_key(v[0])) < 10]
        if len(fresh) < len(poem.verses):
            report['repeatedVerses'] += len(poem.verses) - len(fresh)
            if len(fresh) * 2 < len(poem.verses):
                report['duplicates'] += 1
                continue
            poem.verses = fresh
        seen.update(verse_key(v[0]) for v in poem.verses)
        kept.append(poem)
    return title, kept


# ---------------------------------------------------------------- packing

SCHEMA = """
CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT) WITHOUT ROWID;
CREATE TABLE source (
  id INTEGER PRIMARY KEY, name TEXT NOT NULL, licence TEXT NOT NULL,
  ref TEXT NOT NULL, version TEXT NOT NULL, work TEXT NOT NULL);
CREATE TABLE poem (
  id INTEGER PRIMARY KEY, title TEXT NOT NULL, source_id INTEGER NOT NULL,
  verse_count INTEGER NOT NULL);
CREATE TABLE verse (
  id INTEGER PRIMARY KEY, poem_id INTEGER NOT NULL, sadr TEXT NOT NULL,
  ajuz TEXT NOT NULL);
CREATE INDEX verse_poem ON verse (poem_id);
-- The search: the verse as written (marks and all), and as the search
-- reads it (no marks or tatweel, أ إ آ ٱ as ا, ى as ي, a final ة as ه);
-- a word split across the halves (الـ / ـسوداء) is joined. Contentless:
-- a match gives the verse's id.
CREATE VIRTUAL TABLE verse_fts USING fts5 (text, plain, content='', tokenize='unicode61');
"""


def write_pack(path, diwan, poet, poems, built):
    if os.path.exists(path):
        os.remove(path)
    db = sqlite3.connect(path)
    db.execute('PRAGMA page_size = 4096')
    db.executescript(SCHEMA)
    meta = {
        'format': str(FORMAT), 'id': diwan['id'], 'title': diwan['title'],
        'poet': poet['name'], 'died_ah': str(poet['diedAh'] or ''),
        'died_ce': str(poet['diedCe'] or ''), 'era': poet['era'], 'built': built,
    }
    db.executemany('INSERT INTO meta VALUES (?, ?)', meta.items())
    sources = {}
    verse_id = 0
    marked = verses = 0
    ids = []  # (poem id, verse id, sadr) of every verse, for the commentaries
    for n, poem in enumerate(poems, 1):
        skey = (poem.source, poem.ref, poem.version, poem.work)
        if skey not in sources:
            sources[skey] = len(sources) + 1
            db.execute('INSERT INTO source VALUES (?, ?, ?, ?, ?, ?)',
                       (sources[skey], 'ويكي مصدر' if poem.source == 'wikisource' else 'OpenITI',
                        poem.licence, poem.ref, poem.version, poem.work))
        db.execute('INSERT INTO poem VALUES (?, ?, ?, ?)',
                   (n, poem.title, sources[skey], len(poem.verses)))
        rows, fts = [], []
        for sadr, ajuz in poem.verses:
            verse_id += 1
            rows.append((verse_id, n, sadr, ajuz))
            ids.append((n, verse_id, sadr))
            text = join_halves(sadr, ajuz)
            fts.append((verse_id, text, search_form(text)))
            letters, with_marks = letter_counts(sadr + ' ' + ajuz)
            verses += 1
            if letters and with_marks / letters >= MARKED_VERSE:
                marked += 1
        db.executemany('INSERT INTO verse VALUES (?, ?, ?, ?)', rows)
        db.executemany('INSERT INTO verse_fts (rowid, text, plain) VALUES (?, ?, ?)', fts)
    db.execute("INSERT INTO verse_fts (verse_fts) VALUES ('optimize')")
    db.commit()
    db.execute('VACUUM')
    db.close()
    gz = path + '.gz'
    with open(path, 'rb') as src, gzip.GzipFile(gz, 'wb', compresslevel=9, mtime=0) as dst:
        shutil.copyfileobj(src, dst)
    raw = os.path.getsize(path)
    os.remove(path)
    with open(gz, 'rb') as f:
        digest = hashlib.sha256(f.read()).hexdigest()
    return {'bytes': os.path.getsize(gz), 'rawBytes': raw, 'sha256': digest,
            'verses': verses, 'marked': marked, 'sources': sorted(s[:3] for s in sources),
            'ids': ids}


def _gzip(path):
    """The file gzipped beside itself, removed; (bytes, sha256) of the
    gzip."""
    gz = path + '.gz'
    with open(path, 'rb') as src, gzip.GzipFile(gz, 'wb', compresslevel=9, mtime=0) as dst:
        shutil.copyfileobj(src, dst)
    os.remove(path)
    with open(gz, 'rb') as f:
        digest = hashlib.sha256(f.read()).hexdigest()
    return os.path.getsize(gz), digest


# ---------------------------------------------------------------- commentaries

COMMENTARY_SCHEMA = """
CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT) WITHOUT ROWID;
-- The commentary of a verse of the diwan, by the ids of the diwan's pack.
CREATE TABLE comment (
  verse_id INTEGER PRIMARY KEY, poem_id INTEGER NOT NULL, text TEXT NOT NULL);
CREATE INDEX comment_poem ON comment (poem_id);
"""


def read_commentaries(cache, selection, cleaner):
    """version uri -> {'book', 'info', 'version', 'poems'}: each commentary
    used, read with commentary.extract."""
    import commentary
    rules = selection.get('commentaries', {})
    man = openiti.manifest(cache)
    by_uri = {v['versionUri']: v for v in man['versions']}
    out = {}
    for book, uri in rules.get('versions', {}).items():
        v = by_uri.get(uri)
        if not v or book not in rules['books']:
            continue
        result = commentary.extract(os.path.join(cache, 'openiti', v['file']),
                                    rules.get('frontMatter', {}).get(book),
                                    rules.get('corrections', {}).get(book))
        out[uri] = {'book': book, 'info': rules['books'][book], 'meta': v,
                    'version': f'OpenITI {man["release"]} {uri} sha256:{v["sha256"][:16]}',
                    'poems': result['poems'], 'quoted': result['quoted']}
    # The poet's verses taken for quotations, put back by the evidence of
    # the other commentaries of the same poets (as read, before this step).
    read = {uri: [p['verses'][:] for p in c['poems']] for uri, c in out.items()}
    for uri, c in out.items():
        poets = set(c['info']['poets'])
        references = [verses for other, poems in read.items() if other != uri and
                      poets & set(out[other]['info']['poets']) for verses in poems]
        c['restored'], c['restoredExamples'] = commentary.restore(c['poems'], references)
    footnoted = set(rules.get('footnoteNumbers', {}).get('books', []))
    for c in out.values():
        for p in c['poems']:
            p['comments'] = [cleaner.comment(t, c['book'] in footnoted) for t in p['comments']]
    return out


def add_diwan_sources(poets, commentaries, selection, report):
    """A commentary found to hold the poet's diwan more fully than the
    sources gives its poems to the diwan (they are deduplicated with the
    rest as any other book)."""
    for key, rule in selection.get('commentaries', {}).get('diwanSources', {}).items():
        c = commentaries.get(rule['version'])
        if not c or key not in poets:
            continue
        work = f'«{c["info"]["work"]}» {_of(c["info"]["commentator"])}'
        poems = [Poem(p['title'], p['verses'], 'openiti', rule['version'], c['version'],
                      OPENITI_LICENCE, work) for p in c['poems']]
        poems = [p for p in poems if p.verses]
        poets[key]['books'].append({'title': None, 'poems': poems, 'minor': False,
                                    'book': c['book']})
        report['diwanFromCommentary'][key] = {
            'version': rule['version'], 'verses': sum(len(p.verses) for p in poems)}


def _of(name):
    """«ل» before a name: للواحدي، لأبي العلاء المعري."""
    if name.startswith('ال'):
        return 'ل' + name[1:]
    if name.startswith('أبو '):
        return 'لأبي ' + name[4:]
    return 'لـ' + name


def link_commentary(c, key, ids, poets_of_book, matchers):
    """verse id -> (poem id, commentary) for the poems of commentary [c]
    that are the poet's: each of its poems goes to the poet (of those the
    commentary covers) whose diwan holds most of its first verses."""
    import commentary
    links = {}
    for poem in c['poems']:
        best, hits = None, 0
        for other in poets_of_book:
            m = matchers.get(other)
            if not m:
                continue
            h = sum(1 for s, _ in poem['verses'][:8]
                    if m[0].find(commentary.sadr_key(s)) is not None)
            if h > hits:
                best, hits = other, h
        if best != key:
            continue
        m, rows = matchers[key]
        for (sadr, _), text in zip(poem['verses'], poem['comments']):
            if not text.strip():
                continue
            n = m.find(commentary.sadr_key(sadr))
            if n is None:
                continue
            poem_id, verse_id, _ = rows[n]
            if verse_id not in links:
                links[verse_id] = (poem_id, text.strip())
    return links


def write_commentary(path, pack, diwan, poet, c, links, built):
    if os.path.exists(path):
        os.remove(path)
    db = sqlite3.connect(path)
    db.execute('PRAGMA page_size = 4096')
    db.executescript(COMMENTARY_SCHEMA)
    meta = {
        'format': str(FORMAT), 'id': pack, 'diwan': diwan['id'], 'work': c['info']['work'],
        'commentator': c['info']['commentator'], 'died_ah': str(c['info']['diedAh']),
        'poet': poet['name'], 'source': c['version'], 'licence': OPENITI_LICENCE,
        'built': built,
    }
    db.executemany('INSERT INTO meta VALUES (?, ?)', meta.items())
    db.executemany('INSERT INTO comment VALUES (?, ?, ?)',
                   [(v, p, t) for v, (p, t) in sorted(links.items())])
    db.commit()
    db.execute('VACUUM')
    db.close()
    return _gzip(path)


def licence_of(sources):
    names = {s for s, _, _ in sources}
    if names == {'wikisource'}:
        return WIKISOURCE_LICENCE
    if names == {'openiti'}:
        return OPENITI_LICENCE
    return f'{OPENITI_LICENCE} (OpenITI) + {WIKISOURCE_LICENCE} (ويكي مصدر)'


CATALOG = """
CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT) WITHOUT ROWID;
-- kunya: the poet's kunya when the name shown is not it («أبو الطيب»).
CREATE TABLE poet (
  id INTEGER PRIMARY KEY, name TEXT NOT NULL, kunya TEXT, died_ah INTEGER,
  died_ce INTEGER, era TEXT NOT NULL);
-- url: where the pack is downloaded from (null for the core, bundled);
-- pack_bytes and pack_sha256 are of the gzip, for checking a download.
CREATE TABLE diwan (
  id INTEGER PRIMARY KEY, pack TEXT NOT NULL UNIQUE, poet_id INTEGER NOT NULL,
  title TEXT NOT NULL, poems INTEGER NOT NULL, verses INTEGER NOT NULL,
  marked_verses INTEGER NOT NULL, pack_bytes INTEGER NOT NULL, pack_sha256 TEXT NOT NULL,
  url TEXT, core INTEGER NOT NULL, licence TEXT NOT NULL, attribution TEXT NOT NULL);
-- The commentaries of a diwan: the one best keyed to its verses has a pack
-- (always downloaded, never bundled); the others are listed, pack null.
CREATE TABLE commentary (
  id INTEGER PRIMARY KEY, diwan_id INTEGER NOT NULL, work TEXT NOT NULL,
  commentator TEXT NOT NULL, died_ah INTEGER NOT NULL, verses_linked INTEGER NOT NULL,
  pack TEXT UNIQUE, pack_bytes INTEGER, pack_sha256 TEXT, url TEXT,
  licence TEXT NOT NULL, source TEXT NOT NULL);
CREATE INDEX commentary_diwan ON commentary (diwan_id);
CREATE TABLE poem (
  diwan_id INTEGER NOT NULL, id INTEGER NOT NULL, title TEXT NOT NULL,
  first_sadr TEXT NOT NULL, first_ajuz TEXT NOT NULL, PRIMARY KEY (diwan_id, id))
  WITHOUT ROWID;
CREATE INDEX diwan_poet ON diwan (poet_id);
"""


def attribution_of(sources):
    by = defaultdict(list)
    for source, ref, version in sources:
        by[source].append(ref)
    parts = []
    if by.get('openiti'):
        parts.append(f'OpenITI (الإصدار 2025.1.9، {OPENITI_LICENCE}): ' + '، '.join(sorted(set(by['openiti']))))
    if by.get('wikisource'):
        refs = sorted(set(by['wikisource']))
        shown = '، '.join(refs[:5]) + (f' و{len(refs) - 5} صفحة أخرى' if len(refs) > 5 else '')
        parts.append(f'ويكي مصدر ({WIKISOURCE_LICENCE}): ' + shown)
    return '؛ '.join(parts)


def pack_id(poet):
    key = poet['key']
    if key.startswith('ws:'):
        return 'ws-' + hashlib.sha1(key.encode()).hexdigest()[:10]
    return re.sub(r'[^0-9A-Za-z]', '', key).lower()


def build(cache, packs_dir, assets_dir, selection):
    import datetime
    # The date the packs carry is the release's, so that a pack built again
    # from the same sources is the same file, byte for byte.
    built = selection['release'].get('built') or datetime.date.today().isoformat()
    report = {'openitiUnreadable': [], 'wikisourceNoPoet': [], 'wikisourceEmptyBooks': [],
              'poetMatches': [], 'wikisourceOnlyPoets': [], 'undatedPoets': [],
              'diedTooLate': [], 'duplicates': 0, 'duplicatesBySource': Counter(),
              'diwanFromCommentary': {}, 'commentaries': [], 'repeatedVerses': 0}
    op = openiti_poets(cache, selection, report)
    wp = wikisource_poets(cache, selection, report)
    poets = merge(op, wp, selection, report)
    import clean
    commentary_cleaner, diwan_cleaner = clean.Cleaner(), clean.Cleaner()
    commentaries = read_commentaries(cache, selection, commentary_cleaner)
    add_diwan_sources(poets, commentaries, selection, report)
    for poet in poets.values():
        for book in poet['books']:
            for poem in book['poems']:
                poem.title = diwan_cleaner.title(poem.title)
                poem.verses = [v for v in (diwan_cleaner.verse(s, a) for s, a in poem.verses)
                               if v[0] or v[1]]
            book['poems'] = [p for p in book['poems'] if p.verses]
    report['cleanedDiwans'] = diwan_cleaner.report()
    report['cleanedCommentaries'] = commentary_cleaner.report()
    report['commentaryRestored'] = {c['book']: {'verses': c['restored'],
                                                'examples': c['restoredExamples']}
                                    for c in commentaries.values()}
    release = selection['release']
    published = read_json(os.path.join(TOOL_DIR, 'published.json'))['packs']

    def url_of(file, digest):
        """Where a pack is downloaded from: the release that already holds
        these very bytes, or the new one."""
        was = published.get(file)
        tag = was['tag'] if was and was['sha256'] == digest else release['tag']
        return f'https://github.com/{release["repo"]}/releases/download/{tag}/{file}'

    os.makedirs(packs_dir, exist_ok=True)
    for f in os.listdir(packs_dir):
        if f.endswith('.db.gz'):
            os.remove(os.path.join(packs_dir, f))
    core = set(selection['core'])
    catalog_rows = []
    totals = Counter()
    ordered = sorted(poets.items(), key=lambda kv: ((kv[1]['diedAh'] or 0), kv[1]['name']))
    written = {}
    for key, poet in ordered:
        title, poems = dedupe(poet, report)
        if not poems:
            continue
        diwan = {'id': pack_id(poet), 'title': title or f'ديوان {poet["name"]}'}
        info = write_pack(os.path.join(packs_dir, diwan['id'] + '.db'), diwan, poet, poems, built)
        for poem in poems:
            totals[poem.source + 'Poems'] += 1
            totals[poem.source + 'Verses'] += len(poem.verses)
        totals['verses'] += info['verses']
        totals['marked'] += info['marked']
        info['commentaries'] = []
        catalog_rows.append((poet, diwan, poems, info, key in core))
        written[key] = (poet, diwan, info)
    missing_core = core - {r[0]['key'] for r in catalog_rows}

    # The commentaries, keyed to the verses of the diwans just written: the
    # best linked one of each diwan gets a pack.
    import commentary as cm
    matchers = {key: (cm.Matcher([cm.sadr_key(s) for _, _, s in info['ids']]), info['ids'])
                for key, (_, _, info) in written.items()}
    by_poet = defaultdict(list)
    for uri, c in commentaries.items():
        for key in c['info']['poets']:
            if key in written:
                links = link_commentary(c, key, None, c['info']['poets'], matchers)
                by_poet[key].append((len(links), uri, links))
    preferred = selection['commentaries'].get('preferred', {})
    for key, found in by_poet.items():
        poet, diwan, info = written[key]
        found.sort(key=lambda x: -x[0])
        # The commentary preferred for the diwan keeps its pack on a near tie.
        rule = preferred.get(key)
        if rule:
            best = found[0][0]
            for n, (count, uri, _) in enumerate(found):
                if commentaries[uri]['book'] == rule['book'] and count >= rule['share'] * best:
                    found.insert(0, found.pop(n))
                    break
        for rank, (count, uri, links) in enumerate(found):
            c = commentaries[uri]
            row = {'work': c['info']['work'], 'commentator': c['info']['commentator'],
                   'diedAh': c['info']['diedAh'], 'linked': count, 'source': c['version'],
                   'pack': None, 'bytes': None, 'sha256': None, 'url': None}
            if rank == 0 and count:
                slug = re.sub(r'^\d+', '', c['book'].split('.')[0]).lower()
                pack = f'{diwan["id"]}.sharh-{slug}'
                size, digest = write_commentary(os.path.join(packs_dir, pack + '.db'), pack,
                                                diwan, poet, c, links, built)
                row.update(pack=pack, bytes=size, sha256=digest,
                           url=url_of(pack + '.db.gz', digest))
            info['commentaries'].append(row)
            report['commentaries'].append({'poet': poet['name'], 'diwan': diwan['id'],
                                           'verses': info['verses'], **row})

    # The catalog.
    os.makedirs(assets_dir, exist_ok=True)
    cat_path = os.path.join(assets_dir, 'catalog.db')
    if os.path.exists(cat_path):
        os.remove(cat_path)
    db = sqlite3.connect(cat_path)
    db.executescript(CATALOG)
    db.executemany('INSERT INTO meta VALUES (?, ?)', {
        'format': str(FORMAT), 'built': built,
        'openiti': 'OpenITI release 2025.1.9, doi:10.5281/zenodo.17767721, ' + OPENITI_LICENCE,
        'wikisource': 'ويكي مصدر العربية، ' + WIKISOURCE_LICENCE,
    }.items())
    poet_ids = {}
    for n, (poet, diwan, poems, info, is_core) in enumerate(catalog_rows, 1):
        pid = poet_ids.setdefault(poet['key'], len(poet_ids) + 1)
        if pid == len(poet_ids):
            db.execute('INSERT OR IGNORE INTO poet VALUES (?, ?, ?, ?, ?, ?)',
                       (pid, poet['name'], selection.get('poetKunyas', {}).get(poet['key']),
                        poet['diedAh'], poet['diedCe'], poet['era']))
        db.execute('INSERT INTO diwan VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
                   (n, diwan['id'], pid, diwan['title'], len(poems), info['verses'],
                    info['marked'], info['bytes'], info['sha256'],
                    None if is_core else url_of(diwan['id'] + '.db.gz', info['sha256']),
                    int(is_core), licence_of(info['sources']), attribution_of(info['sources'])))
        for c in info['commentaries']:
            db.execute('INSERT INTO commentary (diwan_id, work, commentator, died_ah, '
                       'verses_linked, pack, pack_bytes, pack_sha256, url, licence, source) '
                       'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
                       (n, c['work'], c['commentator'], c['diedAh'], c['linked'], c['pack'],
                        c['bytes'], c['sha256'], c['url'], OPENITI_LICENCE, c['source']))
        db.executemany('INSERT INTO poem VALUES (?, ?, ?, ?, ?)', [
            (n, i, p.title, p.verses[0][0], p.verses[0][1]) for i, p in enumerate(poems, 1)])
    db.commit()
    db.execute('VACUUM')
    db.close()
    with_poems = os.path.getsize(cat_path)

    # The poems' titles and first verses make the catalog some forty times
    # larger: they stay in the packs, and the catalog bundled is without
    # them (selection.json, catalogPoems, keeps them).
    if not selection.get('catalogPoems'):
        s = sqlite3.connect(cat_path)
        s.execute('DROP TABLE poem')
        s.commit()
        s.execute('VACUUM')
        s.close()
    without_poems = os.path.getsize(cat_path)

    core_dir = os.path.join(assets_dir, 'core')
    if os.path.exists(core_dir):
        shutil.rmtree(core_dir)
    os.makedirs(core_dir)
    core_bytes = 0
    core_rows = []
    for poet, diwan, poems, info, is_core in catalog_rows:
        if is_core:
            shutil.copy(os.path.join(packs_dir, diwan['id'] + '.db.gz'), core_dir)
            core_bytes += info['bytes']
            core_rows.append((poet['name'], diwan['title'], len(poems), info['verses'],
                              info['marked'], info['bytes']))

    # What the release holds: every pack that is not bundled, with its
    # licence, size and checksum.
    assets = []
    for poet, diwan, poems, info, is_core in catalog_rows:
        if not is_core:
            assets.append({'file': diwan['id'] + '.db.gz', 'kind': 'diwan',
                           'title': diwan['title'], 'poet': poet['name'],
                           'licence': licence_of(info['sources']), 'bytes': info['bytes'],
                           'sha256': info['sha256']})
        for c in info['commentaries']:
            if c['pack']:
                assets.append({'file': c['pack'] + '.db.gz', 'kind': 'commentary',
                               'title': c['work'], 'poet': poet['name'],
                               'commentator': c['commentator'], 'licence': OPENITI_LICENCE,
                               'bytes': c['bytes'], 'sha256': c['sha256']})
    for a in assets:
        a['tag'] = url_of(a['file'], a['sha256']).split('/')[-2]
    write_json(os.path.join(packs_dir, 'release.json'), {
        'tag': release['tag'], 'base': release['base'], 'built': built, 'assets': assets})
    # The packs the new release must hold.
    with open(os.path.join(packs_dir, 'release-new.txt'), 'w', encoding='utf-8',
              newline='\n') as f:
        f.write(''.join(os.path.abspath(os.path.join(packs_dir, a['file'])) + '\n'
                        for a in assets if a['tag'] == release['tag']))

    summary = {
        'poets': len({r[0]['key'] for r in catalog_rows}), 'diwans': len(catalog_rows),
        'releaseAssets': len(assets), 'releaseBytes': sum(a['bytes'] for a in assets),
        'newInRelease': [a['file'] for a in assets if a['tag'] == release['tag']],
        'commentaryPacks': [(a['file'], a['bytes']) for a in assets if a['kind'] == 'commentary'],
        'poems': sum(len(r[2]) for r in catalog_rows), 'verses': totals['verses'],
        'markedVerses': totals['marked'],
        'bySource': {k: v for k, v in totals.items() if k.startswith(('openiti', 'wikisource'))},
        'packsBytes': sum(r[3]['bytes'] for r in catalog_rows),
        'catalogBytes': with_poems, 'catalogBytesWithoutPoems': without_poems,
        'coreBytes': core_bytes, 'core': core_rows, 'coreMissing': sorted(missing_core),
        'duplicates': report['duplicates'], 'repeatedVerses': report['repeatedVerses'],
        'duplicatesBySource': dict(report['duplicatesBySource']),
    }
    report['duplicatesBySource'] = dict(report['duplicatesBySource'])
    write_json(os.path.join(packs_dir, 'report.json'), {'summary': summary, **report})
    report['commentaryVersions'] = [
        {'versionUri': uri, 'sha256': c['meta']['sha256'], 'path': c['meta']['path']}
        for uri, c in sorted(commentaries.items())]
    write_json(os.path.join(TOOL_DIR, 'sources.lock.json'), lock(cache, report))
    print_summary(summary, report, catalog_rows)


def lock(cache, report):
    """What was taken, exactly: OpenITI versions with their checksums,
    Wikisource pages with their revisions."""
    man = wikisource.manifest(cache)
    return {
        'openiti': {'release': openiti.manifest(cache)['release'],
                    'versions': report['openitiVersions'],
                    'commentaries': report['commentaryVersions']},
        'wikisource': {
            'pages': [{'title': p['title'], 'revid': p['revid']} for p in man['poems']],
            'books': [{'index': b['index'], 'pages': [{'page': e['page'], 'revid': e['revid']}
                                                       for e in b['pages']]}
                      for b in man['books']],
        },
    }


def print_summary(summary, report, rows):
    print('poets', summary['poets'], 'diwans', summary['diwans'], 'poems', summary['poems'],
          'verses', summary['verses'], 'marked', summary['markedVerses'])
    print('by source', summary['bySource'])
    print('duplicates removed', summary['duplicates'], summary['duplicatesBySource'])
    print('packs', summary['packsBytes'], 'catalog', summary['catalogBytes'],
          'without poems', summary['catalogBytesWithoutPoems'])
    print('core', summary['coreBytes'], 'missing', summary['coreMissing'])
    for r in summary['core']:
        print('  core', r)
    for key in ('openitiUnreadable', 'wikisourceNoPoet', 'wikisourceEmptyBooks',
                'wikisourceOnlyPoets', 'undatedPoets', 'diedTooLate', 'poetMatches'):
        print(key, report[key][:60])
