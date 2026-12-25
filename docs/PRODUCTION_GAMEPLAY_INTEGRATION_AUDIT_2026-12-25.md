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

### P2 — Achievement claim integration

**Previous gap:** The runtime supported `achievement.claim`, but the UI had no claim action and Signal Zero had no achievement definitions.

**Implemented on `engine-development`:**
- Added episode-validator checks for unique achievement IDs, titles, safe condition expressions and reward payload shapes.
- Made achievement eligibility condition-driven; a static `completed` boolean is no longer required.
- Added `get_achievement_status()` to expose the active episode's condition result, claimed state and claimability without duplicating condition logic in UI.
- Connected the achievements screen to `achievement.claim`. Claim buttons are enabled only when the runtime reports `can_claim`; the transaction commits through the existing save boundary and the screen refreshes to the claimed state.
- Added four Signal Zero achievements: First Contact, Paper Trail, A Name in the Archive and Signal Zero. The episode now explicitly unlocks the Achievements feature.
- Added runtime regression coverage for locked eligibility, reward payload, duplicate claim rejection and save/reload.
- Added UI regression coverage for a condition-ready claim, currency grant and claimed-state refresh.

**Validation status:** Full GitHub Actions run [51766263702](https://github.com/WAE-Nahiyan/NIGHTWIRE-Modern/actions/runs/51766263702) passed on commit `542ede2619c63f856351625057884054a5e10b2d`. Project parse, startup, UI navigation and interactions, runtime/state/transaction tests, Signal Zero end-to-end save/reload, and world/hacker tests all passed.

**Remaining requirement:** Physical Android interaction QA and balance review of achievement rewards before release.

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
- Achievements: unlocked; four episode-defined condition-gated rewards are configured and wired to runtime claims.
- Daily rewards: none are currently defined in the episode package.
- No story circles are supplied.

## Next implementation sequence

1. Confirm green CI for the new achievement runtime and UI integration, and fix any failures.
2. Audit all remaining UI actions for either an authoritative runtime command or an explicit unavailable state.
3. Define backend contracts for release catalogue, search and billing before wiring live services.
4. Author a second distinct episode package and add cross-episode regression coverage.
5. Run physical Android QA; do not claim release readiness from headless CI alone.

## Validation

The new daily-reset UI regression is included in the existing `ui` and `full` GitHub Actions suites. The branch CI result must be checked after this audit commit.
