"""Verify the upstream embed manifest and hash the full XML load order."""
import hashlib
import json
import re
import subprocess
import sys
from pathlib import Path
from xml.etree import ElementTree

ROOT = Path(__file__).resolve().parents[1] / 'KeepThat'
LIB = ROOT / 'Libs/LibThatThat-1.0'
MANIFEST_SHA256 = 'a72439f3c33070527a0196985944da84faef61f842a151ad10c88a6e5cbbb211'


def loaded(path):
    yield path
    if path.suffix == '.xml':
        for node in ElementTree.parse(path).getroot():
            yield from loaded(path.parent / node.attrib['file'].replace('\\', '/'))


# Guard the seams that previously reintroduced a second renderer or
# bypassed the collection's keyboard and inspector ownership.
FORBIDDEN = re.compile(
    r'AceGUI-3\.0|AceDBOptions-3\.0|AceConfigDialog-3\.0|AddToBlizOptions|'
    r'StaticPopupDialogs|:\s*Create(?:Texture|FontString)\s*\(|'
    r'\b(?:browser|collection)\s*\.\s*(?:search|inspector)\b'
)


def violations(root):
    for path in sorted(root.rglob('*.lua')):
        if path.relative_to(root).parts[0] == 'Libs':
            continue
        for number, line in enumerate(path.read_text().splitlines(), 1):
            if FORBIDDEN.search(line.partition('--')[0]):
                yield f'{path.relative_to(root)}:{number}'


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


if __name__ == '__main__':
    files = list(loaded(ROOT / 'embeds.xml')) + [LIB / 'LICENSE', ROOT / 'Libs/LICENSE-Ace3.txt']
    manifest = LIB / 'Versions.lua'
    if digest(manifest) != MANIFEST_SHA256:
        sys.exit('Unexpected library manifest. Regenerate with the pinned LibThatThat embed.py')
    package = ''.join(f'{p.relative_to(ROOT)} {digest(p)}\n' for p in files)
    observed = subprocess.check_output(['luajit', 'tools/library_observations.lua'], text=True)
    print(json.dumps(dict(package=hashlib.sha256(package.encode()).hexdigest(), runtime=observed.splitlines(),
                          violations=list(violations(ROOT)))))
