"""Complete embed.py metadata from the actual XML load order, including CallbackHandler."""
import hashlib
import json
import re
import subprocess
import sys
from pathlib import Path
from xml.etree import ElementTree

ROOT = Path(__file__).resolve().parents[1] / 'KeepThat'
LIB = ROOT / 'Libs/LibThatThat-1.0'
REVISION = '2c9fbeffc35b14f4737d080e9673a99d8bedcf06'


def loaded(path):
    yield path
    if path.suffix == '.xml':
        for node in ElementTree.parse(path).getroot():
            yield from loaded(path.parent / node.attrib['file'].replace('\\', '/'))


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def metadata(files):
    ace = re.search(r'Commit:\s+([0-9a-f]{40})', (ROOT / 'Libs/VERSIONS.txt').read_text())[1]
    lines = ['local _, ns = ...', 'ns.LibThatThatPins = {']
    for path in files:
        if path.suffix != '.lua' or path.stem in ('Versions', 'LibStub') or path.parent.name == 'widgets':
            continue
        revision = REVISION if path.parent == LIB else ace
        minor = re.search(r'"' + re.escape(path.stem) + r'"\s*,\s*(\d+)', path.read_text())[1]
        lines.append(f'    {{major="{path.stem}", minor={minor}, sha256="{digest(path)}", revision="{revision}"}},')
    return '\n'.join(lines + ['}', ''])


if __name__ == '__main__':
    files = list(loaded(ROOT / 'embeds.xml')) + [LIB / 'LICENSE', ROOT / 'Libs/LICENSE-Ace3.txt']
    manifest = LIB / 'Versions.lua'
    if sys.argv[1:] == ['--write']:
        manifest.write_text(metadata(files))
    if manifest.read_text() != metadata(files):
        sys.exit('Stale library versions. Check the embed and run python3 tools/library_pins.py --write')
    package = ''.join(f'{p.relative_to(ROOT)} {digest(p)}\n' for p in files)
    observed = subprocess.check_output(['luajit', 'tools/library_observations.lua'], text=True)
    print(json.dumps(dict(package=hashlib.sha256(package.encode()).hexdigest(), runtime=observed.splitlines())))
