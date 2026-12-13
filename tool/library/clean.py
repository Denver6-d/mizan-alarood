"""Leftovers of the editions in the texts, removed: what an editor or a
digitiser added that is not the poet's or the commentator's words.

Each rule was checked against the OpenITI sources (see README.md); a rule
removes only the leftover, never a word, and adds nothing (no punctuation:
a text without it stays without it). A letter standing alone is not a rule:
in the verses it is the end of a word split across the halves, or a word
the source spaced wrongly, and both stay as written; the one stray found in
the commentaries is a correction of its book (`corrections` in
selection.json). Every change is counted by rule, with examples, for the
build's report."""
import re
from collections import Counter, defaultdict

from common import tidy

_ARABIC = 'ء-يً-ْـ'
_METER_WORDS = ('الطويل|البسيط|الكامل|الوافر|الخفيف|السريع|المتقارب|المنسرح|المديد|الهزج|'
                'المتدارك|المجتث|المضارع|المقتضب|الرجز|الرمل|مجزوء|مشطور|منهوك|من')

# (name, where it applies, pattern, replacement)
RULES = [
    # «الإبريسم1،», «جودا1», «)7»: the edition's footnote numbers, at the
    # end of a word. Within a word a digit is a letter the digitiser
    # misread («مصا6ر» in al-Wahidi), and stays. In a commentary, only in
    # the books whose edition numbers its footnotes so (selection.json).
    ('footnote number', {'verse', 'title', 'footnoted comment'},
     re.compile(rf'(?<=[{_ARABIC})])[0-9]{{1,2}}(?=[\s،؛.:,!؟?)\]»]|$)'), ''),
    # «[2 / ب]», «4 /أ»: the folio of the manuscript, in al-Sukkari's
    # edition of Abu al-Aswad.
    ('folio marker', {'verse', 'title', 'comment'},
     re.compile(r'\[?\s*(?<![0-9٠-٩])[0-9٠-٩]{1,3}\s*/\s*[أب](?![' + _ARABIC + r'])\s*\]?'), ' '),
    # «CHECK»: an OpenITI annotator's tag.
    ('Latin letters', {'verse', 'title', 'comment'}, re.compile(r'[A-Za-z]+'), ''),
    # «سقط بيت ص»: the editor's note of a missing verse, run into the text.
    ('editor\'s note', {'verse', 'title'}, re.compile(r'سقط بيت(?: من)? ص'), ' '),
    # A paragraph mark left in the text.
    ('paragraph mark', {'verse', 'title'}, re.compile(r'\s*#\s*'), ' '),
    # «/تَرُوقُ»: a slash before a half.
    ('slash before a half', {'verse'}, re.compile(r'^\s*/'), ''),
    # «1 - أنا ابن الفروع»: the edition's verse number.
    ('verse number', {'verse'}, re.compile(r'^\s*[0-9٠-٩]{1,3}\s*[-–]\s+'), ''),
]

# A title that is only a number («[6]», «2 -»), a meter label («[من
# المتقارب]», «مجزوء الرجز») or the name of the book («[ديوان الشنفرى]»):
# not a title.
_NUMBER_TITLE = re.compile(r'^[\[(]?\s*[0-9٠-٩]+\s*[\])]?\s*[-–.]?\s*$')
_METER_TITLE = re.compile(rf'^[\[(]?\s*(?:(?:{_METER_WORDS})\s*)+[\])]?\s*:?$')
_BOOK_TITLE = re.compile(r'^\[ديوان [^\[\]]+\]$')
# A letter alone: in al-Sharif al-Radi's Masaha source, «غ» is a mark
# between sections (320 lines of it alone, and at the end of paragraphs).
_LETTER_TITLE = re.compile(r'^[ء-ي]$')
_TITLE_NUMBER = re.compile(r'^[0-9٠-٩]{1,3}\s*[-–]\s+')

_PAIRS = {')': '(', ']': '[', '}': '{', '»': '«'}
_OPENS = set(_PAIRS.values())


def _unmatched(text):
    """The places of the brackets in [text] that have no partner."""
    stack, lone = [], []
    for i, ch in enumerate(text):
        if ch in _OPENS:
            stack.append(i)
        elif ch in _PAIRS:
            if stack and text[stack[-1]] == _PAIRS[ch]:
                stack.pop()
            else:
                lone.append(i)
    return set(lone) | set(stack)


class Cleaner:
    """Cleans texts, counting what each rule changed."""

    def __init__(self):
        self.counts = Counter()
        self.examples = defaultdict(list)
        # What was found and left as written.
        self.left = Counter()
        self.left_examples = []

    def _note(self, rule, before, after):
        self.counts[rule] += 1
        if len(self.examples[rule]) < 5:
            self.examples[rule].append({'before': before, 'after': after})

    def _rules(self, text, where):
        for name, scope, pattern, repl in RULES:
            if where in scope:
                new = tidy(pattern.sub(repl, text))
                if new != tidy(text):
                    self._note(name, text, new)
                    text = new
        return text

    def verse(self, sadr, ajuz):
        """A verse. A bracket with no partner in it is counted, and stays:
        a quotation or a dialogue may open in one verse and close in a
        later one, and an editor may mark a name with one bracket."""
        sadr, ajuz = self._rules(sadr, 'verse'), self._rules(ajuz, 'verse')
        whole = sadr + ' | ' + ajuz
        if _unmatched(whole):
            self.left['bracket with no partner in its verse'] += 1
            if len(self.left_examples) < 5:
                self.left_examples.append(whole)
        return sadr, ajuz

    def title(self, title):
        if not title:
            return title
        ruled = self._rules(title, 'title')
        new = tidy(_TITLE_NUMBER.sub('', ruled))
        if any(p.match(new) for p in (_NUMBER_TITLE, _METER_TITLE, _BOOK_TITLE, _LETTER_TITLE)):
            self._note('a number, a meter label, the book or a letter as a title', ruled, '')
            new = ''
        elif new != ruled:
            self._note('verse number', ruled, new)
        return new

    def comment(self, text, footnotes=False):
        """A commentary's text. Its brackets stay: a commentator's
        quotation may run on into the next paragraph, and al-Ma'arri types
        his the other way round («) عليها يدها (»)."""
        lines = []
        for line in text.split('\n'):
            line = self._rules(line, 'comment')
            if footnotes:
                line = self._rules(line, 'footnoted comment')
            lines.append(line)
        return '\n'.join(l for l in lines if l)

    def report(self):
        return {'changed': {rule: {'count': n, 'examples': self.examples[rule]}
                            for rule, n in sorted(self.counts.items())},
                'left': {rule: {'count': n, 'examples': self.left_examples}
                         for rule, n in sorted(self.left.items())}}


def correct(text, corrections):
    """[text] with the corrections of its book (selection.json): each
    {'find', 'replace', 'reason'} must be found exactly once."""
    for c in corrections or ():
        if text.count(c['find']) != 1:
            raise ValueError(f'correction found {text.count(c["find"])} times: {c["find"]}')
        text = text.replace(c['find'], c['replace'])
    return text
