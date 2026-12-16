# OpenSageTV Vibe build-environment contributor rules

## Stock runtime priority

Runtime workflows default to pinned official stock binaries, not a Vibe Core
source build. OS/Java/GPU dependencies stay image-owned; application add-ons
use SageTV's plugin manager only. Preserve separate explicit legacy Vibe
tags/appdata. Never let a component-copy install/rollback bypass the stock
boundary, and do not infer manager availability or GPU playback from a build.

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

Read `README.md`, `HANDOFF.md`, `TASKS.md`, and `WORKFLOW.md` before changing
the repository. These instructions apply to humans and every AI assistant.

- `TASKS.md` is the only local backlog. Move completed entries immediately to
  its checklist change ledger and record release evidence in `CHANGELOG.md` and
  current state in `HANDOFF.md`.
- Do not create prompt, review, session, or per-version Markdown/text files.
- Version history belongs only in `CHANGELOG.md`; machine metadata belongs in
  `release.properties`.
- Use the one `opensagetv-vibe-build-env:u26-j11` image and one
  `opensagetv-vibe-dev` container. Do not create phase/component containers.
- Root launchers must resolve from their own location and work from any CWD.
- Generate update/handoff packages only with `create_ai_handoff_zip.cmd`.
- Never claim device, tuner, GPU, Unraid, or network hardware validation from
  host-only tests.
- Release validation is impact-based: rerun only gates the release changes
  could affect. Do not repeat unrelated completed gates. Run the full gate
  suite only when the user explicitly requests it or a broad dependency or
  architecture change requires it, and document that reason and scope.


## Stock-server test-control policy

- For any new testing, commissioning, diagnostic, or automation control, first
  implement or extend the stock-compatible `opensagetv-vibe-core-MCP-Plugin`
  using supported `sage.SageTV.api`/`apiUI` calls and verify it against an
  unmodified stock SageTV server.
- Do not patch `Sage.jar`, add private MiniClient events, or change Core merely
  to make a test easier. Existing public APIs, the bounded MCP bridge, and
  external test tooling are the required first option.
- Never change Core when a production/plugin API gap is found. Document the
  boundary; keep extensions optional/negotiated and stock fallback working.

## Pre-commit task-list maintenance

Immediately before every repository commit, clean `TASKS.md`: move every
completed `[x]` item out of the active task sections and into
`## Checklist change ledger`. Preserve stable IDs, acceptance evidence, order,
and enough source/parent context to understand the result. Never delete
completion history. Active task sections must contain unchecked work only;
checked boxes may appear only inside the checklist change ledger. Regenerate
the project manifest when the repository tracks one.

## External working storage (user 2026-12-09; supersedes older artifact paths)

This repository contains source, documentation and maintained assets only.
Run this project's `python workspace.py` to recreate its own missing folders;
no shared initializer is required. Build/test/run entrypoints must initialize
these paths before writing. Native layout: `../../workspace/opensagetv-vibe-build-env/`:

- `tmp/`: caches, staging, build intermediates and active task captures.
- `output/`: builds, release packages, fixtures and compact test results.
- `persistent/`: local settings, credentials, pairing/signing keys and databases.

Never regenerate missing secrets silently or treat the whole workspace as trash.
Use `workspace/_deleteme/opensagetv-vibe-build-env/<original-relative-path>` for recoverable
retirement after verifying ownership/closure; never empty it automatically.
Private correspondence belongs only in `workspace/_EMAIL`, never in this repo,
Git, build contexts or release packages. No host junctions back into projects.
If an AI receives setup information again, restore it to `persistent/`, not to
source folders, and never log the values. Keep open-failure evidence until closed.
