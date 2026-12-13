"""The files of the data repository, from what the build wrote: the list
of packs with their licences (PACKS.md, packs.json) and the notice. The
packs themselves go up as the assets of a release (see README.md)."""
import os
import shutil

from common import TOOL_DIR, read_json, write_json


def _size(n):
    return f'{n / 1024:.0f} KB' if n < 1024 * 1024 else f'{n / 1024 / 1024:.1f} MB'


def publish(packs_dir, out_dir):
    release = read_json(os.path.join(packs_dir, 'release.json'))
    os.makedirs(out_dir, exist_ok=True)
    write_json(os.path.join(out_dir, 'packs.json'), release)
    assets = release['assets']
    lines = [
        '# Packs / الحزم',
        '',
        f'Release `{release["tag"]}`, built {release["built"]}: {len(assets)} packs, '
        f'{_size(sum(a["bytes"] for a in assets))} in all. Each is a gzipped SQLite '
        'database; check a download against its sha256.',
        '',
        'Licences: packs taken from OpenITI are CC BY-NC-SA 4.0 (non-commercial); '
        'packs taken from Arabic Wikisource are CC BY-SA 4.0; a pack with poems from '
        'both carries both, each poem naming its source. See NOTICE.txt.',
        '',
        '| File | Kind | Title | Poet | Licence | Size | sha256 |',
        '|---|---|---|---|---|---|---|',
    ]
    for a in sorted(assets, key=lambda a: (a['kind'], a['file'])):
        title = a['title'] + (f' ({a["commentator"]})' if a.get('commentator') else '')
        lines.append(f'| `{a["file"]}` | {a["kind"]} | {title} | {a["poet"]} | '
                     f'{a["licence"]} | {_size(a["bytes"])} | `{a["sha256"]}` |')
    with open(os.path.join(out_dir, 'PACKS.md'), 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(lines) + '\n')
    shutil.copy(os.path.join(TOOL_DIR, '..', '..', 'assets', 'library', 'NOTICE.txt'),
                os.path.join(out_dir, 'NOTICE.txt'))
    print(f'publish: {len(assets)} packs listed in {out_dir}')
