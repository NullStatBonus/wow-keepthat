"""Verify the upstream embed manifest and hash the full XML load order."""
import hashlib
import json
import subprocess
import sys
from pathlib import Path
from xml.etree import ElementTree

ROOT = Path(__file__).resolve().parents[1] / 'KeepThat'
LIB = ROOT / 'Libs/LibThatThat-1.0'
MANIFEST_SHA256 = '9e56966710476d5d917f9da441d13789686fd3cc55ac500606eb4eb92c9041b1'


def loaded(path):
    yield path
    if path.suffix == '.xml':
        for node in ElementTree.parse(path).getroot():
            yield from loaded(path.parent / node.attrib['file'].replace('\\', '/'))


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


if __name__ == '__main__':
    files = list(loaded(ROOT / 'embeds.xml')) + [LIB / 'LICENSE', ROOT / 'Libs/LICENSE-Ace3.txt']
    manifest = LIB / 'Versions.lua'
    if digest(manifest) != MANIFEST_SHA256:
        sys.exit('Unexpected library manifest. Regenerate with the pinned LibThatThat embed.py')
    package = ''.join(f'{p.relative_to(ROOT)} {digest(p)}\n' for p in files)
    observed = subprocess.check_output(['luajit', 'tools/library_observations.lua'], text=True)
    print(json.dumps(dict(package=hashlib.sha256(package.encode()).hexdigest(), runtime=observed.splitlines())))
