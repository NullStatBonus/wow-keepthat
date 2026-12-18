"""Validate the distribution archive against the same checkout that passed make check."""
from pathlib import Path
import subprocess
import sys
import zipfile

ROOT = Path(__file__).resolve().parents[1]


def manifest():
    names = subprocess.check_output(['git', 'ls-files', 'KeepThat'], cwd=ROOT, text=True).splitlines()
    files = {name: (ROOT / name).read_bytes() for name in names}
    for name in ('LICENSE', 'THIRD_PARTY.md', 'CHANGELOG.md'):
        files['KeepThat/' + name] = (ROOT / name).read_bytes()
    return files


def check(path, expected):
    with zipfile.ZipFile(path) as archive:
        names = [f.filename for f in archive.infolist() if not f.is_dir()]
        if len(names) != len(set(names)):
            raise ValueError('Duplicate archive entries')
        diff = set(names) ^ expected.keys()
        if diff:
            raise ValueError('Missing or unexpected package files: ' + ', '.join(sorted(diff)))
        for name, data in expected.items():
            if archive.read(name) != data:
                raise ValueError('Packaged file differs from checked source: ' + name)


if __name__ == '__main__':
    check(sys.argv[1], manifest())
    print('Verified distribution ZIP:', sys.argv[1])
