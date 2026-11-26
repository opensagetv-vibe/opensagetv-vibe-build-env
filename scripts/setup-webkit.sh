#!/usr/bin/env bash
# Optional browser-test dependency setup INSIDE the unified dev container.
# Never install another Python/SDK, reset ADB, or change a SageTV server.
set -euo pipefail
web_python=/opt/opensagetv-vibe/web-python/bin/python3
[[ -x "$web_python" ]] || { echo 'Run this inside opensagetv-vibe-dev.' >&2; exit 2; }
export NODE_EXTRA_CA_CERTS="${NODE_EXTRA_CA_CERTS:-/etc/ssl/certs/ca-certificates.crt}"
"$web_python" -m playwright install --with-deps webkit
apt-get update
apt-get install -y --no-install-recommends pulseaudio pulseaudio-utils gstreamer1.0-gl
bash "$(dirname "$0")/prepare-headless-audio.sh"
"$web_python" - <<'PY'
from playwright.sync_api import sync_playwright
with sync_playwright() as p:
    browser=p.webkit.launch(headless=True)
    page=browser.new_page()
    page.set_content('<title>WebKit dependency check</title>')
    assert page.title()=='WebKit dependency check'
    browser.close()
print('PASS: pinned unified-environment Playwright WebKit launches')
PY
