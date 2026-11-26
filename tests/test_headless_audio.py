"""Headless media readiness remains local, optional and non-destructive."""
from pathlib import Path
import unittest
ROOT=Path(__file__).resolve().parents[1]
class AudioReadiness(unittest.TestCase):
    def test_local_daemon_is_reused_without_cookie_or_tcp_export(self):
        source=(ROOT/'scripts/prepare-headless-audio.sh').read_text(encoding='utf-8')
        for token in ('/opt/opensagetv-vibe/web-python/bin/python3','pactl info >/dev/null 2>&1',
                      'pulseaudio --start','pactl list short sinks'):
            self.assertIn(token,source)
        for forbidden in ('auth-anonymous','module-native-protocol-tcp','--kill','pactl unload','sudo'):
            self.assertNotIn(forbidden,source)
    def test_setup_owns_optional_packages(self):
        source=(ROOT/'scripts/setup-webkit.sh').read_text(encoding='utf-8')
        self.assertIn('pulseaudio pulseaudio-utils gstreamer1.0-gl',source)
        self.assertIn('prepare-headless-audio.sh',source)
if __name__=='__main__':unittest.main()
