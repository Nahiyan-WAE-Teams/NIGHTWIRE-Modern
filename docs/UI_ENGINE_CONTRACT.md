# NIGHTWIRE UI-to-Engine Contract

Status: Frozen for engine implementation, 16 December 2026. Headless UI acceptance passed; physical Android visual/touch QA is deferred to the first complete APK and remains a final integration check.

## Core ownership rules

- The UI catalogue defines reusable screens and components, never episode story content.
- The active episode supplies feature visibility, characters, conversations, messages, story media, map places, rewards, achievements, shop offers, call contacts, file catalogue, transfer events, typing capabilities/events, choice options, conditions and consequences.
- Player state supplies identity, profile customization, inventory, currency, preferences, progress, saved places, ratings, unread state and persisted choices.
- Runtime state supplies current screen, active conversation, selected story/place, pending UI operation, call state, typing participants, message composition and transient overlays.
- UI controls request commands. Only the engine/service may commit story, economy, transfer, save, purchase or account changes. A UI preview is never a committed transaction.
- Unknown IDs, denied permissions, unmet conditions, missing assets and unsupported operations fail closed. No UI path may bypass engine validation.

## Shared data contracts

### Feature visibility
- FeatureState: feature_id; state = excluded, included_locked, unlocked or temporarily_unavailable; optional show_locked_tile presentation override.
- excluded: no tab, badge, app tile, route, placeholder or hidden hit target.
- included_locked: hidden unless the episode explicitly requests a locked tile.
- unlocked: entry point is rendered.
- temporarily_unavailable: retain an entry point only where the screen design calls for a disabled/error state.
- Navigation requests are revalidated against current feature state; hidden routes redirect safely.

### Player state
- Identity: stable player ID, editable display name, phone/handle, avatar/frame/background IDs. Display-name edits are previewed in the UI and committed to durable player state.
- Profile: configurable fields, biography, awards and achievement progress.
- Economy: currency balances keyed by currency ID; values are never UI constants.
- Inventory: catalog item IDs, ownership, selection and unlock state.
- Preferences: language, subtitles, analytics consent and in-game notification preference. Android OS notification permission is separate and must be requested/reported by the Android integration.
- Progress: episode/chapter/scene progress, story flags and completed rewards.
- Map: saved place IDs and player ratings.
- Durable fields are loaded/saved by persistence services, not stored only in a screen instance.

### Conversation and message
- Conversation: stable ID, type (direct/secret/group), participant IDs, display metadata, availability and message history.
- Message: stable ID, conversation ID, sender ID, message type, payload, timestamp, delivery/read state and optional event/asset references.
- Supported payloads include text, system/presence, image, video, audio, document, archive, unknown file, choice prompt and episode-defined evidence.
- Group/secret/direct conversations use the same renderer. Conversation type and episode data alter presentation, not separate character-specific implementations.

### Choice
- Stable choice prompt ID plus stable choice ID, display text, order, cost type, currency ID, price, availability conditions and episode outcome/event reference. The runtime idempotency key is episode/session/conversation/prompt/choice.
- Free choices are submitted once and recorded by stable ID.
- Premium choices require a valid positive price, sufficient balance and an authoritative purchase transaction. Until billing exists, show an unavailable/pending explanation and preserve balance and story state.
- Revalidate choice ID, condition, price and balance at commit time. Reject duplicate submissions.

### Calls
- Capability permissions: character_to_player, player_to_character and character_to_character.
- Contact: stable contact ID, character ID, conversation ID, direction, phone number, enabled/condition/availability, response mode, ring/answer timing, portrait/ringtone/audio/transcript references, end behavior and consequences.
- Event: stable event ID, caller/callee, visibility, trigger condition, timing, interruption policy and call-history effect.
- Runtime states may include scheduled, incoming, ringing, connecting, connected, scripted playback, unavailable, voicemail, busy, interrupted, declined, ended and failed. Only episode-used states need visible UI.
- Opening a chat or dialer never creates a call. Permission alone never creates an event. All timers/audio are cancelled on decline, hang-up, replacement, interruption and teardown.
- Missing media must never be represented as successful connected playback.

### Typing
- Capability per participant/conversation, default denied.
- Event: stable event ID, participant ID/name, conversation ID, start condition, optional delay/duration and stop/interruption condition.
- A player message does not implicitly create typing. Group participants run independently. Stopping one participant does not stop another.

### File sharing
- Capability dimensions: player_to_character, character_to_player, character_to_character, player_to_group and character_to_group.
- File catalogue entry: stable file ID, filename, category, MIME/extension, byte size and episode asset reference.
- Transfer event: stable event ID, file ID, direction, conversation ID, sender ID, recipient ID, trigger, condition, player visibility, delivery timing and status.
- Status values: available, pending, delivered/completed, failed, unavailable and cancelled.
- Validate capability, event condition, conversation identity, direct/group scope, file ID, sender and recipient for both rendering and command submission.
- Character-to-character transfers may occur outside the player's open chat. Visibility determines whether the player sees the event.
- Pending player transfers may be cancelled only by the initiating player and only while the event remains pending.
- Never execute attachments. The shared viewer handles image preview, audio/video playback when valid resources exist, and metadata-only document/archive/unknown presentation. Missing or invalid assets show an unavailable state.

### Map, rewards, achievements, shop and media
- Map: episode location IDs, map asset/coordinates, attribution, photos, opening-hours text, rating summaries and reviews; player saved/rating state is separate. Until native sharing is integrated, the map UI copies a text summary to the clipboard.
- Rewards: reward IDs, eligibility/reset state, reward payload and claim transaction result. The UI never awards XP/currency optimistically.
- Achievements: IDs, completion state, progress and reward references.
- Shop: configured offer IDs, localized price/region, currency bundle and provider purchase state. Restore and purchase results come only from billing.
- Gallery/story/media: episode asset IDs and metadata; player like/favorite state is persisted separately. Invalid assets render explicit fallbacks.

## Screen-to-engine mapping

| UI surface | Reads | Commands/events | Commit owner |
|---|---|---|---|
| Splash/title/consent | startup readiness, consent preference, version state | initialize, save consent, open configured privacy URL | startup/preferences service |
| Messenger | conversation summaries, stories, episode banner, unread state, currencies | open conversation/story, add-contact request, dismiss notification, navigate | conversation/story service |
| Settings drawer | player identity, settings, save slots, account operation availability | save/load, reset episode, restart story, delete account, language/subtitle/notification changes, help/privacy links | persistence/account/preferences services |
| Profile | player profile, awards, media availability, achievement progress | edit profile, open customization/media/achievement, share | player profile/platform services |
| Profile customization | cosmetic catalogue, ownership, selected IDs, currency | select owned item, request unlock/purchase, commit or discard selection | inventory/economy service |
| Apps | episode app catalogue, feature states, reward progress | open app, request reward explanation/claim, open dialer/map/gallery/WebFox | feature runtime/service |
| Dialer/call UI | call capability, eligible contacts, current call event/state, media references | place call, accept, decline, hang up, interrupt | call runtime |
| Shop | configured offers, currency balances, regional prices, provider state | purchase, restore, expand offers | billing/economy service |
| Chat | conversation/messages, participant presence, typing events, choices, file events, call contacts | send message, select choice, select file transfer, cancel pending transfer, open attachment, open profile, place call | conversation/choice/file/call services |
| Puzzle/daily rewards | reward cards, eligibility, reset schedule, player progress | claim reward, request reset/options | progression/economy service |
| WebFox | episode browser capability, configured start/search data | submit search | browser/search service |
| Map/place sheet | episode map and location data, saved places, player ratings | select place, zoom, save/unsave, rate, share | map/player/platform services |
| Achievements | achievement definitions, progress, completion, reward references | open detail, claim if explicitly supported | progression service |
| Story viewer | story asset, caption, comments, like state | like/unlike, view comments, close | story/player service |
| Character profile/media folder | character identity, profile fields, media catalogue and access state | open media item/folder, favorite/unfavorite | episode media/player service |
| Shared overlays | transient operation status and current modal stack | dismiss, confirm, cancel, retry where supported | owning operation/service |

## Command envelope and lifecycle

Every state-changing UI command should carry a unique command ID, active episode/session ID, stable entity ID(s), expected state/version when concurrency matters, and only the payload selected by the user.

Every result resolves to one of:
- accepted with authoritative resulting state,
- rejected with a reason,
- pending with a stable operation ID,
- failed/cancelled without committing partial state.

The UI may show pending feedback, but must not mutate authoritative currency, story flags, inventory ownership, transfer completion, reward completion or save/account state before confirmation.

## UI acceptance gate before engine work

- [x] All visible controls have a real action, explicit disabled state or honest not-connected state.
- [x] Feature exclusion removes every route and entry point, including badges and hidden controls.
- [x] Direct, group and secret chat use the same renderer with correct participant context.
- [x] Attachment cards cover image/video/audio/document/archive/unknown metadata, valid and invalid assets, and transfer states; physical audio/video playback validation remains deferred to Android integration.
- [x] Calls cover configured contacts, response modes, interruption/replacement, missing media and cleanup.
- [x] Typing covers denied capability, active/stopped and multi-participant group states. Device-timed animation QA remains deferred.
- [x] Choice selection covers free, premium-unavailable, insufficient balance, duplicate submission and unmet conditions.
- [x] Settings, profile, story, media, map, rewards, achievements, gallery, WebFox and shop actions are tested; external platform/backend operations retain honest pending states.
- [ ] Android safe area, keyboard, scrolling, aspect ratios and touch targets are checked on a physical device. Deferred until the first complete APK by project build policy.
- [x] Preview fixtures are isolated from production defaults.
- [x] UI-to-engine contract is reviewed and frozen in `docs/UI_ENGINE_MAPPING.md`.

Engine implementation may begin against this frozen contract. Physical-device checks and external integrations remain release/integration gates; they do not authorize speculative UI redesign or early APK exports.


### Episode-driven characters, groups and hacker NPC
- The episode defines the initial character catalogue and optional group catalogue. Stable IDs are the only identity; display names and portraits may change.
- Character and group mutations are declarative actions. Supported actions: create/update/remove character; create/update/add-member/remove-member/delete group. Each operation is independently permission-gated by episode `world_management` rules.
- Mutations are committed to episode-scoped runtime/save overlays. They never rewrite the installed episode package. Deleted entities are tombstoned; group membership is reconciled when a character is removed.
- NPC profiles are attached to declared characters. A hacker NPC is identified by an episode-defined profile, not by a hardcoded character name. Its abilities are individually enabled by the episode.
- Hacker access is bounded by both ability flags and explicit conversation/character scope. Live monitoring and deleted-message recovery require their own permissions. Missing permissions fail closed.
- Hacker intelligence is delivered to an episode-defined conversation and emitted as a runtime event for UI presentation. The UI must not independently fetch or inspect conversations.
- Hacker abilities operate only on fictional episode content. No real device, account, or network access is exposed.
- UI surfaces consume the current character/group snapshots and world-change events. They never mutate the world directly; they submit commands or display episode events.

### World and NPC command/effect vocabulary
- Command: `world.action` with actor ID and a typed action payload.
- Episode effects: `world_action` and `hacker_action`, with an explicit actor ID for hacker operations.
- Hacker action types currently include `hacker.reveal_conversation`, `hacker.replay_messages`, `hacker.search_conversations`, `hacker.send_message` and `hacker.notify`.
- Unknown action types, missing actor profiles, disabled abilities, out-of-scope targets, duplicate IDs and invalid group members are rejected.
