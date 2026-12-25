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

## Known remaining work — do not call this fully atomic yet

The current rollback protects player and episode data, but it does not yet provide a durable side-effect outbox. Signals or external transitions may occur before the final save, including:

- Notification and UI presentation signals.
- Call state transitions and their timers.
- World-director signals.
- File-transfer signals and nested trigger dispatch.

Restoring data snapshots cannot retract an already emitted signal or reliably reverse every timer/external transition. Before full atomicity can be claimed, implement staged side effects (or explicit compensating actions), then test failures after each effect type.

Further Phase 2 work:

1. Make effect batches atomic for both data and non-data effects.
2. Add an outbox/commit phase for notifications, calls, typing, world updates and transfer events.
3. Add deterministic failure-injection tests for write-open, backup rotation, temp promotion, event application and command persistence.
4. Verify premium choice cost, choice history, outcome effects and resulting messages are one durable transaction.
5. Bind currency HUD and profile identity to authoritative player state.
6. Re-run the complete CI workflow on the final Phase 2 head.

## Release policy

No APK/AAB was generated. The automatic Android preview workflow remains removed. Do not package until the complete-game gate passes and the owner explicitly authorizes an Android build.
