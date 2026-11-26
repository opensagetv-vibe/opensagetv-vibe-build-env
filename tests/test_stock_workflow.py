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
        self.assertIn('SAGETV_CORE_FLAVOR must be stock or vibe', source)
        for name in ('dev.ps1', 'opensagetv-vibe-dev.ps1', 'opensagetv-vibe-dev.sh'):
            self.assertIn('SAGETV_CORE_FLAVOR', (ROOT/name).read_text())

    def test_stock_stage_returns_before_vibe_components(self):
        source = self.function('runtime_stage')
        stock, legacy = source.split('\n  fi', 1)
        self.assertIn('scripts/stage-stock-core.py', stock)
        self.assertIn('return', stock)
        for forbidden in ('CORE_PACKAGE=', 'XMLTV_OUTPUT=', 'CORE_MCP_OUTPUT='):
            self.assertNotIn(forbidden, stock)
        self.assertIn('CORE_PACKAGE=', legacy)

    def test_stock_validation_and_export_do_not_use_legacy_bundle(self):
        for name, required, forbidden in (
            ('runtime_test', 'stock-runtime-validation.sh', 'CORE_SOURCE='),
            ('release_package', 'export-stock-runtime.sh', 'MIM_SOURCE='),
        ):
            stock = self.function(name).split('\n  fi', 1)[0]
            self.assertIn(required, stock)
            self.assertIn('return', stock)
            self.assertNotIn(forbidden, stock)
        self.assertIn('"$SAGETV_CORE_FLAVOR" == vibe', self.function('runtime_update_test'))


if __name__ == '__main__':
    unittest.main()
