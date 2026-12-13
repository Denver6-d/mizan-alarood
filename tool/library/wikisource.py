"""Arabic Wikisource through the MediaWiki API: finding the poems and the
transcribed diwans the library may take, fetching them in batches with
their revision ids, and reading poems out of their wikitext."""
import os
import re

from common import read_json, tidy, write_json

BATCH = 50


class Api:
    def __init__(self, http, url):
        self.http = http
        self.url = url

    def query(self, **params):
        params.update(format='json', formatversion=2, maxlag=5)
        # Batches of titles go in the body: in the URL they are too long.
        return self.http.get_json(self.url, params, post='titles' in params)

    def all(self, **params):
        """Every result of a query, following its continuation."""
        params = dict(params)
        while True:
            r = self.query(**params)
            yield r
            if 'continue' not in r:
                return
            params.update(r['continue'])

    def pages(self, titles, **params):
        """The pages of [titles] (in batches), with what [params] asks."""
        out = {}
        titles = list(dict.fromkeys(titles))
        for i in range(0, len(titles), BATCH):
            for r in self.all(action='query', titles='|'.join(titles[i:i + BATCH]), **params):
                for p in r.get('query', {}).get('pages', []):
                    page = out.setdefault(p['title'], {})
                    for key, value in p.items():
                        if isinstance(value, list) and isinstance(page.get(key), list):
                            page[key] = page[key] + value
                        else:
                            page[key] = value
        return out


# ---------------------------------------------------------------- wikitext

_HEADER = re.compile(r'\{\{\s*ترويسة(.*?)\}\}', re.S)


def header_params(text):
    m = _HEADER.search(text)
    if not m:
        return {}
    params = {}
    for part in re.split(r'\n\s*\|', '\n' + m.group(1).lstrip('|')):
        if '=' in part:
            key, value = part.split('=', 1)
            params[key.strip(' |\n')] = value.strip()
    return params


def _source_of(params):
    return params.get('المصدر') or params.get('مصدر') or ''


def _template_spans(text, name):
    """(start, end) of each {{name|...}}, nested braces counted."""
    spans = []
    for m in re.finditer(r'\{\{\s*' + re.escape(name) + r'\s*\|', text):
        depth, i = 0, m.start()
        while i < len(text) - 1:
            pair = text[i:i + 2]
            if pair == '{{':
                depth += 1
                i += 2
                continue
            if pair == '}}':
                depth -= 1
                i += 2
                if depth == 0:
                    spans.append((m.start(), i, m.end()))
                    break
                continue
            i += 1
    return spans


_REF = re.compile(r'<ref[^>/]*>.*?</ref>|<ref[^>]*/>', re.S)
_COMMENT = re.compile(r'<!--.*?-->', re.S)
_NOINCLUDE = re.compile(r'<noinclude>.*?</noinclude>', re.S)
_SECTION = re.compile(r'<section[^>]*/>')
_TAG = re.compile(r'<[^>]+>')
_LINK = re.compile(r'\[\[(?:[^\]|]*\|)?([^\]]*)\]\]')
_EXTLINK = re.compile(r'\[https?://[^\s\]]+\s*([^\]]*)\]')
_INVISIBLE = re.compile('[​-‏‪-‮⁦-⁩﻿­]')


def clean(text):
    """Wiki markup out of a line of verse: links, bold, tags, invisible
    formatting characters, templates left over."""
    text = _LINK.sub(r'\1', text)
    text = _EXTLINK.sub(r'\1', text)
    text = text.replace("'''", '').replace("''", '')
    text = _TAG.sub('', text)
    text = re.sub(r'\{\{[^{}]*\}\}', '', text)
    text = _INVISIBLE.sub('', text).replace(' ', ' ')
    return tidy(text)


def _drop_kashida(half, keep_start, keep_end):
    """Tatweel drawn out for justification («مـــا») is dropped; one at the
    edge of a half, where a word is split across the halves, is kept."""
    out = re.sub('ـ+', '', half)
    if keep_start and half.lstrip().startswith('ـ'):
        out = 'ـ' + out.lstrip()
    if keep_end and half.rstrip().endswith('ـ'):
        out = out.rstrip() + 'ـ'
    return out


_TYPO = re.compile(r'[A-Za-z\[\]]')


def _half(text, keep_start, keep_end):
    # Latin letters in a line of Arabic verse are typing slips («كُلّz»);
    # brackets mark words an editor restored, and the words stay.
    return _drop_kashida(tidy(_TYPO.sub('', clean(text))), keep_start, keep_end)


def verse_of(line, separator):
    """(sadr, ajuz) of a line of verse. Templates in it are dropped with
    what they hold: in a diwan of replies the other poet's verses, quoted,
    are set in {{أحمر|...}}."""
    if separator not in line:
        bare = re.sub(r'\{\{[^{}]*\}\}', '', line)
        if separator == '\\\\' and bare.count('|') == 1:
            # A bar typed where the template wants \\.
            return verse_of(bare, '|')
        half = _half(line, False, False)
        return (half, '') if half else None
    sadr, ajuz = line.split(separator, 1)
    sadr = _half(sadr, False, True)
    ajuz = _half(ajuz.replace(separator, ' '), True, False)
    if not sadr and not ajuz:
        return None
    return (sadr, ajuz)


def unwrap(text):
    """Templates around text ({{أحمر|...}}) taken off, the text kept."""
    for _ in range(4):
        text = re.sub(r'\{\{[^{}|]*\|([^{}]*)\}\}', r'\1', text)
    return clean(text)


def poems_of(text, default_title=''):
    """The poems of a piece of wikitext: {{عنوان|...}} starts a poem,
    {{أبيات|...}} (halves split by \\\\) and lines 'a ** b' are its verses;
    variants in <ref>, comments and page furniture are dropped; a line of
    prose between verses ends a poem (and may title the next)."""
    text = _NOINCLUDE.sub('', text)
    text = _COMMENT.sub('', _REF.sub('', text))
    text = _SECTION.sub('', text)
    text = _HEADER.sub('', text)
    events = []
    for start, end, body in _template_spans(text, 'أبيات'):
        events.append((start, end, 'verses', text[body:end - 2]))
    for name in ('عنوان', 'وسط'):
        for start, end, body in _template_spans(text, name):
            events.append((start, end, 'title', text[body:end - 2]))
    events.sort()
    # Lines outside the templates: 'a ** b' verses, or prose.
    outside = []
    last = 0
    for start, end, _, _ in events:
        outside.append((last, text[last:start]))
        last = end
    outside.append((last, text[last:]))
    for offset, chunk in outside:
        pos = offset
        for line in chunk.split('\n'):
            stripped = line.strip()
            if ' ** ' in stripped:
                events.append((pos, pos, 'star', stripped))
            elif stripped and not stripped.startswith(('{{', '}}', '[[تصنيف', '[[Category', '__', '{|', '|')):
                prose = clean(stripped)
                if prose:
                    events.append((pos, pos, 'prose', prose))
            pos += len(line) + 1
    events.sort(key=lambda e: e[0])

    poems = []
    current = {'title': default_title, 'verses': []}

    def start(title=''):
        nonlocal current
        if current['verses']:
            poems.append(current)
        current = {'title': title, 'verses': []}

    for _, _, kind, body in events:
        if kind == 'title':
            start(unwrap(body).strip('() '))
        elif kind == 'verses':
            for line in body.split('\n'):
                if '|' in line and '\\\\' not in line and '=' in line.split('|')[0]:
                    continue  # a parameter of the template, not a verse
                verse = verse_of(line, '\\\\')
                if verse:
                    current['verses'].append(verse)
        elif kind == 'star':
            verse = verse_of(body, '**')
            if verse:
                current['verses'].append(verse)
        elif kind == 'prose':
            if current['verses']:
                start(body if len(body) < 80 else '')
            elif not current['title'] and len(body) < 80:
                current['title'] = body
    start()
    return poems


# ---------------------------------------------------------------- poets

_DIED_AH = re.compile(r'^تصنيف:وفيات (\d+) هـ$')
_DIED_CE = re.compile(r'^تصنيف:وفيات (\d+)$')
_DIED_PARAM = re.compile(r'\|\s*سنة الوفاة\s*=\s*([0-9]+)')


def death_of(author_page):
    """(died AH, died CE) from an author page's categories, or its
    template; None where not given."""
    ah = ce = None
    for c in author_page.get('categories', []):
        title = c['title']
        m = _DIED_AH.match(title)
        if m:
            ah = int(m.group(1))
        m = _DIED_CE.match(title)
        if m:
            ce = int(m.group(1))
    if ce is None:
        content = _content(author_page)
        m = _DIED_PARAM.search(content or '')
        if m:
            ce = int(m.group(1))
    return ah, ce


def _content(page):
    revisions = page.get('revisions') or []
    if not revisions:
        return None
    return revisions[0].get('slots', {}).get('main', {}).get('content')


def _rev(page):
    revisions = page.get('revisions') or []
    if not revisions:
        return None
    r = revisions[0]
    return {'revid': r.get('revid'), 'timestamp': r.get('timestamp')}


# ---------------------------------------------------------------- fetch

def fetch(cache, selection, http):
    if not http.contact:
        raise SystemExit('--contact (a URL that identifies the project) is required for Wikisource')
    rules = selection['wikisource']
    api = Api(http, rules['api'])
    root = os.path.join(cache, 'wikisource')
    os.makedirs(root, exist_ok=True)
    unknown = rules['unknownSourceCategory']

    # 1. Every poem page, and whether it is tagged as of unknown source.
    poem_pages = {}
    for r in api.all(action='query', generator='categorymembers',
                     gcmtitle=rules['poemCategory'], gcmnamespace=0, gcmlimit=500,
                     prop='categories', cllimit='max', clcategories=unknown):
        for p in r.get('query', {}).get('pages', []):
            tagged = poem_pages.get(p['title'], False) or bool(p.get('categories'))
            poem_pages[p['title']] = tagged
    print(f'wikisource: {len(poem_pages)} poem pages, '
          f'{sum(poem_pages.values())} tagged as of unknown source', flush=True)

    # 2. Of the tagged ones, those whose wikitext names a source.
    cited = set()
    for term in ('insource:"المصدر"', 'insource:"مصدر"'):
        for r in api.all(action='query', list='search', srnamespace=0, srlimit=500,
                         srsearch=f'{term} incategory:"{rules["poemCategory"][6:]}"',
                         srprop=''):
            cited.update(x['title'] for x in r['query']['search'])
    candidates = [t for t, tagged in poem_pages.items()
                  if (not tagged or t in cited) and t not in rules['notPoetry']]
    print(f'wikisource: {len(candidates)} candidate poem pages '
          f'({sum(not poem_pages[t] for t in candidates)} untagged, '
          f'{sum(poem_pages[t] for t in candidates)} tagged citing a source)', flush=True)

    pages = api.pages(candidates, prop='revisions|categories',
                      rvprop='ids|timestamp|content', rvslots='main', cllimit='max')

    kept = []
    rejected = {}
    for title, page in sorted(pages.items()):
        content = _content(page) or ''
        params = header_params(content)
        source = _source_of(params)
        if title in rules['excludePages']:
            rejected[title] = rules['excludePages'][title]
            continue
        if any(bad in source for bad in rules['excludedSources']):
            rejected[title] = f'source excluded: {source[:80]}'
            continue
        if poem_pages.get(title) and not source:
            rejected[title] = 'unknown source, no source named'
            continue
        poet = (params.get('مؤلف') or '').strip()
        poet = _LINK.sub(r'\1', poet).replace('مؤلف:', '')
        if not poet:
            # A link to the poet's author page, as navigation templates give.
            m = re.search(r'\[\[\s*مؤلف:([^\]|]+)', content)
            poet = m.group(1) if m else ''
        # Else a poet's category, one named after an author page (below).
        poet = tidy(poet) or None
        kept.append({
            'title': title, 'pageid': page.get('pageid'), **(_rev(page) or {}),
            'poet': poet, 'source': source,
            'categories': [c['title'] for c in page.get('categories', [])],
        })
        write_json(os.path.join(root, 'pages', f'{page["pageid"]}.json'),
                   {'title': title, 'revision': _rev(page), 'content': content})

    # 3. The transcribed books: their index, their pages with proofreading
    #    level, and the subpages that place their sections.
    books = []
    for book in rules['books']:
        index = api.pages([book['index']], prop='revisions', rvprop='ids|timestamp|content',
                          rvslots='main')[book['index']]
        prefix = book['index'].split(':', 1)[1] + '/'
        titles = []
        for r in api.all(action='query', list='allpages', apnamespace=104, apprefix=prefix,
                         aplimit=500):
            titles += [p['title'] for p in r['query']['allpages']]
        bpages = api.pages(titles, prop='revisions|proofread', rvprop='ids|timestamp|content',
                           rvslots='main')
        entries = []
        for t, p in bpages.items():
            number = int(re.search(r'/(\d+)$', t).group(1))
            quality = p.get('proofread', {}).get('quality')
            write_json(os.path.join(root, 'pages', f'{p["pageid"]}.json'),
                       {'title': t, 'revision': _rev(p), 'content': _content(p) or ''})
            entries.append({'title': t, 'pageid': p['pageid'], 'page': number,
                            'quality': quality, **(_rev(p) or {})})
        entries.sort(key=lambda e: e['page'])
        subpages = []
        if book.get('root'):
            sub_titles = []
            for r in api.all(action='query', list='allpages', apnamespace=0,
                             apprefix=book['root'] + '/', aplimit=500):
                sub_titles += [p['title'] for p in r['query']['allpages']]
            subs = api.pages(sub_titles, prop='revisions', rvprop='ids|timestamp|content',
                             rvslots='main')
            for t, p in sorted(subs.items()):
                subpages.append({'title': t, 'pageid': p['pageid'], **(_rev(p) or {}),
                                 'range': page_range(_content(p) or '')})
        books.append({**book, 'indexRevision': _rev(index), 'pages': entries,
                      'subpages': subpages})
        print(f'wikisource: {book["index"]}: {len(entries)} pages', flush=True)

    # 4. The poets: their author pages, for the dates of their deaths.
    names = {k['poet'] for k in kept if k['poet']} | {b['poet'] for b in rules['books']}
    for b in rules['books']:
        for sub in (b.get('subpages') or {}).values():
            if sub:
                names.add(sub['poet'])
    category_poets = {c[6:] for k in kept for c in k['categories']}
    authors = api.pages([f'مؤلف:{n}' for n in sorted(names | category_poets)],
                        prop='categories|revisions', cllimit='max', rvprop='ids|content',
                        rvslots='main')
    poets = {}
    for title, page in authors.items():
        if page.get('missing'):
            continue
        ah, ce = death_of(page)
        poets[title.split(':', 1)[1]] = {'pageid': page.get('pageid'), 'diedAh': ah,
                                         'diedCe': ce, **(_rev(page) or {})}
    for k in kept:
        if not k['poet']:
            named = [c[6:] for c in k['categories'] if c[6:] in poets]
            k['poet'] = named[0] if named else None

    write_json(os.path.join(root, 'manifest.json'), {
        'api': rules['api'], 'poems': kept, 'rejected': rejected, 'books': books,
        'poets': poets, 'requests': http.requests,
    })
    print(f'wikisource: kept {len(kept)} poem pages, rejected {len(rejected)}, '
          f'{len(books)} books, {len(poets)} author pages, {http.requests} requests', flush=True)


_PAGES_TEMPLATE = re.compile(r'\{\{\s*صفحات(.*?)\}\}', re.S)
_PAGES_TAG = re.compile(r'<pages([^>]*)/?>')


def page_range(content):
    """(from page, to page, from section, to section) of a subpage that
    transcludes part of a book."""
    m = _PAGES_TEMPLATE.search(content)
    if m:
        params = {}
        for part in m.group(1).split('|'):
            if '=' in part:
                k, v = part.split('=', 1)
                params[k.strip()] = v.strip()
        return {'from': _int(params.get('من')), 'to': _int(params.get('إلى')),
                'fromSection': params.get('من الفصل') or None,
                'toSection': params.get('إلى الفصل') or None}
    m = _PAGES_TAG.search(content)
    if m:
        attrs = dict(re.findall(r'(\w+)\s*=\s*"?([^"\s/]+)"?', m.group(1)))
        return {'from': _int(attrs.get('from')), 'to': _int(attrs.get('to')),
                'fromSection': attrs.get('fromsection'), 'toSection': attrs.get('tosection')}
    return None


def _int(value):
    try:
        return int(value)
    except (TypeError, ValueError):
        return None


def manifest(cache):
    return read_json(os.path.join(cache, 'wikisource', 'manifest.json'))


def page_content(cache, pageid):
    return read_json(os.path.join(cache, 'wikisource', 'pages', f'{pageid}.json'))['content']


_SECTION_SPAN = re.compile(r'<section begin="([^"]+)"\s*/>(.*?)<section end="\1"\s*/>', re.S)


def book_text(cache, book, first, last, from_section=None, to_section=None):
    """The text of pages [first]..[last] of a book, from a section of the
    first and to a section of the last, as a subpage transcludes them."""
    parts = []
    for entry in book['pages']:
        if entry['page'] < first or entry['page'] > last:
            continue
        text = _NOINCLUDE.sub('', page_content(cache, entry['pageid']))
        sections = _SECTION_SPAN.findall(text)
        if sections and (entry['page'] == first and from_section or
                         entry['page'] == last and to_section):
            names = [n for n, _ in sections]
            lo = names.index(from_section) if entry['page'] == first and from_section in names else 0
            hi = (names.index(to_section) if entry['page'] == last and to_section in names
                  else len(names) - 1)
            text = '\n'.join(body for _, body in sections[lo:hi + 1])
        parts.append(text)
    return '\n'.join(parts)
