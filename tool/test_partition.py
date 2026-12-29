"""Split test files once, without starting Flutter for discovery.

A mixed file stays together so its fixtures run only once. The classification
affects scheduling only. Every VM file belongs to exactly one partition.
"""
from pathlib import Path
import argparse
import os
import re


def files(group):
    for path in sorted(Path('test').rglob('*_test.dart')):
        if path.parts[1] == 'web':
            continue
        widget = bool(re.search(r'\b(?:testWidgets|WidgetTester)\b',
                                path.read_text(encoding='utf-8')))
        if widget == (group == 'widgets'):
            yield str(path)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('group', choices=['unit', 'widgets'])
    parser.add_argument('--list', action='store_true')
    args = parser.parse_args()
    paths = list(files(args.group))
    if args.list:
        print(*paths, sep='\n')
    elif paths:
        os.execvp('flutter', ['flutter', 'test', '--no-pub', *paths])
