"""Shared helpers of the library builder: polite HTTP with a cache, and
Arabic text helpers (marks, tatweel, keys for finding the same verse)."""
import hashlib
import json
import os
import re
import time
import urllib.error
import urllib.parse
import urllib.request

TOOL_DIR = os.path.dirname(os.path.abspath(__file__))
TOOL_NAME = 'mizan-alarood-library-builder/1.0'

# ---------------------------------------------------------------- text

# Harakat, tanween, shadda, sukun, the combining maddah and hamzas, and the
# other Quranic marks of the Arabic block; the dagger alif.
MARKS = frozenset(chr(c) for c in range(0x064B, 0x0660)) | {'ٰ'}
TATWEEL = 'ـ'
_LETTER = re.compile('[ء-غف-يٱ-ۓ]')
_FOLD = str.maketrans({
    'أ': 'ا', 'إ': 'ا', 'آ': 'ا', 'ٱ': 'ا', 'ى': 'ي', 'ة': 'ه',
    'ؤ': 'و', 'ئ': 'ي',
})


def is_letter(ch):
    return bool(_LETTER.match(ch))


def strip_marks(text):
    """The text without its marks or tatweel: what the search without
    marks matches."""
    return ''.join(ch for ch in text if ch not in MARKS and ch != TATWEEL)


_SEARCH_FOLD = str.maketrans({'أ': 'ا', 'إ': 'ا', 'آ': 'ا', 'ٱ': 'ا', 'ى': 'ي'})
_FINAL_TA = re.compile('ة(?![\u0621-\u064A])')


def search_form(text):
    """The text as the search reads it, and as the app writes a query: no
    marks or tatweel, أ إ آ ٱ as ا, ى as ي, and ة at the end of a word as
    ه. The app's normaliseArabic does the same; the two must agree."""
    return _FINAL_TA.sub('ه', strip_marks(text).translate(_SEARCH_FOLD))


def letter_counts(text):
    """(letters, letters carrying at least one mark)."""
    letters = marked = 0
    previous_letter = False
    for ch in text:
        if is_letter(ch):
            letters += 1
            previous_letter = True
        elif ch in MARKS:
            if previous_letter:
                marked += 1
                previous_letter = False
        elif ch != TATWEEL:
            previous_letter = False
    return letters, marked


def mark_share(text):
    letters, marked = letter_counts(text)
    return marked / letters if letters else 0.0


# A verse counts as marked when at least this share of its letters carry a
# mark (long vowels and the article usually carry none).
MARKED_VERSE = 0.5


def verse_key(text):
    """The letters of a verse, marks, spaces and spelling of hamza seats
    aside: the same verse from two sources has the same key."""
    return ''.join(ch for ch in strip_marks(text).translate(_FOLD) if is_letter(ch))


def join_halves(sadr, ajuz):
    """The verse as one line for the search: a word split across the halves
    with tatweel (الـ / ـسوداء) is joined again."""
    if not ajuz:
        return sadr
    s = sadr.rstrip()
    a = ajuz.lstrip()
    if s.endswith(TATWEEL) and a.startswith(TATWEEL):
        return s.rstrip(TATWEEL) + a.lstrip(TATWEEL)
    if s.endswith(TATWEEL) or a.startswith(TATWEEL):
        return s.rstrip(TATWEEL) + a.lstrip(TATWEEL)
    return s + ' ' + a


_SPACES = re.compile(r'\s+')


def tidy(text):
    return _SPACES.sub(' ', text).strip()


def sha256_file(path):
    h = hashlib.sha256()
    with open(path, 'rb') as f:
        for block in iter(lambda: f.read(1 << 20), b''):
            h.update(block)
    return h.hexdigest()


# ---------------------------------------------------------------- http

class Http:
    """GET with a descriptive User-Agent, a delay between requests, and
    retries that back off; Wikimedia's maxlag answers are waited out."""

    def __init__(self, contact, delay=1.0):
        self.contact = contact
        self.user_agent = (f'{TOOL_NAME} (+{contact}) python-urllib' if contact
                           else f'{TOOL_NAME} python-urllib')
        self.delay = delay
        self._last = 0.0
        self.requests = 0

    def _wait(self):
        gap = time.monotonic() - self._last
        if gap < self.delay:
            time.sleep(self.delay - gap)
        self._last = time.monotonic()

    def get(self, url, params=None, tries=6, post=False):
        data = None
        if params and post:
            data = urllib.parse.urlencode(params).encode()
        elif params:
            url = url + '?' + urllib.parse.urlencode(params)
        for attempt in range(tries):
            self._wait()
            self.requests += 1
            headers = {'User-Agent': self.user_agent, 'Accept-Encoding': 'identity'}
            if data is not None:
                headers['Content-Type'] = 'application/x-www-form-urlencoded'
            request = urllib.request.Request(url, data=data, headers=headers)
            try:
                with urllib.request.urlopen(request, timeout=60) as r:
                    retry_after = r.headers.get('Retry-After')
                    body = r.read()
                if retry_after and b'maxlag' in body[:500]:
                    time.sleep(int(retry_after) + 1)
                    continue
                return body
            except urllib.error.HTTPError as e:
                if e.code in (429, 500, 502, 503, 504):
                    wait = int(e.headers.get('Retry-After') or 0) or 5 * (attempt + 1)
                    time.sleep(wait)
                    continue
                raise
            except (urllib.error.URLError, TimeoutError, ConnectionError):
                time.sleep(5 * (attempt + 1))
        raise RuntimeError(f'giving up on {url}')

    def get_json(self, url, params, post=False):
        while True:
            data = json.loads(self.get(url, params, post=post))
            error = data.get('error')
            if error and error.get('code') == 'maxlag':
                time.sleep(5)
                continue
            if error:
                raise RuntimeError(f'{url}: {error}')
            return data


def write_json(path, data):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    tmp = path + '.tmp'
    with open(tmp, 'w', encoding='utf-8', newline='\n') as f:
        json.dump(data, f, ensure_ascii=False, indent=1)
        f.write('\n')
    os.replace(tmp, path)


def read_json(path):
    with open(path, encoding='utf-8') as f:
        return json.load(f)


def load_selection():
    return read_json(os.path.join(TOOL_DIR, 'selection.json'))
