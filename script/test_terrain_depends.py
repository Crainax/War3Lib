"""Exercise the actual legacy selection path with a throwaway project and --no-launch."""
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

from TerrainDepends import REQUIRED, snapshot, sync


LIB = Path(__file__).resolve().parents[1]


class TerrainDependsTest(unittest.TestCase):
    def setUp(self):
        root = Path(self.enterContext(tempfile.TemporaryDirectory())).resolve()
        self.project = root / 'Test Map'
        self.source = root / 'Library/War3Lib/script/depends'
        self.source.mkdir(parents=True)
        shutil.copyfile(LIB / 'script/TerrainDepends.py', self.source.parent / 'TerrainDepends.py')
        for name in (*REQUIRED, 'other.lua'):
            path = self.source / name
            path.parent.mkdir(exist_ok=True)
            path.write_bytes(name.encode())
        (self.project / 'terrain').mkdir(parents=True)
        (self.project / 'terrain/profiles.json').write_text('{}')
        scripts = self.project / 'script/terrain'
        scripts.mkdir(parents=True)
        (scripts / 'workspace.py').write_text(
            "import sys\nassert sys.argv[1] == 'verify' and sys.argv[2] in ('World','Classic')\n")

    def stage(self, mode):
        stage = self.project / '.local/terrain' / mode / self.project.name
        (stage / 'script').mkdir(parents=True)
        (stage / 'script/init.lua').write_text('return true')
        return stage

    def legacy(self, mode):
        return subprocess.run(['lua', 'Lua/tasks/TaskLaunch.lua', self.project.parent.as_posix(),
                               self.project.as_posix(), 'WE', '--selection',
                               f'action=legacy,version=VERSION_ALPHA,terrain={mode}', '--no-launch'],
                              cwd=LIB, capture_output=True, text=True, encoding='utf8', errors='replace')

    def test_legacy_targets_stage(self):
        for mode in ('World', 'Classic'):
            with self.subTest(mode=mode):
                target = self.stage(mode) / 'script/depends'
                target.mkdir()
                (target / 'other.lua').write_text('wrong')
                result = self.legacy(mode)
                self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
                self.assertEqual(snapshot(target), snapshot(self.source))
                self.assertFalse((self.project / 'script/depends').exists())

    def test_local_launch_refuses_incomplete_source(self):
        self.stage('World')
        (self.source / REQUIRED[0]).unlink()
        result = self.legacy('World')
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('logger.lua', result.stderr)

    def test_recheck_does_not_repair_or_delete(self):
        stage = self.stage('Classic')
        sync(self.source, stage)
        target = stage / 'script/depends'
        (target / 'other.lua').write_text('changed')
        with self.assertRaises(ValueError):
            sync(self.source, stage, check_only=True)
        (target / 'unknown.lua').write_text('user')
        with self.assertRaises(ValueError):
            sync(self.source, stage)
        self.assertEqual((target / 'unknown.lua').read_text(), 'user')


if __name__ == '__main__':
    unittest.main()
