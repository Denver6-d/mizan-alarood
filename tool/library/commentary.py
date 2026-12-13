"""Commentaries (شروح): the poet's own verses read out of a commentary,
under their poem headings, each with the commentary that follows it.

A commentary sets the poet's verses and the verses it quotes as evidence
(شواهد) alike. A verse is taken as the poet's when it rhymes with the poem
(the same rawi as its first verse) and is not introduced as someone else's
(«قال الشاعر:», «وقال الآخر:», «كقول ...», another poet's name). A verse
that is not the poet's stays, as written, in the commentary of the verse
before it. A poem begins at a heading, or at a short line of prose that
introduces it («وقال يمدح ...») and is followed by a verse.

Only what follows a verse is kept as its commentary: what comes between a
heading and the first verse of a poem (in modern editions, the editor's
introduction) is dropped, and so are the editor's footnotes."""
import re

import openiti
from common import strip_marks, tidy, verse_key

_PARENS = re.compile(r'^[(«]\s*(.+?)\s*[)»]\s*(.*)$')
_DOTS = re.compile(r'\s+\.{3,}\s+|\s*…\s*')
_TILDE = re.compile(r'\s*%~%\s*')
_FOOTNOTE = re.compile(r'^\s*(?:\([\d٠-٩]+\)|_{3,}|\[[\d٠-٩]+\])')
_HEADING_NUMBER = re.compile(r'^[\s\d٠-٩\-–.()|]*$')
_INTRO = re.compile(
    r'^(?:و?قال|وله|له|و?من قوله|و?من قصيدة|و?من أخرى|وكتب|و?أنشد|و?قيل|ولما|وأراد|'
    r'وعمل|و?أنشأ|وسأله|ودخل|وورد|وسار|وجلس|وأمره|و?قالها|و?هي|و?كان)\b')
_OTHERS = re.compile(
    r'(?:الشاعر|الآخر|آخر|الراجز|لغيره|لبعضهم|كقول|كما قال|ومثله|ومنه قول|أنشد|ينشد|'
    r'قول\s+(?!ه\b)\S+|قال\s+(?!في|أي|يقول|ابن جني|أبو الفتح|الخطيب|الواحدي)\S+\s+\S+\s*:?\s*$|'
    r'البحتري|البحترى|أبو تمام|أبي تمام|حبيب|امرؤ القيس|امرئ القيس|الأعشى|زهير|النابغة|'
    r'جرير|الفرزدق|الأخطل|أبو نواس|أبي نواس|ابن الرومي|الطائي|الحطيئة|ذو الرمة|ذي الرمة|'
    r'كثير|جميل|ابن المعتز|ابن هرمة|عنترة|لبيد|طرفة|بشار|مسلم|العجاج|رؤبة|الكميت|قوله تعالى|'
    r'عز وجل|جل اسمه)')


def rawi(ajuz):
    """The letter the verse rhymes on: the last letter of the second half,
    a lengthening alif, waw or ya after it aside."""
    key = verse_key(ajuz)
    if len(key) > 2 and key[-1] in 'اوي':
        key = key[:-1]
    return key[-1:] if key else ''


def _verse(text):
    """(sadr, ajuz, what follows on the line) when the line holds a verse."""
    text = text.strip()
    m = _PARENS.match(text)
    if m and (_DOTS.search(m.group(1)) or _TILDE.search(m.group(1))):
        inner, rest = m.group(1), m.group(2)
    else:
        inner, rest = text, ''
    for pattern in (_TILDE, _DOTS):
        parts = pattern.split(inner, maxsplit=1)
        if len(parts) == 2:
            sadr, ajuz = parts
            # Commentary run on after the verse, set off by two spaces.
            m2 = re.search(r'\s{2,}', ajuz.strip())
            if m2 and not rest:
                ajuz, rest = ajuz.strip()[:m2.start()], ajuz.strip()[m2.end():]
            sadr = tidy(re.sub(r'[()«»]', '', openiti._clean_verse(sadr)))
            ajuz = tidy(re.sub(r'[()«»]', '', openiti._clean_verse(ajuz)))
            if len(verse_key(sadr)) >= 6 and len(verse_key(ajuz)) >= 6:
                return sadr, ajuz, tidy(rest)
            return None
    return None


def _units(paras):
    """The file as a sequence of headings, introductions, prose and
    verses (each verse with its rawi, and whether it is introduced as
    someone else's)."""
    units = []
    last_prose = ''
    for i, para in enumerate(paras):
        if para.startswith('### '):
            heading = tidy(para.lstrip('#').strip().lstrip('|').strip())
            if heading and not _HEADING_NUMBER.match(heading) and not heading.startswith('AUTO'):
                units.append(('heading', heading if len(heading) < 120 else ''))
            continue
        if _FOOTNOTE.match(para):
            units.append(('footnote', ''))
            last_prose = ''
            continue
        verse = _verse(para)
        if verse is None:
            text = tidy(para)
            if not text:
                continue
            nxt = paras[i + 1] if i + 1 < len(paras) else ''
            if (_INTRO.match(text) and len(text) < 300 and not _OTHERS.search(text[-60:]) and
                    _verse(nxt) is not None):
                units.append(('intro', text.rstrip(':').strip()))
            else:
                units.append(('prose', text))
            last_prose = text
            continue
        sadr, ajuz, rest = verse
        cued = (bool(last_prose) and last_prose.rstrip().endswith((':', '،')) and
                bool(_OTHERS.search(last_prose[-80:])))
        units.append(('verse', sadr, ajuz, rest, cued, rawi(ajuz)))
        last_prose = ''
    return units


def extract(path):
    """The poems of a commentary: [{'title', 'verses': [(sadr, ajuz)],
    'comments': [text per verse]}], and how many verses were quoted.

    The verses not introduced as someone else's are grouped by rawi,
    between headings and introductions: the first group after one, of any
    length, begins a poem; later a group of three verses or more begins
    another; a group of one or two between two groups on the same rawi is
    a quotation, and so is one that stands alone."""
    with open(path, encoding='utf-8-sig') as f:
        body = f.read().partition('#META#Header#End#')[2]
    units = _units(openiti._paragraphs(body))
    own = {}        # unit index -> the poem it begins (a title) or None
    # Segments between headings and introductions.
    segments, current, title = [], [], ''
    for n, u in enumerate(units):
        if u[0] in ('heading', 'intro'):
            segments.append((title, current))
            current, title = [], u[1]
        elif u[0] == 'verse' and not u[4]:
            current.append(n)
    segments.append((title, current))
    for title, idx in segments:
        if not idx:
            continue
        runs = []
        for n in idx:
            r = units[n][5]
            if runs and runs[-1][0] == r:
                runs[-1][1].append(n)
            else:
                runs.append([r, [n]])
        # A short run between two runs on one rawi: a quotation.
        merged = []
        for k, run in enumerate(runs):
            if (0 < k < len(runs) - 1 and len(run[1]) <= 2 and merged and
                    merged[-1][0] == runs[k + 1][0]):
                continue
            if merged and merged[-1][0] == run[0]:
                merged[-1][1].extend(run[1])
            else:
                merged.append([run[0], list(run[1])])
        for k, (r, members) in enumerate(merged):
            if k == 0:
                own[members[0]] = title
                for n in members[1:]:
                    own[n] = None
            elif len(members) >= 3:
                own[members[0]] = ''
                for n in members[1:]:
                    own[n] = None
    poems = []
    quoted = 0
    poem = None
    collecting = False
    for n, u in enumerate(units):
        kind = u[0]
        if kind in ('heading', 'intro', 'footnote'):
            collecting = False
            continue
        if kind == 'prose':
            if collecting and poem:
                poem['comments'][-1].append(u[1])
            continue
        _, sadr, ajuz, rest, cued, r = u
        if n in own:
            if own[n] is not None:
                poem = {'title': own[n], 'verses': [], 'comments': []}
                poems.append(poem)
            key = verse_key(sadr)
            if any(verse_key(s) == key for s, _ in poem['verses']):
                quoted += 1
                if collecting:
                    poem['comments'][-1].append(f'{sadr} ... {ajuz}')
                continue
            poem['verses'].append((sadr, ajuz))
            poem['comments'].append([rest] if rest else [])
            collecting = True
        else:
            quoted += 1
            if collecting and poem:
                poem['comments'][-1].append(f'{sadr} ... {ajuz}' + (f' {rest}' if rest else ''))
    # In a poem of some length, a verse much shorter or longer than the
    # others (a line of rajaz quoted in a long-meter poem) is a quotation:
    # it joins the commentary of the verse before it.
    for p in poems:
        if len(p['verses']) < 5:
            continue
        sizes = [len(verse_key(s + a)) for s, a in p['verses']]
        median = sorted(sizes)[len(sizes) // 2]
        keep_v, keep_c = [], []
        for (s, a), c, size in zip(p['verses'], p['comments'], sizes):
            if keep_v and not 0.72 * median <= size <= 1.35 * median:
                quoted += 1
                keep_c[-1] = keep_c[-1] + [f'{s} ... {a}'] + c
                continue
            keep_v.append((s, a))
            keep_c.append(c)
        p['verses'], p['comments'] = keep_v, keep_c
    for p in poems:
        p['comments'] = ['\n'.join(c for c in parts if c) for parts in p['comments']]
    return {'poems': [p for p in poems if p['verses']], 'quoted': quoted}


# ---------------------------------------------------------------- matching

class Matcher:
    """Finds the verse (by the letters of its first half) most like a
    given one, readings that differ by a word or so included."""

    def __init__(self, keys, threshold=0.72):
        self.keys = list(keys)
        self.threshold = threshold
        self.exact = {}
        self.index = {}
        for n, key in enumerate(self.keys):
            self.exact.setdefault(key, n)
            for g in self._grams(key):
                self.index.setdefault(g, []).append(n)

    @staticmethod
    def _grams(key):
        return {key[i:i + 3] for i in range(max(1, len(key) - 2))}

    def find(self, key):
        if not key:
            return None
        if key in self.exact:
            return self.exact[key]
        grams = self._grams(key)
        counts = {}
        for g in grams:
            for n in self.index.get(g, ()):
                counts[n] = counts.get(n, 0) + 1
        best, score = None, 0.0
        for n, c in counts.items():
            s = c / max(len(grams), len(self._grams(self.keys[n])))
            if s > score:
                best, score = n, s
        return best if score >= self.threshold else None


def sadr_key(sadr):
    return verse_key(strip_marks(sadr))
