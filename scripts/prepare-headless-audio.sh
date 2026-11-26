#!/usr/bin/env bash
# WEBKIT-002: a real local null sink for the headless GStreamer media backend.
# No TCP listener, host audio device, system daemon or audible-output claim.
set -euo pipefail
[[ -x /opt/opensagetv-vibe/web-python/bin/python3 && -f /workspace/release-manifest/release.properties ]] || {
  echo 'Run only inside the existing opensagetv-vibe-dev environment.' >&2; exit 2;
}
command -v pulseaudio >/dev/null
command -v pactl >/dev/null
if ! pactl info >/dev/null 2>&1; then
  pulseaudio --start --exit-idle-time=-1 --log-target=stderr
fi
# Do not replace an existing daemon/sink or expose its authentication cookie.
pactl list short sinks | awk '{print "headless_audio_sink=" $2; found=1} END{if(!found)exit 1}'
