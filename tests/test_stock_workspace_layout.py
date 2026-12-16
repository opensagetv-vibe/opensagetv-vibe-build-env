"""Stock-only source/mount/dispatch contracts; not hardware/runtime proof."""
from pathlib import Path
import subprocess
import tomllib
import unittest

ROOT=Path(__file__).resolve().parents[1]
MOUNTS={'opensagetv-vibe-build-env':'release-manifest','opensagetv-vibe-ffmpeg-mim':None,
 'opensagetv-vibe-FFmpeg-Plugin':'ffmpeg-plugin','opensagetv-vibe-core-MCP-Plugin':'core-mcp-plugin',
 'opensagetv-vibe-client-extension-Plugin':'client-extension-plugin','opensagetv-vibe-WebClient-Plugin':'web-client-plugin',
 'opensagetv-vibe-Xmltv-Plugin':'xmltv-import','opensagetv-vibe-tmdb-Plugin':'tmdb',
 'opensagetv-vibe-logo':'logo','opensagetv-vibe-android-client':'android-client','opensagetv-vibe-sagemc-Plugin':'sagemc'}

class Layout(unittest.TestCase):
 def test_active_projects_and_interfaces(self):
  for name,mount in MOUNTS.items():
   repo=ROOT.parent.parent/'projects'/name
   if not repo.is_dir() and ROOT.parent==Path('/workspace'):repo=Path('/workspace')/mount if mount else Path('/project')
   self.assertTrue(repo.is_dir(),name)
   for item in ('AGENTS.md','README.md','TASKS.md','HANDOFF.md','WORKFLOW.md','release.properties','dev.sh','dev.ps1'):
    self.assertTrue((repo/item).is_file(),f'{name}: {item}')
   if (repo/'create_ai_handoff_zip.cmd').is_file():
    self.assertIn('-ProjectRoot "%~dp0."',(repo/'create_ai_handoff_zip.cmd').read_text())
   else:
    self.assertEqual(name,'opensagetv-vibe-client-extension-Plugin')
    self.assertTrue((repo/'scripts/package.py').is_file())
   if Path('/bin/bash').exists():subprocess.run(['bash','-n',str(repo/'dev.sh')],check=True)
 def test_no_custom_core_or_archive_checkout(self):
  for filename in ('checkout-all.ps1','checkout-all.sh','scripts/create-workspace-handoff.ps1','scripts/apply-workspace-handoff.ps1'):
   body=(ROOT/filename).read_text()
   for retired in ("'opensagetv-vibe-core'",'  opensagetv-vibe-core\n',"'opensagetv-vibe-archive'",'  opensagetv-vibe-archive\n'):
    self.assertNotIn(retired,body,filename)
  for filename in ('opensagetv-vibe-dev.ps1','opensagetv-vibe-dev.sh'):
   body=(ROOT/filename).read_text()
   self.assertIn('external-workspace-v8',body)
   self.assertNotIn(':/workspace"',body)
   self.assertIn('data_mounts' if filename.endswith('.sh') else 'dataMounts',body)
   self.assertNotIn(':/workspace/artifacts',body)
   self.assertIn('sagetvopen-sagetv-server-java11-gpu',body)
   self.assertIn('/workspace/stock-reference',body)
   self.assertNotIn('opensagetv-vibe-core:/work/sagetv',body)
 def test_owner_storage_is_initialized_and_private_roots_are_not_bound(self):
  windows=(ROOT/'opensagetv-vibe-dev.ps1').read_text()
  linux=(ROOT/'opensagetv-vibe-dev.sh').read_text()
  self.assertIn("Join-Path $owner.FullName 'workspace.py'",windows)
  self.assertIn('& python $initializer',windows)
  self.assertIn('"${dataSource}:/workspace/$($owner.Name)"',windows)
  self.assertIn('python3 "$owner/workspace.py"',linux)
  self.assertIn('$data_source:/workspace/$(basename "$owner")',linux)
  for body in (windows,linux):
   self.assertNotIn(':/workspace/_EMAIL',body)
   self.assertNotIn(':/workspace/_deleteme',body)
 def test_registry_keeps_upstream_publication_separate(self):
  entries=tomllib.loads((ROOT/'config/github-projects.toml').read_text())['projects']
  projects={item['name']:item for item in entries}
  self.assertNotIn('opensagetv-vibe-core',projects)
  self.assertNotIn('opensagetv-vibe-archive',projects)
  self.assertFalse(projects['sagetvopen-sagetv-server-java11-gpu']['publish'])
  self.assertTrue(projects['opensagetv-vibe-build-env']['pilot'])
 def test_required_tooling_and_keys_remain(self):
  source=(ROOT/'scripts/dev-entrypoint.sh').read_text()
  for token in ('ADB_VENDOR_KEYS="$android/../../workspace/opensagetv-vibe-android-client/persistent/adb/adbkey"','command -v smbclient','package_mim_plugin_runtime','run_android_suite'):
   self.assertIn(token,source)
  for name in ('ffmpeg-plugin','core-mcp-plugin','client-extension-plugin','web-client-plugin','xmltv-import','android-client'):
   for wrapper in ('opensagetv-vibe-dev.ps1','opensagetv-vibe-dev.sh'):
    self.assertIn('/workspace/'+name,(ROOT/wrapper).read_text())

if __name__=='__main__':unittest.main()
