import importlib.util
import json
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import patch
import zipfile

SCRIPT = Path(__file__).resolve().parents[1] / 'scripts/retire-runtime-zips.py'
spec = importlib.util.spec_from_file_location('retire_zips', SCRIPT)
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)


class RetirementTest(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        (self.root / 'AGENTS.md').write_text('workspace')
        self.repo = self.root / 'projects' / module.PROJECT
        self.repo.mkdir(parents=True)
        self.output = self.root / 'workspace' / module.PROJECT / 'output/plugin'
        self.output.mkdir(parents=True)
        (self.repo / 'release.properties').write_text('VERSION=0.4.40\n')
        self.policy = self.root / 'policy.json'
        self.policy.write_text(json.dumps({'schema': 1, 'project': module.PROJECT,
                                         'pinnedVersions': {'0.4.16': 'rollback'}}))
        for item in ('0.4.15', '0.4.16', '0.4.39', '0.4.40', '0.4.41'):
            for platform in ('Linux', 'Windowsx64'):
                with zipfile.ZipFile(self.package(platform, item), 'w') as archive:
                    archive.writestr('plugins/runtime/test', item)
        self.git = patch.object(module.subprocess, 'run', return_value=subprocess.CompletedProcess([], 0, b'', b''))
        self.git.start()
        self.addCleanup(self.git.stop)

    def package(self, platform, item):
        return self.output / f'OpenSageTVVibeMIMRuntime{platform}-{item}.zip'

    def run_retirement(self, execute=False):
        return module.retire(self.root, self.policy, execute)

    def test_dry_run_preserves_all_files(self):
        row = self.run_retirement()
        self.assertEqual(2, len(row['moves']))
        self.assertEqual(10, len(list(self.output.glob('*.zip'))))
        self.assertFalse((self.root / 'workspace/_deleteme').exists())

    def test_move_is_hashed_recoverable_logged_and_idempotent(self):
        row = self.run_retirement(True)
        self.assertEqual(2, len(row['moves']))
        for item in row['moves']:
            self.assertFalse((self.root / item['source']).exists())
            self.assertEqual(item['sha256'], module.sha(self.root / item['destination']))
        self.assertTrue((self.root / row['receipt']).is_file())
        self.assertIn('Recoverable', (self.root / 'workspace/shared/output/CLEANUP_REPORT.md').read_text())
        self.assertEqual([], self.run_retirement(True)['moves'])

    def test_partial_or_corrupt_current_blocks_all_moves(self):
        self.package('Linux', '0.4.40').write_bytes(b'broken')
        with self.assertRaises(zipfile.BadZipFile):
            self.run_retirement(True)
        self.assertTrue(self.package('Linux', '0.4.15').exists())

    def test_existing_destination_blocks_without_overwrite(self):
        target = self.root / 'workspace/_deleteme' / module.PROJECT / 'output/plugin' / self.package('Linux', '0.4.15').name
        target.parent.mkdir(parents=True)
        target.write_bytes(b'original retired package')
        with self.assertRaises(FileExistsError):
            self.run_retirement(True)
        self.assertEqual(b'original retired package', target.read_bytes())

    def test_external_package_is_not_confused_with_historical_tracked_path(self):
        with patch.object(module.subprocess, 'run', return_value=subprocess.CompletedProcess(
                [], 0, b'output/plugin/OpenSageTVVibeMIMRuntimeLinux-0.4.15.zip\0', b'')):
            row=self.run_retirement(True)
            self.assertEqual(2,len(row['moves']))

    def test_reparse_and_escape_refused(self):
        with self.assertRaises(ValueError):
            module.guarded(self.root, self.root / '..' / 'escape')
        try:
            (self.root / 'link').symlink_to(self.repo, target_is_directory=True)
        except OSError:
            self.skipTest('Host disallows symlink creation; Unix gate must exercise it')
        with self.assertRaisesRegex(ValueError, 'traversal'):
            module.guarded(self.root, self.root / 'link' / 'output/plugin')

    def test_unknown_file_and_future_version_preserved(self):
        (self.output / 'user-fixture.zip').write_bytes(b'unique')
        self.run_retirement(True)
        self.assertEqual(b'unique', (self.output / 'user-fixture.zip').read_bytes())
        self.assertTrue(self.package('Linux', '0.4.41').exists())

    def test_wrapper_hooks_are_after_success_and_host_scoped(self):
        root = SCRIPT.parents[1]
        ps = (root / 'opensagetv-vibe-dev.ps1').read_text()
        sh = (root / 'opensagetv-vibe-dev.sh').read_text()
        self.assertIn('if ($gateStatus -ne 0) { exit $gateStatus }', ps)
        self.assertLess(ps.index('if ($gateStatus -ne 0)'), ps.index('scripts/retire-runtime-zips.py'))
        self.assertIn('set -euo pipefail', sh)
        self.assertIn('ffmpeg-runtime-package|all|release|runtime-all)', sh)
        self.assertIn('scripts/retire-runtime-zips.py', sh)


if __name__ == '__main__':
    unittest.main()
