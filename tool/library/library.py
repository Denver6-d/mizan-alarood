"""Builds the data of the poetry library (مكتبة الدواوين).

    python -I tool/library/library.py fetch-openiti --cache DIR
    python -I tool/library/library.py fetch-wikisource --cache DIR [--contact URL]
    python -I tool/library/library.py build --cache DIR --packs DIR --assets DIR
    python -I tool/library/library.py publish --packs DIR --out DIR

Raw downloads are cached under --cache (outside the repository) and reused,
so a build from the cache gives the same data. What was taken is written to
tool/library/sources.lock.json: the OpenITI release is pinned (its files by
tag and sha256), and the Wikisource pages with the revisions taken (a new
fetch takes their latest revisions). See README.md.
"""
import argparse
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from common import Http, load_selection  # noqa: E402


def main():
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('command',
                        choices=['fetch-openiti', 'fetch-wikisource', 'build', 'publish'])
    parser.add_argument('--cache', help='raw downloads, outside the repository')
    parser.add_argument('--contact', help='a URL identifying the project, for the User-Agent '
                        '(default: the data repository, selection.json)')
    parser.add_argument('--out', help='publish: the working copy of the data repository')
    parser.add_argument('--packs', help='where every content pack is written')
    parser.add_argument('--assets', help='where the catalog and the core packs are written')
    parser.add_argument('--delay', type=float, default=1.0, help='seconds between requests')
    args = parser.parse_args()
    sys.stdout.reconfigure(encoding='utf-8')
    selection = load_selection()
    contact = args.contact or selection.get('contact')

    if args.command == 'fetch-openiti':
        import openiti
        chosen = openiti.fetch(args.cache, selection, Http(contact, args.delay))
        print(f'openiti: {len(chosen)} files of {len({c["book"] for c in chosen})} books')
    elif args.command == 'fetch-wikisource':
        import wikisource
        wikisource.fetch(args.cache, selection, Http(contact, args.delay))
    elif args.command == 'build':
        import build
        build.build(args.cache, args.packs, args.assets, selection)
    else:
        import publish
        publish.publish(args.packs, args.out)


if __name__ == '__main__':
    main()
