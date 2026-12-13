"""Checks of the commentaries, run by the build.

A commentary is misaligned where the commentary of a verse holds a later
verse of the same poem: the poet's verse was taken for a quotation, and the
commentary of the verses after it went to the verse before. A verse line in
a commentary (the extractor writes a quoted verse as «sadr ... ajuz» on its
own line) is flagged when it is the same verse, exactly or nearly, as a
later verse of the poem: in the diwan, or in any version of the poem the
sources give (another commentary may keep the verse the diwan lost)."""
import re

from common import strip_marks, verse_key

_VERSE_LINE = re.compile(r'^(.+?) \.\.\. (.+)$')

# Two verses are the same when the trigrams of their letters agree this
# much: a word or two read otherwise, a letter miscopied.
NEAR = 0.8


def verse_key_of(sadr, ajuz):
    """The letters of a whole verse."""
    return verse_key(strip_marks(sadr + ajuz))


_key = verse_key_of


def _grams(key):
    return {key[i:i + 3] for i in range(max(1, len(key) - 2))}


def similarity(a, b):
    if a == b:
        return 1.0
    ga, gb = _grams(a), _grams(b)
    return len(ga & gb) / max(len(ga), len(gb)) if ga and gb else 0.0


def verse_line(line):
    """(sadr, ajuz) when a line of a commentary is a verse."""
    m = _VERSE_LINE.match(line.strip())
    return (m.group(1), m.group(2)) if m else None


def verse_lines(text):
    """The verses quoted in a commentary, as (sadr, ajuz)."""
    return [v for v in map(verse_line, text.split('\n')) if v]


class Poems:
    """Versions of the poet's poems, each a list of verse keys, with an
    index from the trigrams of a verse to where it stands."""

    def __init__(self, poems):
        self.poems = [[_key(s, a) for s, a in p] for p in poems]
        self.index = {}
        for n, p in enumerate(self.poems):
            for i, k in enumerate(p):
                for g in _grams(k):
                    self.index.setdefault(g, set()).add((n, i))

    def where(self, key):
        """Every (poem, place) of a verse the same as [key]."""
        counts = {}
        for g in _grams(key):
            for at in self.index.get(g, ()):
                counts[at] = counts.get(at, 0) + 1
        need = NEAR * len(_grams(key))
        return [at for at, c in counts.items()
                if c >= need and similarity(key, self.poems[at[0]][at[1]]) >= NEAR]


def misaligned(diwan, comments, references):
    """The comments that hold a later verse of their own poem, a verse
    with no commentary of its own here (a commentator may well cite a verse
    that comes later, and explain it again in its place).

    [diwan]: poem id -> [(verse id, sadr, ajuz)] in order; [comments]:
    verse id -> (poem id, text); [references]: the poem versions of the
    sources, lists of (sadr, ajuz). Returns [(verse id, the verse, the
    later verse found in its commentary, where it was found)]."""
    own = Poems([[(s, a) for _, s, a in diwan[p]] for p in sorted(diwan)])
    order = {p: n for n, p in enumerate(sorted(diwan))}
    place = {v: (order[p], i) for p in diwan for i, (v, _, _) in enumerate(diwan[p])}
    verse_of = {v: (s, a) for p in diwan for v, s, a in diwan[p]}
    others = Poems(references)
    found = []
    for verse_id, (_, text) in sorted(comments.items()):
        if verse_id not in place:
            continue
        here = place[verse_id]
        key = _key(*verse_of[verse_id])
        homes = others.where(key)
        for sadr, ajuz in verse_lines(text):
            quoted = _key(sadr, ajuz)
            if quoted == key:
                continue
            where = None
            in_diwan = [(p, i) for p, i in own.where(quoted) if p == here[0] and i > here[1]]
            if in_diwan:
                ids = [diwan[sorted(diwan)[p]][i][0] for p, i in in_diwan]
                if not any(v in comments for v in ids):
                    where = 'diwan'
            else:
                later = set(others.where(quoted))
                if any(p == q and j > i for p, i in homes for q, j in later):
                    where = 'sources'
            if where:
                found.append((verse_id, verse_of[verse_id], (sadr, ajuz), where))
    return found
