# OpenSageTV Vibe build-environment tasks

> **Pre-commit task maintenance:** Immediately before every repository commit, move
> completed `[x]` items out of active sections and into
> `## Checklist change ledger`. Preserve IDs, evidence, and context; never
> discard completion history. Active sections contain unchecked work only.

This is the only active backlog for this repository. Completed work moves to
the checklist change ledger; release evidence is also recorded in
`CHANGELOG.md` and `HANDOFF.md`.



- [ ] TOP PRIORITY: complete the owning container STOCK-003 manager/playback/
  hardware gates for the official binary stock lane. A canonical source-rebuild
  lane with proposed GCC/ImageLoader/launcher/reproducibility patches is a
  separate optional upstream qualification, not a stock-runtime prerequisite.

- [ ] Complete the first `web-client-all` gate with the new late-layer Servlet
  and Playwright/Chromium dependencies, then record its exact image identity.

- [ ] Rerun the complete whole-project `all` release pipeline on the final
  published component revisions.
- [ ] Make standalone `release` reject component outputs whose embedded source
  revision differs from the current repository revision.
- [ ] Normalize staged release text so host CRLF checkout policy cannot change
  otherwise identical release hashes.
- [ ] Batch semantic dirty-state detection so Core verification on a Windows
  bind mount does not require the current slow per-file fallback.
- [ ] Remove or normalize unconfigured legacy x264/FFmpeg `distclean` calls so
  ignored legacy clean errors do not pollute clean-build logs.

## Checklist change ledger

- [x] **PUBLISH-001 pilot preparation (2026-11-26).** User authorizes related
  repository/plugin updates. Stock workflow3tests, native-layout workspace
  contracts and affected headless-audio checks precede the serial CI pilot.
  No image registry publication, live server or device mutation.

- [x] **WEBKIT-002 (2026-11-19), dependency of WebClient WEB-104/103.**
  Optional WebKit setup includes local headless audio/GL dependencies and an
  idempotent Unix-only Pulse null-sink readiness helper. Current DEV installed
  Pulse17.0/auto_null and GStreamer GL1.28.2; visible production WebKit20s
  1Mbps/480p output passes225314. Missing sink was only one harness problem:
  offscreen appended video still failed after audio readiness; making the
  test video actually visible corrects that separate condition. Neither is
  evidence of an encoder/Core or physical iPhone regression. No new container,
  image rebuild, ADB reset, live SageTV mutation or publication.

- [x] **WEBKIT-001 (2026-11-10), dependency of WebClient WEB-019.** Add and run
  optional pinned web-python/Playwright WebKit dependency/launch helper inside
  existing dev container; launch PASS. Document actual release-manifest source
  mount, Chromium path and physical-iPhone boundary. Web Client owns its56
  synthetic-transport viewport and8 PWA checks. No image/Core/ADB changes.

- [x] **STOCK-001 controller dependency (2026-11-09).** Default runtime flows
  to pinned official stock binaries and separate image tags; no Vibe Core or
  plugin seed prerequisite. Windows/Linux flavor forwarding, invalid-flavor
  refusal, isolated stock test dispatch and stock-only offline export pass
  focused3-test and twelve-repository workflow contracts. Legacy component
  updates/tests remain explicit Vibe-only. Owning runtime result is container
  artifacts/results/STOCK-003/RESULT.md; manager/GPU/playback remain open there.
  No dependency image rebuild, server change, export or publication performed.

- [x] **SAGEMC-PLUGIN-001 dependency (2026-10-21):** Canonical SageMC-Plugin
  registry/checkout/handoff/source mounts and bounded development-install
  dispatch. Shared workflow, Bash/Python/PowerShell syntax and twelve-project
  handoff selftest pass. Reusable container mount verified; native layout guard
  prevents stale binds. Keys/caches/runtime destinations preserved. Source-only
  pilot CI required before dependent pushes; no image or Core rebuild.

- [x] **PLUGIN-RENAME-001 (2026-10-21):** Four canonical plugin roots now
  drive checkout, dispatch, GitHub registry, handoff and mount migration.
  Workflow contracts, Bash/Python/PowerShell syntax and twelve-project handoff
  selftest pass. Idle unified dev container recreated; four mounts readable,
  named caches/persistent Android identity preserved. No server/runtime rebuild.
  Workspace Android order389 reviewed unchanged; pilot CI required before
  downstream pushes (publication verification remains workspace-owned).

- [x] **XMLTV-PLUGIN-002 dependency (2026-10-18).** Rename active XMLTV
  checkout/registry/handoff/source URLs to opensagetv-vibe-xmltv-Plugin;
  preserve internal mount path and guard its source identity in both wrappers.
  New package dispatch and stock-JAR compile validation; no runtime image
  rebuild or ADB identity reset. Common contracts and independent twelve-
  repository handoff/install self-test pass. XMLTV's own task ledger owns
  lifecycle/packaging/server qualification; no catalog publication implied.

- [x] 2026-10-16 release onboarding: register Client Extension source in the
  shared GitHub gate with a contract preserving the unpublished archive.
  Source publication does not qualify unfinished companion DVD release gates.
  `dev.cmd test` passes shell/Python/workflow contracts and the independent
  twelve-component workspace handoff/install self-test; no runtime/image change.

- 2026-10-08 pre-commit review: synchronize the stock/plugin-first task-fix
  policy and existing companion build dispatch. Root order reviewed at Android
  revision305; unfinished build/runtime tasks remain unchecked. Script/sibling
  workflow contracts pass; no image rebuild or hardware qualification claimed.
