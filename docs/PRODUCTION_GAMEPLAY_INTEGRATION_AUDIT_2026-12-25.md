# NIGHTWIRE — Production Gameplay Integration Audit

**Date:** 2026-12-25  
**Branch:** `engine-development`  
**Scope:** UI-to-runtime wiring, player-facing operations, episode data and release readiness  
**Status:** Audit in progress; one UI eligibility defect fixed and covered by regression test.

## Executive result

The first episode is playable end-to-end and its save/reload path is covered by CI. The reusable runtime is substantially more complete than the current production integrations. Several screens intentionally remain presentation shells or explicit unavailable states. They must not be described as completed services.

## Findings

### P1 — Daily reward reset UI could advertise an unavailable action

**Evidence:** `_show_reward_reset_confirmation()` previously treated any active episode as sufficient UI eligibility, even when episode data did not set `reward_reset.eligible`. The runtime independently rejected the command unless the episode's reset policy and condition passed, so this was a misleading UI state rather than an authorization bypass.

**Change:** UI enablement now follows the episode's explicit `eligible` flag only. The runtime's `NightwireProgressionSystem.validate_daily_reset()` remains authoritative.

**Regression:** `tests/ui_navigation_smoke.gd` verifies that an active app with `eligible=false` leaves RESET disabled and `eligible=true` enables it.

### P1 — WebFox search is not connected

**Evidence:** `_submit_webfox_search()` validates empty input, stores the query, sets status to unavailable and tells the player no results were generated.

**Release requirement:** Integrate a controlled HTTPS search backend (or approved browser provider), with timeout, cancellation, response validation, content safety, offline/error states and episode permission checks. Do not add private API credentials to the Godot client. Until then, retain the explicit unavailable state.

### P1 — Shop purchases and restore are presentation-only

**Evidence:** `_build_shop_screen()` currently uses buttons that only show “Purchase flow will be connected later” and a restore button that reports the provider integration is pending. Configured offer cards are not proof of a store transaction.

**Release requirement:** Add Android billing through a backend-verified purchase flow. Validate product IDs and localized price from the store, verify purchase tokens server-side, make grants idempotent, handle pending/cancelled/refunded/restored states and test sandbox purchases. No client-side currency grant on tap.

### P1 — Episode release service has no deployment endpoint configured

**Evidence:** `NightwireEpisodeReleaseClient` and `NightwireEpisodePackageStore` exist, but the app requires a deployment-supplied HTTPS endpoint. No production backend URL or credentials are present in this repository.

**Release requirement:** Deploy catalogue/manifest, package delivery, checksum/signature policy, version compatibility, rollout/rollback and operational monitoring. Keep repository credentials on the backend. The client must continue to support installed validated episodes offline.

### P2 — Achievement UI does not yet expose the runtime claim transaction

**Evidence:** The runtime supports `achievement.claim`, but the current achievements screen only renders configured achievement data and progress; it has no claim action. Signal Zero currently supplies no achievement definitions in its episode package.

**Release requirement:** Define achievement completion and payload data in episode JSON, derive completion from runtime conditions, show claimed/unclaimed state from player state, and expose a claim button only when eligible. Route all claims through `achievement.claim` and verify save/reload and duplicate-claim rejection.

### P2 — Map, gallery and story media depend on episode/provider content

**Evidence:** Signal Zero marks Map excluded and supplies no stories. The map renderer consumes episode-provided place data; gallery/story renderers consume episode-provided media. Map review/rating/provider data is explicitly not a live service.

**Release requirement:** Keep excluded surfaces absent. Before enabling them in a release episode, provide licensed/owned media, safe package-relative asset references, map attribution and a real provider for any third-party hours/reviews/ratings. Player ratings/saved places need a durable player-state transaction.

### P2 — Physical Android verification remains outstanding

**Evidence:** CI runs Godot 4.3 headless validation and representative viewport tests. It does not verify actual Android keyboard behavior, safe areas, audio focus, lifecycle interruptions, media decoding, touch ergonomics or device-specific GL Compatibility performance.

**Release requirement:** Run a device matrix on representative low/mid-range Android hardware, test portrait orientation, keyboard and Back behavior, notification/call interruption, offline mode, storage pressure and resume after process death. Generate signed APK/AAB only after the project release gate and owner authorization.

## Current Signal Zero feature configuration

- Messenger: unlocked.
- Profile: unlocked.
- Calls: included but locked.
- Evidence: included but locked.
- Map, Puzzle and Apps: excluded.
- Shop: unlocked, but store checkout/restore are not integrated.
- No daily rewards or achievements are currently defined in the episode package.
- No story circles are supplied.

## Next implementation sequence

1. Finish the achievement data contract and wire the achievements screen to runtime claim transactions.
2. Add an episode-driven integration test for claim eligibility, duplicate prevention and save/reload.
3. Audit all remaining UI actions for either an authoritative runtime command or an explicit unavailable state.
4. Define the backend contracts for release catalogue, search and billing before wiring live services.
5. Run physical Android QA; do not claim release readiness from headless CI alone.

## Validation

The new daily-reset UI regression is included in the existing `ui` and `full` GitHub Actions suites. The branch CI result must be checked after this audit commit.
