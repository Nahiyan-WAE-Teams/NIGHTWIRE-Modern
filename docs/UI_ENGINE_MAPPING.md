# NIGHTWIRE UI-to-Engine Mapping

Status: Binding Phase 3 mapping, frozen 16 December 2026.

This document translates the accepted UI contract into runtime data, state ownership, commands, events and failure behavior. It is the implementation map for the reusable GDScript engine. UI screens remain presentation-only; episode content remains declarative data and never executable code.

## Global ownership

| Domain | Authoritative owner | Persistence | UI responsibility |
|---|---|---|---|
| Episode definitions, characters, conversations, choices, app visibility, calls, typing, media, events | Validated active episode package | Installed package cache; immutable while running | Render supplied content and states |
| Player identity, display name, cosmetics, currency, inventory, preferences, flags, progress, ratings, saved places | Player State service | Player save/profile files | Preview edits; submit commands; display authoritative results |
| Current route, open conversation, selected media/place, active overlay, input draft | UI/runtime session | Transient unless explicitly promoted by engine | Presentation and navigation only |
| Event timing, triggers, conditions, branches, interruptions | Episode Runtime/Event Scheduler | Persist only durable event/branch state | Show event result; never invent timing or outcomes |
| Package catalogue, releases and downloads | Backend adapter + Package Manager | Manifest cache and installed package metadata | Display available released episodes; no manual Add Episode control |
| Purchases, transfers, reward claims, account actions | Authoritative service/transaction result | Durable operation records | Pending/rejected/success states; no optimistic commit |

## Screen and command mapping

| UI surface | Reads | UI command/event | Runtime validation and commit |
|---|---|---|---|
| Splash/title/consent | Engine version, local consent, package readiness | `app.initialize`, `privacy.consent.set`, `navigation.open` | Initialize services; persist consent; open only configured routes |
| Messenger home | Episode banner/stories, conversation summaries, unread state, player currencies | `conversation.open`, `story.open`, `contact.request`, `notification.dismiss` | Validate stable IDs and feature visibility; update read/unread state |
| Settings drawer | Player profile, preferences, save slots, account availability | `save.create`, `save.load`, `episode.reset.request`, `story.restart.request`, `account.delete.request`, `preference.set`, `help.open` | Confirm destructive operations; persist local preferences; account/backend operations require service response |
| Profile | Player identity, fields, awards, media/achievement availability | `profile.name.set`, `profile.field.set`, `profile.customize.open`, `profile.share.request` | Validate lengths and field definitions; persist player identity; platform share only after native result |
| Profile customization | Cosmetic catalogue, ownership, selected IDs, gem balance | `cosmetic.select`, `cosmetic.unlock.request`, `cosmetic.selection.commit`, `cosmetic.selection.discard` | Only owned items can be selected; unlock/purchase is an authoritative economy transaction; insufficient balance is rejected |
| Apps | Episode app catalogue, feature states, app progress | `feature.open`, `reward.claim.request`, `dialer.open`, `map.open`, `gallery.open`, `webfox.open` | Revalidate visibility and unlock conditions at navigation time |
| Puzzle/daily rewards | Reward definitions, claimability, reset schedule, player progress | `reward.claim`, `reward.reset.request` | Validate episode eligibility and transaction; commit XP/currency only after accepted result |
| WebFox | Episode search capability, query constraints, optional start URL | `browser.search.request` | Validate query and capability; backend/browser service returns result or explicit unavailable/error; never fabricate results |
| Map/place sheet | Episode map asset/attribution/locations/photos/hours/reviews, player saved/rating state | `map.place.select`, `map.place.save`, `map.place.rate`, `map.place.share` | Persist player save/rating; clipboard is a UI fallback; native share sheet is a platform-service operation |
| Achievements | Episode achievement definitions, player progress/completion | `achievement.open`, `achievement.reward.claim` | Validate reward eligibility; no optimistic reward |
| Story viewer | Episode story asset/caption/comments and player like state | `story.like`, `story.unlike`, `story.comments.open` | Persist player reaction; validate asset and feature availability |
| Character profile/media folder | Character profile fields, media catalogue, access conditions | `character.profile.open`, `media.folder.open`, `media.item.open`, `media.favorite.set` | Validate access and package-relative media path; use shared safe viewer |
| Chat | Conversation, participants, messages, typing capability/events, choices, call contacts, file catalogue/transfer events | `message.send`, `choice.submit`, `typing.start/stop`, `call.request`, `file.transfer.request`, `file.transfer.cancel`, `attachment.open` | Validate conversation/session, stable IDs, conditions, permissions, sender/recipient, group scope and idempotency before commit |
| Incoming/outgoing call | Episode call capabilities, contacts, event timing, state, assets/transcript | `call.accept`, `call.decline`, `call.hangup`, `call.interrupt` | State machine owns transitions; cancel timers/audio on replacement, hang-up, interruption or teardown |
| Shop | Episode offers, currency, region/price, billing provider state | `purchase.request`, `purchase.restore` | Billing provider confirms; never grant goods or deduct currency from UI tap alone |
| Shared overlays | Operation ID/status, modal context, validation message | `operation.confirm`, `operation.cancel`, `operation.retry` | Owning service resolves accepted/rejected/pending/failed; overlay cannot commit domain state |

## Core command envelope

Every state-changing request uses a versioned envelope:

- `command_id`: unique idempotency key generated by the client.
- `session_id`: active runtime session.
- `episode_id` and `episode_version`: active package identity.
- `command_type`: stable namespaced action such as `message.send`.
- `entity_ids`: stable conversation/character/choice/file/event IDs.
- `expected_state_version`: optional concurrency guard.
- `payload`: only user-selected or episode-authorized values; never executable code.

Every command returns one explicit result:
- `accepted`: authoritative resulting state/version.
- `rejected`: stable reason code and unchanged state.
- `pending`: stable operation ID; no premature success.
- `failed` or `cancelled`: unchanged authoritative state unless a separate compensating event is defined.

Duplicate command IDs must not duplicate messages, currency deductions, file transfers, rewards or choice branches.

## Episode package data requirements

The minimum package model must support:

- `episode.json`: stable episode ID, version, schema version, release metadata, required engine capability, feature states and references to data files.
- `characters.json`: stable character IDs, display/profile fields, relationship metadata and package-relative media references.
- `conversations.json`: stable conversation IDs/types, participants, messages, choice prompt IDs and post-call messages.
- `events.json`: stable event IDs, triggers, timing, conditions, interruption policy and declarative effects.
- `media/`: images, audio, video, documents and other referenced files.
- A release manifest: released flag, package checksum, package size, schema compatibility and minimum engine version.

No episode package may contain GDScript, C#, bytecode, shell commands or arbitrary executable expressions. Conditions and effects are interpreted from a finite allow-listed vocabulary.

## Condition and effect vocabulary

Conditions are recursive JSON data, not source code. Required initial operators:

- Boolean composition: `all`, `any`, `not`.
- Player/episode state: `flag_equals`, `variable_equals`, `progress_at_least`.
- Economy/inventory: `currency_at_least`, `item_owned`.
- Feature and conversation: `feature_state_is`, `conversation_available`, `choice_selected`.
- Event state: `event_completed`, `event_not_completed`.

Effects are likewise allow-listed:

- `set_flag`, `set_variable`, `set_progress`.
- `add_currency`, `grant_item`, `consume_item` only through validated economy rules.
- `append_message`, `set_unread`, `show_notification`.
- `start_typing`, `stop_typing`.
- `schedule_event`, `cancel_event`.
- `present_call`, `end_call`.
- `unlock_feature`, `complete_reward` only after eligibility and transaction validation.

Unknown operators/effects fail closed with a validation error. Episode data cannot name arbitrary methods or scene paths to invoke.

## Runtime lifecycle

1. Load and validate a released manifest.
2. Select a compatible episode package and verify its checksum/schema/media references.
3. Activate package atomically; retain the previous known-good package until activation succeeds.
4. Build the episode context and initialize player state without overwriting durable player data.
5. Configure UI renderers from validated view models.
6. Evaluate triggers and schedule events through an owned, cancellable scheduler.
7. Route UI commands through the command router; evaluate conditions and permissions again at commit time.
8. Save durable state atomically and recover the last valid save after interrupted writes.
9. On interruption/quit, cancel timers, audio, pending transient operations and stale callbacks.
10. Keep installed packages playable offline; remote catalogue/update checks may fail without disabling cached episodes.

## Backend boundary and known configuration gap

The private episode repository remains the content source of truth, but its owner/name and backend API base URL/endpoint contract were not present in the recovered project decisions. Therefore:

- Implement package validation, local install/cache, offline activation and a configurable HTTP transport interface.
- Keep repository credentials exclusively on the backend.
- Do not guess a repository URL, API route, token, or authentication scheme.
- The backend transport remains unconfigured until the actual endpoint contract is supplied by project configuration.

## Engine module boundaries

| Module | Owns |
|---|---|
| `core/` | lifecycle, service wiring, signals, version/config |
| `systems/episodes/` | manifest, schema, compatibility, package validation/cache/activation and backend adapter |
| `systems/state/` | player state, save/load, inventory, currencies, flags and progress |
| `systems/events/` | trigger evaluation, condition evaluator, scheduler, effect executor |
| `systems/messenger/` | conversation/message state, delivery/read state and command handling |
| `systems/dialogue/` | choice prompts, conditions, idempotent selection and branch outcomes |
| `systems/characters/` | character profiles and relationship state |
| `systems/calls/` | incoming/outgoing/character-to-character call state machine and media lifecycle |
| `systems/media/` | safe package-relative asset resolution, audio/video playback and attachment viewing |
| `systems/files/` | transfer permissions, catalogue, transfer state and cancellation |
| `systems/progression/` | rewards, achievements, unlocks and economy transactions |
| `systems/platform/` | clipboard/share sheet, notification permission, Android back and lifecycle |

## Non-negotiable constraints

- GDScript only. No C# assemblies or C# runtime dependency.
- No episode-specific character/story logic hardcoded in reusable engine scripts.
- Episode packages contain data and media only; no executable scripts.
- Every event, call, typing indicator, file transfer, choice, unlock and notification is episode-authorized.
- UI may preview and request; runtime/services validate and commit.
- No manual in-game Add Episode control.
- No private GitHub token in the APK.
- No APK/AAB export until the complete game, engine integration and release tests are finished.
