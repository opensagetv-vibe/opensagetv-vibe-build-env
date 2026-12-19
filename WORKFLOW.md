# Common project workflow

## Current local storage

DEV layout `external-workspace-v8` binds exact project-owned data roots one by
one, not the entire host workspace. Existing short source aliases stay inside
the container. Do not recreate empty host `android-client`, `tmdb`,
`release-manifest` or other alias folders; they are obsolete. Existing image,
named cache volumes and persistent ADB identity remain unchanged.

Run this project's `python workspace.py` from any directory to recreate
`../../workspace/opensagetv-vibe-build-env/tmp`, `output` and `persistent`.
Build/test/run entrypoints use these external folders; source stays here.
`tmp` holds caches/staging/active captures; `output` holds packages, fixtures
and compact results; `persistent` holds local settings, credentials and keys.
Do not delete the whole workspace without backing up persistent data and
private email. Missing folders are recreated; missing unique contents are not.
Retire obsolete owned data to `workspace/_deleteme/opensagetv-vibe-build-env/` with its
original relative path. Never empty it automatically. Emails belong only in
`workspace/_EMAIL/` and never in Git/packages. Older artifact paths below are
historical; see `workspace/shared/output/STOCK-CLEANUP-001/LAYOUT_MOVES.jsonl`
for the hash-verified relocation map. Shared scripts now live in
`projects/shared/scripts/`, but this project's initializer is self-contained.

## Task evidence lifecycle (current workspace layout)

Use this project's `python workspace.py` before writing task data. Active raw
captures, logs and staging belong in `../../workspace/opensagetv-vibe-build-env/tmp/active/<task-ID>/`;
compact results belong in `../../workspace/opensagetv-vibe-build-env/output/results/<task-ID>/`.
The root `../../artifacts/` path and project-local `artifacts/` capture roots
are legacy paths, not destinations for new output. Update old tool arguments
before running them; do not recreate those folders.

At task closure, preserve the compact result and any unresolved failure or
canonical input. Preview `python -B ../shared/scripts/workspace-artifacts.py
retire --project opensagetv-vibe-build-env --task TASK-001 --reason "completed and reviewed"`,
then rerun with `--execute` in the same session after checking the exact
source/destination. This moves redundant raw data to
`../../workspace/_deleteme/opensagetv-vibe-build-env/tmp/active/<task-ID>/` with a verified
receipt; it never permanently deletes it. If evidence is mixed, first isolate
only the reviewed redundant files and use the exact-path retirement tool.
Run `python -B ../shared/scripts/workspace-artifacts.py audit` after the test
session to catch old roots and result-backed raw folders that still need review.
A result is a review candidate, not automatic proof that all raw data is safe
to retire. The canonical cleanup report is
`../../workspace/shared/output/CLEANUP_REPORT.md`.


## Stock-only workflow (supersedes historical lanes below)

The custom Core, archive and Vibe runtime projects are permanently retired.
Do not clone, build, package or restore them automatically. The supported
runtime is the sibling `sagetvopen-sagetv-server-java11-gpu` upstream checkout.
Its source/tools bind at `/workspace/container`; pinned read-only upstream
API/STV inputs bind at `/workspace/stock-reference` and are verified by
`scripts/prepare-stock-references.py`. They are NOT a Core build or runtime.

Use component test/build/package commands for clients/plugins. `all` now
validates/builds those components plus the official stock GPU image; it never
builds Core, seeds add-ons, publishes images or assembles a custom-Core bundle.
`core`, legacy component-copy update, bundled `release` and blanket `clean`
commands fail explicitly. Application add-ons use the SageTV plugin manager.
The upstream GPU Docker PR/publication stays separate from Vibe source pushes.
Its maintainer owns Docker Hub. Current local image tags are not registry pushes.

Workspace handoff creation/application now covers eleven active build/client/
plugin checkouts, not retired Core/archive/runtime repositories. The stock
Docker contribution is maintained through its own upstream checkout/PR.
Historical examples below are background only when they mention retired lanes.

## Generated runtime ZIP retirement

In a managed workspace (`AGENTS.md` beside `projects/`), successful
`ffmpeg-runtime-package`, `all` and `runtime-all` now finish with
host-side `scripts/retire-runtime-zips.py --workspace <root> --execute`.
Both current-platform ZIPs must exist and pass CRC; failed packaging/tests
never trigger retirement. Python 3 is needed on the host for this cleanup
step (`python` on Windows, `python3` on Linux). The DEV container has no
workspace-root bind and cannot safely perform these moves itself.

Keep the authoritative current version, newest earlier version, newer versions
and every reasoned active-test/rollback pin in `config/runtime-zip-retention.json`.
Register a version there BEFORE deployment/testing needs its local rollback;
remove the pin only after the owner confirms it is no longer needed. Existing
AMD pins remain conservative pending that review. No age-based cleanup.
Only exact generated MIM runtime ZIP names in its `output/plugin/` qualify;
tracked files, unknown names, source, fixtures and non-ZIP metadata stay put.

Run without `--execute` for a read-only plan. Moves preserve the original
workspace-relative path under root `deleteme/`, verify SHA256, refuse reparse
paths/collisions, and journal each completed move plus CLEANUP_REPORT.md.
No permanent deletion, quarantine or duplicate staging. If blocked, report
the exact path, release its owner and reconcile the receipt before retrying.
Emptying `deleteme` is the user's separate action that actually frees space.

## Optional WebKit engine setup

For actual headless playback, run `scripts/prepare-headless-audio.sh` inside
the same DEV container before launching WebKit. Optional setup installs Pulse
and GStreamer GL; readiness reuses the existing Unix-only user daemon/null sink
without resetting devices, ADB or another service. Never dump `pactl info`
into evidence (it includes a cookie fingerprint). A null sink is not acoustic
proof. Keep the tested video visibly inside the viewport: the WEB104 appended
offscreen element still failed after backend readiness; actual fixed/full-page
video passes with unchanged production assets and encoder.

For affected Web Client mobile/PWA checks, run
`docker exec opensagetv-vibe-dev bash /workspace/release-manifest/scripts/setup-webkit.sh`.
Use its pinned web-python for the browser tests and
`CHROMIUM_PATH=/usr/local/bin/vibe-chromium` for Chromium. The mounted build-env
source is `/workspace/release-manifest`; `/project` depends on the invoking
component. No host SDK, new container, ADB reset or SageTV runtime change.
The helper is idempotent and fails if installation or engine launch fails;
never substitute a skipped WebKit result for an actual iPhone pass.

## Stock runtime is the default

Runtime stage/build/test/release commands default to `SAGETV_CORE_FLAVOR=stock`:
pinned official binaries, separate stock image tags, clean separate appdata,
and add-ons only through SageTV's plugin manager. No Core source build or
XMLTV/MCP output is needed for that runtime lane. OS/Java/GPU packages remain
image-owned. `SAGETV_CORE_FLAVOR=vibe` explicitly retains the legacy comparison
lane; component-copy updates and tests are refused for stock. A successful
runtime image build does not prove plugin catalog availability or GPU playback.

## Task fix and server-boundary policy

Apply this policy to every task workflow, including dependency fixes across
Vibe repositories. Fix and test necessary plugins and update the test-server
plugin without asking again solely for repository-boundary approval.

Prefer client fixes, then the owning stock-compatible plugin. All commissioned
servers, including `.232`, preserve stock Sage.jar, bundled Core natives and
stock FFmpeg. Missing interfaces use supported plugin/container options or stay
documented unavailable; never patch Core as a production or testing fallback.

Stock `.175` installation changes are limited to plugin installation/update.
Do not modify its stock Sage.jar, stock FFmpeg, Core binaries, or server
installation/configuration files. Preserve user settings, recordings and
unrelated clients; reversible supported SageTV playback APIs remain allowed.

Stock `.232` restarts are authorized for task updates without asking
again; coordinate them with active test guards and preserve data/settings.
  Always ask the user before restarting stock `.175`, even when it appears idle,
  unless an explicit user-granted bounded restart window is active. Record
  its UTC expiry in the task/handoff, and check expiry and revocation before
  every restart. After expiry or revocation, ask again; stock files stay protected.

Update owning TASKS.md, linked dependencies and the workspace suggested order
as work changes; move completed checkoffs into the checklist change ledger.
Test only affected gates, preserve unrelated completed matrices, and do not
stop independent authorized work for a status question or a dependency-only
permission request. Unrelated work, publication, destructive actions and
interruption of recordings/other users still require their own authority.

Every supported OpenSageTV Vibe repository exposes the same root interface:

```text
dev.cmd test|validate|build|install|all
./dev.sh test|validate|build|install|all
update.cmd
./update.sh
create_ai_handoff_zip.cmd
```

Paths are resolved from the launcher location, not the caller's working
directory. Component commands delegate to this repository's installed unified
image/container. `install` is component-specific and reports `SKIPPED` when a
repository produces only an artifact.

The build-environment root also exposes extended unified commands such as
`android-all`, `runtime-image-status`, `runtime-images`,
`runtime-update-package`, and `runtime-update-test`. These still reuse the one
`opensagetv-vibe-dev` container. Application-component updates are installed
in appdata and do not rebuild the runtime image; an image rebuild is reserved
for Ubuntu/Java/driver/system-library or container-infrastructure changes.
Both Windows and Linux wrappers forward only the documented commissioning and
runtime-control variables.

Update ZIPs are downloaded to `artifacts/downloads`. They must be named
`<PACKAGE_ID>-v<version>-changed-files-only.zip` (with `PACKAGE_ID` from
`release.properties`), contain `release.properties`,
the complete `PROJECT_MANIFEST.sha256`, changed files, and
`release-deletions.lst`. The update runner rejects corrupt, duplicate, unsafe,
or hash-mismatched packages before extraction, then resumes test, validation,
build, and install using state under `artifacts/update_runner`.

`create_ai_handoff_zip.cmd` builds the matching changed-files package with the
current documentation and workflow files. Never place credentials, appdata,
recordings, private signing keys, or generated build output in a handoff ZIP.

From this repository, `create_workspace_handoff_zip.cmd` creates all twelve
component packages plus one workspace bundle. Its included
`APPLY_WORKSPACE_HANDOFF.cmd` verifies and applies each package, then runs the
same resumable test/validate/build/install gates in dependency order.
`install_workspace_handoff_zip.cmd [ZIP] [PROJECTS_ROOT]` also extracts the
outer bundle and removes only its temporary extraction directory afterward.

When a task is completed, remove it from that repository's `TASKS.md`, record
the verified result in `CHANGELOG.md` and current takeover state in
`HANDOFF.md`, and mirror the active workspace dependency in root `task.md`.
Do not create version-specific Markdown or text status files.

## GitHub pull, push, and release gate

Every Vibe repository update is governed by `config/github-projects.toml` and
the fail-closed shared gate:

```text
github_change_gate.cmd audit
./github_change_gate.sh audit
```

The audit checks repository identity, default branch, clean state, origin
ancestry, outgoing author/committer identity, diff integrity, and the required
repository workflow before any push. For a multi-repository update, push only
the configured pilot (`opensagetv-vibe-build-env`), then require:

```text
github_change_gate.cmd verify-head --project opensagetv-vibe-build-env
```

Only after that passes may the next repository be pushed. Run `verify-head`
after each push and stop on the first failure. Use `verify-pr` with every
required target check before opening another PR, and `verify-release` after
publication to ensure the release tag identifies current `HEAD` and all public
assets have GitHub digests. Never publish all repositories concurrently before
the pilot succeeds.
