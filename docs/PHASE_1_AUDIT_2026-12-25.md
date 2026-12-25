# NIGHTWIRE Phase 1 Repository Audit

**Audit date:** 2026-12-25  
**Repository:** `WAE-Nahiyan/NIGHTWIRE-Modern`  
**Working branch:** `engine-development`  
**Audit-start commit:** `fcffed53a65099c5fc0aaadc994ce4d12f2166cf`  
**Hardening snapshot:** `78d78db47a84c6210150b8761f7291d7e8c534e9`  
**Engine target:** Godot 4.3 Stable, GDScript, Android portrait, GL Compatibility

This is an implementation audit, not a release approval. File presence and headless smoke coverage do not establish complete gameplay or device readiness.

## 1. Repository and branch state

- `engine-development` is the active implementation branch. All changes in this audit were committed there.
- `main` was read only. Its inspected head was `e4fd338c2079669e0d95fe94224e08ef7c7a7b47`.
- GitHub branch metadata returned `protected: false` for both `main` and `engine-development`. Required status checks are not enforced. Documentation that previously called `main` protected was inaccurate. Configure branch protection/rulesets in GitHub repository settings before relying on release-branch protection.
- Pull request #2, “Build NIGHTWIRE episode runtime foundation”, is still open and draft. GitHub currently reports it as not mergeable / dirty. It was not merged or retargeted.
- The inspected repository tree contained 79 entries, including 23 GDScript files, three smoke-test scripts, one bundled episode fixture, project configuration and the detailed product/engine contracts.

## 2. Project configuration

Verified in `project.godot`:

- Godot feature version: 4.3.
- Logical viewport: 480 × 1066 portrait.
- Stretch mode: `canvas_items`; aspect: `expand`.
- Renderer: GL Compatibility, including the mobile renderer setting.
- Main scene: `res://scenes/main.tscn`.

The project configuration matches the agreed Android 2D baseline. This is configuration inspection, not physical-device verification.

## 3. CI and Android packaging policy

### Defect found

The former `.github/workflows/android-preview.yml` ran on every push to `engine-development`, then exported and uploaded an Android debug APK. This contradicted the master plan's test-only CI and no-APK-before-complete-game gate.

Two pre-removal runs completed APK exports:

- Run `51722336452`, commit `fcffed53...`: APK artifact approximately 27.6 MB.
- Run `51726589736`, commit `0c32f718...`: APK artifact approximately 27.6 MB. This second run had already started before the workflow deletion commit landed.

Those historical Actions artifacts remain subject to their configured retention expiry. They were created by the old workflow; they are not evidence of a completed game or release readiness.

### Change made

- Removed `.github/workflows/android-preview.yml`.
- Added push validation for `engine-development` to `.github/workflows/ui-validation.yml`.
- Kept pull-request validation for PRs targeting `main` and manual suite selection.
- The remaining workflow runs Godot 4.3 parsing, main-scene startup, UI navigation, engine runtime, and world/hacker smoke tests. It has no Android export job.
- Updated `README.md` and this master plan to state that CI is test-only and Android packaging waits for the complete-game gate and explicit owner authorization.

### Validation history after the CI change

- Run `51726592043` confirmed parsing and main-scene startup, then exposed the UI component error described below.
- The next UI run exposed a compact-width shop header overflow at 320 × 568.
- The currency-pill layout was tightened in commit `78d78db...`.
- Full validation run `51727030747` completed successfully on commit `78d78db...`: project parsing, main-scene startup, UI navigation, engine runtime, and world/hacker smoke suites all passed. [View GitHub Actions run](https://github.com/WAE-Nahiyan/NIGHTWIRE-Modern/actions/runs/51727030747).

## 4. Implementation inventory

### Engine foundations present

The following GDScript foundations exist and contain substantive logic:

- Episode schema/manifest validation and rejection of executable episode content.
- Local episode JSON loading, checksum validation, staging, backup and recovery.
- Configurable HTTPS release-service adapter.
- Episode runtime, stable IDs, command envelopes, per-session duplicate-command cache and command routing.
- Allow-listed condition evaluation and declarative effects.
- Event scheduling and event dispatch.
- Player state, currencies, inventory, profile, flags, progress and save service.
- Choice handling, premium currency checks, rewards and achievements.
- Call state machine and teardown.
- File-transfer request/status/cancel/retry handling.
- Episode-driven character/group world state and scoped hacker actions.

These are useful foundations, not proof that every path is complete or transactionally safe.

### Architecture concentration

- `scripts/main.gd` is approximately 4,025 lines and currently owns a large amount of screen construction, navigation, local presentation state, media presentation, calls, attachments and UI callbacks.
- `scripts/engine/episode_runtime.gd` is approximately 1,040 lines and combines runtime lifecycle, command dispatch, story state, persistence coordination and several domain handlers.
- The current implementation has no separate production media/package-asset service or dedicated messenger/dialogue modules matching the full logical module boundaries in the architecture document.
- Refactor incrementally behind existing contracts and stable IDs. Do not replace the working runtime with a speculative rewrite.

## 5. Confirmed gaps and risks

### High priority: state and transaction correctness

1. **Save result is not enforced by command submission.** `submit_command()` persists accepted/pending commands but does not check or propagate the result of `save_player()`. A command can be reported accepted even if persistence fails. The command/result contract needs an explicit persistence-failure policy.
2. **Choice outcome is not atomic with premium payment and choice recording.** `_command_submit_choice()` dispatches the configured outcome event before spending premium currency and recording the choice. If a later step fails, the event's effects may already have changed state. This must become a staged transaction or support rollback/compensation.
3. **Effect preflight is not full rollback.** `NightwireEffectExecutor.apply_all()` validates the full batch first, which prevents malformed/unauthorized trailing effects from applying earlier effects. It still applies effects sequentially; a runtime failure during application can leave earlier effects committed. Atomicity must be proven or implemented.
4. **HUD currency is not authoritative.** `coins` and `gems` in `scripts/main.gd` are initialized to zero and have no assignments. Currency pills read those local values instead of consistently reading `NightwirePlayerState`. Premium-choice sheet balance does read the runtime state. This discrepancy should be corrected.

### High priority: episode packages and delivery

1. The release client has an empty endpoint by default. The production backend URL/API/auth contract remains unconfigured; no endpoint should be guessed.
2. The package store downloads/installs one JSON episode document (with a 5 MiB limit). It does not yet install a complete package archive with its referenced media assets.
3. The bundled `ep01_signal_zero` fixture currently declares 3 characters, 3 conversations and 42 events, but its `media` collection is empty. It is a useful runtime fixture, not a complete multimedia episode.
4. No client-side private GitHub credentials were found or should be added. Private repository access must remain server-side.

### UI integration and placeholders

- The settings drawer's displayed player identifier is a fixed placeholder, not a player-state binding.
- Save/load slots use the save service. Reset Episode, Restart Story and Delete Account explicitly remain unconnected and do not mutate state.
- Add Contact currently creates only a local request preview; no contact service is connected.
- Help, privacy, newsletter and personalized-offer destinations are placeholders.
- Language selection only supports English; other visible language entries are unavailable.
- Notification preferences persist locally, but Android OS notification permission is not requested in the current UI preview.
- Cosmetic catalogues (avatars, frames and backgrounds) and the app catalogue are hardcoded in `scripts/ui/ui_catalog.gd`, rather than being fully supplied by episode/player catalog data.
- Locked cosmetic dialogs correctly state that store purchases are not connected and do not deduct currency.
- Shop offer buttons and Restore Purchases are presentation-only; no billing provider is connected.
- Profile sharing is not connected to the Android share sheet.
- Map and WebFox screens must not claim real provider/backend results until those services are configured.
- Chat and choice code still contains local preview fallbacks when no active episode is running. Production paths must not silently rely on those fallbacks.

### UI test defects found and corrections made

1. `scripts/ui/ui_components.gd` attempted to set `Control.custom_maximum_size`, which is not a Godot 4.3 Control property. This produced repeated script errors and null child additions. Removed the invalid property and compacted the currency pill.
2. The UI smoke test expected story comments to use an `AcceptDialog`, while the implementation correctly used the shared custom modal layer. Updated the test to assert the actual shared modal and episode-authored comment.
3. The next run exposed the shop page exceeding a 320 px viewport (336 px minimum width). The currency pill was reduced and made responsive in commit `78d78db...`. Re-run required.

## 6. Test and device status

- The pre-hardening CI run on `fcffed53...` passed project parsing, engine runtime smoke and world/hacker smoke, but that workflow also exported an APK.
- After removing the exporter, CI correctly ran as a test-only workflow. The first two UI runs failed on concrete UI defects and were used to drive the fixes above.
- The latest full headless validation run on `78d78db...` passed all five stages: project parsing, main-scene startup, UI navigation, engine runtime, and world/hacker smoke.
- Headless smoke tests do not replace physical Android testing.
- No physical-device QA was performed during this audit: touch targets, safe areas, keyboard behavior, scrolling, audio/video, notification permission, app lifecycle and performance remain unverified on hardware.

## 7. Ordered next work

1. Finish the current CI run and resolve any remaining UI/runtime failures.
2. Have the repository owner enable branch protection for `main` and configure required CI checks. The current GitHub metadata reports both branches unprotected.
3. Fix save-result handling and make choice/payment/effect transactions atomic with regression tests.
4. Bind HUD currency and drawer identity to authoritative player state; move hardcoded catalogues to validated data.
5. Implement complete package asset/media installation and configure the actual backend endpoint contract when supplied.
6. Finish real integrations or keep unavailable controls explicitly disabled/honest: billing, account operations, contact service, native share, OS notifications, map/WebFox providers.
7. Split UI/runtime responsibilities into focused modules incrementally, retaining stable IDs and save compatibility.
8. Complete Episode 1's media, story branches and endings; then validate a second distinct episode on the same engine.
9. Perform complete-game verification and physical Android QA before any Android packaging request.

**Release status: not ready.** No APK/AAB should be produced until the complete-game gate passes and the owner explicitly authorizes packaging.
