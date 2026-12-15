# Counts the poems of the library's source diwans (OpenITI versions in
# tool/library/sources.lock.json) by the meter their editors recorded
# («البحر : ...»). Run from the repository root:
#   python -I tool/library/count_meters.py [cache]
import collections, io, json, os, re, sys
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')
lock = json.load(open('tool/library/sources.lock.json', encoding='utf-8'))
cache = os.path.join(
    sys.argv[1] if len(sys.argv) > 1
    else os.path.expanduser('~/Projects/mizan_spike/library/cache'),
    'openiti', 'files')
STEMS = {'طويل': 'الطويل', 'مديد': 'المديد', 'بسيط': 'البسيط', 'وافر': 'الوافر',
         'كامل': 'الكامل', 'هزج': 'الهزج', 'رجز': 'الرجز', 'رمل': 'الرمل',
         'سريع': 'السريع', 'منسرح': 'المنسرح', 'خفيف': 'الخفيف',
         'مضارع': 'المضارع', 'مقتضب': 'المقتضب', 'مجتث': 'المجتث',
         'متقارب': 'المتقارب', 'متدارك': 'المتدارك', 'محدث': 'المتدارك',
         'خبب': 'المتدارك'}
LABEL = re.compile(r'البحر\s*:\s*([^\n]{0,80}(?:\n~~[^\n]{0,60})?)')
MARKER = re.compile(r'~~|\bms\d+\b|PageV\d+P\d+')
counts = collections.Counter()
other = collections.Counter()
diwans = labelled = 0
for v in lock['openiti']['versions']:
    uri = v['versionUri']
    found = [f for f in os.listdir(cache) if f == uri or f.startswith(uri + '.')]
    if not found:
        print('missing', uri)
        continue
    diwans += 1
    text = open(os.path.join(cache, found[0]), encoding='utf-8').read()
    n = 0
    for m in LABEL.finditer(text):
        words = MARKER.sub(' ', m.group(1)).split()[:4]
        hit = None
        for w in words:
            w = w.strip('()[]،.:')
            hit = STEMS.get(w[2:] if w.startswith('ال') else w)
            if hit:
                break
        if hit:
            counts[hit] += 1
            n += 1
        else:
            other[' '.join(words[:2])] += 1
    labelled += bool(n)
total = sum(counts.values())
print('release', lock['openiti']['release'], '| diwans', diwans,
      '| with meters recorded', labelled, '| poems counted', total)
for name, c in counts.most_common():
    print(f'{name}\t{c}\t{100 * c / total:.2f}%')
print('not one of the sixteen:', sum(other.values()), other.most_common(8))
