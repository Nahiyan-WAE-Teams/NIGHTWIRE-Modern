# Phase 2 — Persistence and Command Transaction Hardening

**Date:** 2026-12-25  
**Branch:** engine-development  
**Scope:** Godot 4.3 Stable, GDScript-only. No Android package export.

## Changes made

### Durable command acceptance

NightwireEpisodeRuntime.submit_command() now:

1. Captures the player and active episode runtime snapshots before routing.
2. Defers nested event/schedule persistence while the command is executing.
3. Checks the result of _persist_runtime_progress().
4. Checks the result of save_player().
5. Caches and emits the accepted/pending result only after both persistence steps succeed.
6. Returns persistence_failed and restores the prior player/runtime state when the commit fails.
7. Does not cache a command whose durable commit failed, allowing a safe retry with the same command ID.

Rejected command paths restore the player/runtime snapshots so a partially applied data mutation is not retained.

### Event and scheduler persistence

- A command-triggered event shares the command's persistence boundary. A choice outcome is no longer independently saved before the choice command records its selection and premium payment.
- Standalone event dispatch checks both progress persistence and player-save results, restoring the previous data snapshots when the event cannot be committed.
- Scheduled-event changes made inside a command defer their save until the outer command commits.
- _persist_runtime_progress() now returns the player-state persistence result instead of silently discarding it.

### Save-file cleanup

If promotion of the temporary save file fails, the failed temporary file is removed before returning the error. Existing backup restoration remains in place.

## Regression coverage added

The engine smoke test creates a directory at the configured player-save target to force the save promotion step to fail. It verifies:

- The command returns a rejected persistence_failed result.
- The player's display name is restored to its pre-command value.
- The failed command ID is not cached as accepted.
- Retrying the same command ID after restoring a valid save path succeeds.

## Verification status

The repository's ui-validation.yml workflow is triggered automatically by each development-branch push. The Phase 2 changes are **not verified** until the workflow run for the latest branch head completes with all required stages passing. No physical Android QA has been performed.

## Side-effect staging added — still not a durable outbox

The runtime now has an in-memory post-commit side-effect queue. During a command/event transaction, selected outward effects are recorded instead of being emitted immediately. The queue is flushed only after player and episode progress save successfully; failed/rejected transactions discard it.

Staged effects currently include:

- Notification requests and selected UI methods (typing, hacker intelligence, feature refresh).
- Call-request and call-state signals.
- File-transfer created/updated signals.
- World-change and hacker-intelligence signals.
- Event-dispatched notifications.

The call system exposes a transaction snapshot containing its active call and remaining timer duration. Failed synchronous commits restore that snapshot and re-arm the prior timer. World-director state is reconstructed from the prior episode runtime snapshot on rollback. Scheduled-event timeout handling now commits schedule removal and event effects together; a failed save restores the due schedule, while a rejected event consumes the failed due schedule without retaining partial state/effects.

A regression test forces a standalone event save failure and verifies that its flag mutation is rolled back and its notification is not emitted.

The queue is **in-memory only**. It is not persisted as a transactional outbox and does not provide exactly-once delivery across process death. A crash after the state save but before queue flush can lose an ephemeral presentation effect. Active call state is also transient; timer restoration covers synchronous commit failure, not process-death recovery.

## Remaining work — do not call this fully atomic yet

1. Verify the latest full CI run after the call-replacement rollback regression on the final code head.
2. Perform physical Android QA later; headless CI is not device validation.

### Process-death side-effect policy

In-game presentation effects (typing indicators, transient banners, call-ring UI and toast-style notifications) are ephemeral. Durable story consequences, message history, player choices, inventory, currency and transfer state must be committed to player/episode saves before presentation effects are released. A persisted outbox is not required for those ephemeral UI effects. If a future feature introduces an external side effect that must survive process death (for example, OS-level notifications or a remote delivery), implement a persisted outbox with stable IDs and idempotent consumers before enabling it.

## Additional regression coverage added

- Premium-choice failure injection now runs a configured outcome event that changes a story flag, appends an outcome message, requests a notification, and then records the choice/payment/message. With a deliberately invalid save target, the test verifies that gems, choice history, event completion, flags, messages and notification delivery all roll back. Retrying the same command ID with a valid save path commits the branch and emits its notification exactly once.
- Save-service tests now force three independent filesystem failures: temporary-file open, backup rotation with a protected backup directory, and final temporary-file promotion. They verify stable error codes, preservation of the previous primary save during backup-rotation failure, and temporary-file cleanup after promotion failure.
- The save-failure and premium-choice regressions passed the full CI workflow on commit afc4596cbca5dd7575712fdaaaf7309a1aae4195: [workflow run 51730203325](https://github.com/WAE-Nahiyan/NIGHTWIRE-Modern/actions/runs/51730203325).
- A further test adds an incoming-call effect to the failed-event fixture and verifies that neither call-state signals nor an active call survive the failed commit. It passed the full CI workflow on commit a347adcdd6e3bcd2a9e5cccb36d09cc772a45d94: [workflow run 51730299100](https://github.com/WAE-Nahiyan/NIGHTWIRE-Modern/actions/runs/51730299100).
- The failed-event fixture stages a pending file transfer, attempts to mark it delivered, and forces the final save to fail. It asserts that the transfer returns to `pending` and that no `file_transfer_updated` signal escapes. Added on commit `c5b53aad74bcd2c40995d52ab8fe7f7b8f9acd86`; full CI passed on workflow run [51731006057](https://github.com/WAE-Nahiyan/NIGHTWIRE-Modern/actions/runs/51731006057).
- The same failed-event fixture now also attempts an episode-authorized world-group creation and schedules a delayed event. It asserts that the world mutation and schedule are rolled back and no world-change signal escapes. Initial test commit `fe5669b81f267a36f67aebb7e6ed316714740867` failed because the fixture referenced a non-existent event ID; corrected to use the bundled episode's `player_supports_maya` event on commit `e381362188c2d80f5477bc12247f290bba6ff68f`. Full CI run [51764093442](https://github.com/WAE-Nahiyan/NIGHTWIRE-Modern/actions/runs/51764093442) passed all stages.

- The outbox drain now continues until nested trigger events have also drained their queued effects; this prevents follow-up notifications from remaining stranded when a call-state effect triggers another event. It passed CI on commit aa4fe3334015cfc7148f91bd89b498e861e48b37: [workflow run 51730471370](https://github.com/WAE-Nahiyan/NIGHTWIRE-Modern/actions/runs/51730471370).
- A final direct live-hacker UI presentation call was moved into the same post-commit queue. Its latest code commit is awaiting CI.

## Additional UI state synchronization

- Added a runtime player_state_committed signal after successful command/event commits.
- Profile bio, cosmetic selection, notification preferences, subtitle preferences and analytics consent now use the durable `profile.customize` command instead of direct UI writes to PlayerState.
- The UI restores its displayed profile/preferences from the authoritative PlayerState snapshot when a customization save fails. The ConfigFile is retained only as a compatibility mirror.
- Added regression coverage for successful profile customization and rollback when the player save cannot be committed. The full CI run on commit `bf120a256b6fe06c2cebcc4d5fca4d774f7a014e` passed all suites: [workflow run 51764595605](https://github.com/WAE-Nahiyan/NIGHTWIRE-Modern/actions/runs/51764595605).
- Added a further regression for restoring an existing outgoing call after an incoming-call effect replaces it during a failed event commit. The full CI run on commit `a45709a53123ecd967e870de51bb9a1f4600b759` passed all suites: [workflow run 51764700482](https://github.com/WAE-Nahiyan/NIGHTWIRE-Modern/actions/runs/51764700482).
- Main UI now synchronizes coins, gems, display name, profile identifier and bio from the authoritative player-state snapshot.
- The currency HUD refreshes on relevant screens after committed state changes.
- The settings drawer receives the saved profile identifier. When none is configured, it displays NOT SET rather than a fabricated identifier.


## Release policy

No APK/AAB was generated. The automatic Android preview workflow remains removed. Do not package until the complete-game gate passes and the owner explicitly authorizes an Android build.
