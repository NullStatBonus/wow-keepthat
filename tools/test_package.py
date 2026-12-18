import io
import unittest
import zipfile

from check_package import check, manifest


class PackageTest(unittest.TestCase):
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
