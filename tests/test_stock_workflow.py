"""Focused stock runtime orchestration contracts; no sibling builds required."""
import pathlib
import re
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]


class StockWorkflowTests(unittest.TestCase):
    def function(self, name):
        source = (ROOT/'scripts/dev-entrypoint.sh').read_text()
        return re.search(r'^'+name+r'\(\) \{\n(.*?)^\}', source, re.M | re.S)[1]

    def test_default_and_cross_platform_forwarding(self):
        source = (ROOT/'scripts/dev-entrypoint.sh').read_text()
        self.assertIn('SAGETV_CORE_FLAVOR="${SAGETV_CORE_FLAVOR:-stock}"', source)
        self.assertIn('Only stock SageTV is supported', source)
        self.assertNotIn('core=/work/sagetv', source)
        for name in ('dev.ps1', 'opensagetv-vibe-dev.ps1', 'opensagetv-vibe-dev.sh'):
            self.assertIn('SAGETV_CORE_FLAVOR', (ROOT/name).read_text())

    def test_stock_stage_has_no_vibe_components(self):
        source = self.function('runtime_stage')
        self.assertIn('scripts/stage-stock-core.py', source)
        self.assertIn('prepare-stock-references.py', source)
        for forbidden in ('CORE_PACKAGE=', 'XMLTV_OUTPUT=', 'CORE_MCP_OUTPUT='):
            self.assertNotIn(forbidden, source)

    def test_stock_runtime_and_retired_escape_paths(self):
        self.assertIn('sagetv-server-java11-gpu/tests/runtime.py', self.function('runtime_test'))
        self.assertIn('buildJava11Gpu.py', self.function('runtime_images'))
        self.assertIn('return 2', self.function('release_package'))
        self.assertIn('return 2', self.function('runtime_update_package'))
        source=(ROOT/'scripts/dev-entrypoint.sh').read_text()
        self.assertNotIn('tests/linux-modern/all.sh',source)
        self.assertNotIn('CORE_PACKAGE=',source)
        self.assertNotIn('stage-artifacts.sh',source)


if __name__ == '__main__':
    unittest.main()
