"""OpenITI: choosing the diwans in the release metadata, downloading only
their files, and reading poems out of OpenITI mARkdown."""
import csv
import os
import re

from common import Http, read_json, sha256_file, tidy, write_json

csv.field_size_limit(1 << 30)


def _first(value):
    return value.split('::')[0].strip()


def _died(row):
    try:
        return int(row['date'])
    except ValueError:
        return None


def select(metadata_path, selection):
    """The versions to download: every version of every chosen book, with
    the poet each is by."""
    rules = selection['openiti']
    include = set(rules['includeBooks'])
    exclude = rules['excludeBooks']
    poet_of = rules['poetOfBook']
    commentaries = selection.get('commentaries', {}).get('books', {})
    chosen = []
    with open(metadata_path, encoding='utf-8') as f:
        for row in csv.DictReader(f, delimiter='\t'):
            if row['language'] != 'ara' or row['uncorrected_OCR'] == 'True':
                continue
            book = row['book']
            if book in commentaries:
                c = commentaries[book]
                chosen.append({
                    'kind': 'commentary', 'versionUri': row['version_uri'], 'book': book,
                    'status': row['status'], 'title': c['work'], 'poet': c['commentator'],
                    'diedAh': c['diedAh'], 'tags': row['tags'], 'path': row['local_path'],
                    'tokens': int(row['tok_length'] or 0),
                })
                continue
            if book in exclude:
                continue
            title = _first(row['title_ar'])
            if not (title.startswith('ديوان') or book in include):
                continue
            override = poet_of.get(book, {})
            died = override.get('diedAh', _died(row))
            if died is None or died > selection['maxDiedAh']:
                continue
            chosen.append({
                'versionUri': row['version_uri'],
                'book': book,
                'status': row['status'],
                'title': title,
                'poet': override.get('name') or _first(row['author_ar']),
                'diedAh': died,
                'tags': row['tags'],
                'path': row['local_path'],
                'tokens': int(row['tok_length'] or 0),
            })
    return chosen


def fetch(cache, selection, http):
    """Downloads the chosen files that are not in the cache yet, and writes
    the manifest of what was taken."""
    rules = selection['openiti']
    root = os.path.join(cache, 'openiti')
    meta = os.path.join(root, rules['metadataFile'])
    if not os.path.exists(meta):
        os.makedirs(root, exist_ok=True)
        with open(meta, 'wb') as f:
            f.write(http.get(rules['metadataUrl']))
    chosen = select(meta, selection)
    files = os.path.join(root, 'files')
    os.makedirs(files, exist_ok=True)
    for n, version in enumerate(chosen):
        target = os.path.join(files, os.path.basename(version['path']))
        if not os.path.exists(target):
            body = http.get(rules['rawBase'] + version['path'])
            with open(target + '.part', 'wb') as f:
                f.write(body)
            os.replace(target + '.part', target)
            print(f'openiti {n + 1}/{len(chosen)} {version["versionUri"]}', flush=True)
        version['file'] = os.path.relpath(target, root).replace(os.sep, '/')
        version['sha256'] = sha256_file(target)
        version['bytes'] = os.path.getsize(target)
    write_json(os.path.join(root, 'manifest.json'), {
        'release': rules['release'],
        'record': rules['zenodoRecord'],
        'versions': chosen,
    })
    return chosen


def manifest(cache):
    return read_json(os.path.join(cache, 'openiti', 'manifest.json'))


# ---------------------------------------------------------------- parsing

_PAGE = re.compile(r'[ \t]*PageV\d+P\d+[ \t]*')
_MILESTONE = re.compile(r'[ \t]*\bms\d+\b[ \t]*')
_METER = re.compile(r'^\s*البحر\s*:\s*')
# What a meter label is made of, the words of the meter and its form.
_METER_WORD = re.compile(
    r'^(?:مجزوء|مشطور|منهوك|مخلع|ال)?(?:طويل|مديد|بسيط|وافر|كامل|هزج|رجز|رمل|'
    r'سريع|منسرح|خفيف|مضارع|مقتضب|مجتث|متقارب|متدارك|محدث|خبب|دوبيت|موشح|'
    r'مواليا|كان وكان|قوما|سلسلة|تام|مجزوء|مشطور|منهوك|مخلع|البسيط|الرمل|'
    r'الرجز|الكامل|الوافر|الخفيف|السريع|المتقارب|المنسرح|الطويل|المديد|الهزج|'
    r'المتدارك|المجتث|المضارع|المقتضب|عمودية|حديث|شعر|تفعيلة|غير|معروف|'
    r'\d+)$')
_NUMBER = re.compile(r'^\s*\(?[\d٠-٩]+\)?\s*$')


_PAGE_BREAK = re.compile(r'\s*PageV\d+P\d+\s+#\s+')


def _paragraphs(body):
    """The logical lines of the text: '# ' starts one, '~~' continues it;
    headings stand alone."""
    out = []
    lines = []
    for raw in body.split('\n'):
        # The Sham19Y conversions start a paragraph after a page marker
        # within a line («... في الصدر PageV01P006 # لقد بخلت ...»).
        first, *more = _PAGE_BREAK.split(raw)
        lines.append(first)
        lines.extend('# ' + m for m in more)
    for raw in lines:
        # A marker within a verse leaves one space, not two: two spaces
        # set a commentary off from the verse before it (commentary._verse).
        line = _MILESTONE.sub(' ', _PAGE.sub(' ', raw)).rstrip()
        if not line.strip():
            continue
        if line.startswith('~~'):
            rest = line[2:].strip()
            if _METER.match(rest):
                # A meter label carried over: a new poem, not more verse.
                out.append(rest)
            elif out:
                out[-1] = out[-1] + ' ' + rest
            continue
        if line.startswith('### '):
            out.append(line)
        elif line.startswith('# '):
            out.append(line[2:])
        elif line.startswith('#'):
            out.append(line.lstrip('#').strip())
        elif out:
            out[-1] = out[-1] + ' ' + line.strip()
    return out


def _strip_meter(text):
    """A line that begins with the editor's meter label: (whether it does,
    what follows the label)."""
    m = _METER.match(text)
    if not m:
        return False, text
    rest = text[m.end():]
    if '(' in rest:
        return True, rest.split('(', 1)[1]
    # The label is a few words naming a meter; the verse, if any, follows.
    words = rest.split()
    taken = 0
    while taken < len(words) and taken < 4 and _METER_WORD.match(words[taken]):
        taken += 1
    return True, ' '.join(words[taken:])


_JK_RESTART = re.compile(r'%\s*[1١]\s*$')
_LEAD_NUMBER = re.compile(r'^\s*[\d٠-٩]+(?:\s*[-–.)]\s*|\s+)')
_NOTE_NUMBER = re.compile(r'\s*\([\d٠-٩]+\)')
_SEPARATORS = [
    ('tilde', re.compile(r'\s*%~%\s*')),
    ('dots', re.compile(r'\s+\.{3,}\s+|\s*…\s*')),
    ('star', re.compile(r'\s+\*{1,3}\s+')),
    ('equals', re.compile(r'\s+=\s+')),
    ('hash', re.compile(r'\s+#\s+')),
]


def _separator(lines):
    """The separator of the halves most lines of a file use: a name and a
    pattern, ('jk', None) for the older % format, or None when the halves
    are not separated at all."""
    if not lines:
        return None
    counts = {name: sum(1 for l in lines if len(pattern.findall(l)) == 1)
              for name, pattern in _SEPARATORS}
    counts['jk'] = sum(1 for l in lines if l.lstrip().startswith('%') and l.count('%') >= 3)
    name = max(counts, key=counts.get)
    if counts[name] < 0.2 * len(lines):
        return None
    return name, dict(_SEPARATORS).get(name)


def _halves(text, separator):
    name, pattern = separator
    if name == 'jk':
        pieces = [tidy(p) for p in text.split('%')]
        pieces = [p for p in pieces if p and not _NUMBER.match(p)]
        if len(pieces) < 2:
            return None
        return (pieces[0], ' '.join(pieces[1:]))
    parts = pattern.split(text, maxsplit=1)
    if len(parts) != 2:
        return None
    sadr, ajuz = (tidy(p) for p in parts)
    if not sadr or not ajuz:
        return None
    return (sadr, ajuz)


def _clean_verse(text):
    text = _LEAD_NUMBER.sub('', text)
    text = _NOTE_NUMBER.sub('', text)
    # Brackets mark words an editor restored: the words stay.
    # So do braces, OpenITI's marks around a quotation of the Qur'an.
    return tidy(re.sub(r'[\[\]{}]', '', text.replace('¶', ' ')))


def _is_meter_heading(heading):
    """A heading that only names a meter («[الوافر]»): where a poem
    begins, not its title."""
    words = heading.strip('[]() ').split()
    return bool(words) and all(_METER_WORD.match(w) for w in words)


def _title(text):
    """A title as the source gives it, or nothing when it is a broken
    line of verse or a number."""
    text = tidy(text)
    if not text or '%' in text or len(text) >= 120 or _NUMBER.match(text.strip(' -')):
        return ''
    return text


_LATE_LABEL = re.compile(r'\s+(?=البحر\s*:)')


def parse(path):
    """The poems of one OpenITI file, and how the file reads:
    ({'poems': [{'title', 'verses': [(sadr, ajuz)]}], 'separator',
    'prose': lines of prose among the verses}).

    Editorial matter is dropped: the meter labels (which only mark where a
    poem begins), page markers, milestones, verse and footnote numbers.
    A line of prose after verses ends a poem, and a short one titles the
    next."""
    with open(path, encoding='utf-8-sig') as f:
        text = f.read()
    _, _, body = text.partition('#META#Header#End#')
    paragraphs = _paragraphs(body)
    separator = _separator([p for p in paragraphs if not p.startswith('### ')])
    poems = []
    prose = 0
    current = {'title': '', 'verses': []}

    def start(title=''):
        nonlocal current
        if current['verses']:
            poems.append(current)
        current = {'title': title, 'verses': []}

    def verse(line):
        line = _clean_verse(line)
        if not line:
            return False
        halves = _halves(line, separator) if separator else None
        if halves:
            current['verses'].append(halves)
            return True
        return False

    for para in paragraphs:
        if para.startswith('### '):
            heading = tidy(para.lstrip('#').strip().lstrip('|').strip())
            if heading.startswith('AUTO'):
                start()
                verse(heading[4:])
            else:
                start('' if _is_meter_heading(heading) else _title(heading))
            continue
        # A meter label after a verse on the same line (the older format
        # puts it after the page marker): the verse, then a new poem.
        late = _LATE_LABEL.search(para)
        if late and para[:late.start()].strip():
            head = para[:late.start()]
            verse(head)
            para = para[late.end():]
        is_label, rest = _strip_meter(para)
        if is_label:
            start(current['title'] if not current['verses'] else '')
            para = rest
            if not para.strip():
                continue
        # The older format numbers the verses, the number of the next verse
        # at the end of each line: 1 there means the next poem begins.
        restart = bool(separator and separator[0] == 'jk' and _JK_RESTART.search(para))
        if verse(para):
            if restart:
                start()
            continue
        line = tidy(para)
        if not line:
            continue
        prose += 1
        title = _title(line) if len(line) < 80 else ''
        if current['verses']:
            start(title)
        elif title:
            current['title'] = title
    start()
    return {'poems': poems, 'separator': separator[0] if separator else None, 'prose': prose}
