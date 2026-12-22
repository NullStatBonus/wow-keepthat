import io
import tempfile
from pathlib import Path
import unittest
import zipfile

from check_package import check, manifest
from library_pins import violations


class PackageTest(unittest.TestCase):
    def test_host_boundary(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            (root / 'Libs').mkdir()
            (root / 'Libs/embedded.lua').write_text('panel:CreateTexture()')
            source = root / 'Host.lua'
            source.write_text('-- AceGUI-3.0\nbrowser.Suspend()\nlib.NewItemCue(parent,{})')
            self.assertEqual(list(violations(root)), [])
            for drift in ('LibStub("AceGUI-3.0")', 'LibStub("AceConfigDialog-3.0")',
                          'browser.search:ClearFocus()', 'view.collection.inspector.Close()',
                          'frame:CreateTexture()', 'StaticPopupDialogs[owner] = {}'):
                source.write_text(drift)
                self.assertEqual(list(violations(root)), ['Host.lua:1'], drift)

    def test_distribution(self):
        files = manifest()

        def validate(contents):
            out = io.BytesIO()
            with zipfile.ZipFile(out, 'w') as archive:
                for name, data in contents.items():
                    archive.writestr(name, data)
            check(out, files)

        validate(files)
        for name, value in (
            ('KeepThat/Libs/LibStub/LibStub.lua', None),
            ('KeepThat/Libs/AceGUI-3.0/AceGUI-3.0.lua', b''),
            ('KeepThat/Libs/LibThatThat-1.0/LibThatThat-1.0.lua', b'wrong provider'),
            ('KeepThat/Libs/LICENSE-Ace3.txt', None),
            ('KeepThat/KeepThat_Camelot.toc', files['KeepThat/KeepThat_Vanilla.toc']),
            ('KeepThat/Data/Routes_Era.lua', None),
            ('KeepThat/Makefile', b''),
            ('KeepThat/KeepThat/extra', b''),
            ('evidence/save.lua', b''),
        ):
            with self.subTest(name=name), self.assertRaisesRegex(ValueError, name):
                changed = files.copy()
                if value is None:
                    del changed[name]
                else:
                    changed[name] = value
                validate(changed)
