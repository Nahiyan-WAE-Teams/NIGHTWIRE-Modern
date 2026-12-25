# NIGHTWIRE — Master Game Plan

**Studio:** WAE STUDIO (We Are Everything)  
**Project:** NIGHTWIRE  
**Engine:** Godot 4, GDScript-only  
**Primary target:** Android, portrait  
**Document status:** Master product, UI, runtime and release plan  
**Last repository baseline inspected:** 2026-12-25  
**Implementation branch:** `engine-development`  
**Release branch:** `main` (do not use for routine development; GitHub branch protection must be enabled separately)

> This document is the top-level product and execution plan. Detailed contracts remain in the linked specifications. If this plan and an implementation detail disagree, preserve the stricter security/data-ownership rule and update the relevant specification before changing behavior.

---

## 1. Product vision

NIGHTWIRE is a cinematic, mobile-first interactive mystery told through a believable digital social world. The player investigates the disappearance of Maya's boyfriend, Ethan Cole, through private chats, group conversations, calls, media, clues, character relationships and branching decisions.

The experience should feel like using a living communication platform while uncovering a carefully authored mystery. Characters are represented through real-actor photography/video and authored media, not 3D avatars. The story is delivered in episodes. The game client is a reusable engine; episode packages supply the world, characters, story, events and permissions.

Moonvale and Duskwood are interaction/genre references only. NIGHTWIRE and WAE STUDIO retain original branding, assets, writing and identity. Do not copy third-party logos, characters, story text, artwork or proprietary assets.

### Core player promise

- Enter a believable fictional messaging world.
- Build trust or create suspicion through choices.
- Receive messages and calls at story-authored moments.
- Examine media and evidence to connect clues.
- Experience consequences that persist through the episode.
- Continue across independently released episodes without requiring a new APK for every compatible content update.

### Story foundation

Maya's boyfriend Ethan Cole has disappeared. Maya believes the disappearance was not an ordinary accident. A misleading clue/card may protect the real criminal or divert suspicion. The opening cinematic concept is a foggy forest road: a distant figure appears and vanishes; Maya is later found collapsed and crying. Treat this as a creative direction, not a locked production shot list. The intended relationship portrayal is emotionally grounded; no kissing scene is required. A hug is acceptable.

---

## 2. Non-negotiable design principles

1. **Episode controls everything.** The episode decides which features exist, unlock, appear, who can use them, when events happen and what outcomes follow.
2. **Reusable engine, replaceable content.** No episode-specific character, conversation, event, call schedule or story branch is hardcoded in core scripts.
3. **Data, never episode code.** Episode packages contain validated JSON/data and media only. No GDScript, C#, bytecode, shell commands, arbitrary expressions or executable payloads.
4. **UI requests; systems authorize.** A button press is not proof of a transfer, reward, purchase, story change or successful call. The owning runtime/service validates and commits.
5. **Fail closed.** Missing permissions, invalid IDs, unknown operators, incompatible schemas and out-of-scope access are denied safely.
6. **Offline resilience.** An installed, validated episode remains playable offline. Network failure must not destroy local progress or disable cached content.
7. **No credentials in the client.** Private repository credentials belong only on the backend.
8. **GDScript only.** Do not introduce a C# runtime/assembly dependency.
9. **No manual Add Episode control.** Released episodes are discovered through the configured episode catalogue/backend.
10. **No APK/AAB before the full-game gate.** Early CI is for parsing, linting, schema checks and tests only. Packaging happens after the complete game and release verification, with owner authorization.

---

## 3. Visual identity and global UI system

### 3.1 Canvas and layout

- Reference logical canvas: **480 × 1066** portrait.
- Responsive scaling must preserve hierarchy and touch usability on alternate Android aspect ratios.
- Keep horizontal content inset near 4% of screen width.
- Respect Android status/navigation safe areas. Never draw fake OS status icons over real system chrome.
- Scrollable content must remain usable with the Android keyboard visible.
- Cards generally use 12–18 px corner radii; buttons are rounded/pill-shaped; shadows are soft and restrained.
- Use system sans-serif typography. Approximate logical scale: title 22, subtitle 12, body 13–14, small 11, timestamp 10, button 13–15.
- Use replaceable placeholders for temporary art. Placeholder media must never be mistaken for final production assets.

### 3.2 Palette

| Token | Value | Intended use |
|---|---|---|
| Black | `#000000` | Splash, deep backgrounds |
| Header navy | `#141A2A` | Main headers and bottom navigation |
| Chat surface | `#1B2233` | Conversation background |
| Card | `#1A2133` | Dark cards |
| Drawer | `#0F1424` | Settings drawer |
| White | `#FFFFFF` | Text, light surfaces and icons |
| Field | `#E9EAF0` | Light input fields |
| Muted | `#9AA0B0` | Secondary text |
| Pink | `#E85CC0` | Gradient/accent |
| Purple | `#7B4DD6` | Gradient/accent |
| Alert pink | `#FF2E63` | Unread/attention state |
| Gold | `#FFC93C` | Currency/rewards |
| Cream | `#F2E8D5` | Outgoing bubbles and selected banners |
| Incoming bubble | `#2A2F3E` | Incoming messages |

### 3.3 Shared shell

- Currency HUD appears only on screens configured to show it. Coin/gem icons are approximately 24 px with bold, legible 13 px values. Bind values to authoritative player state, never sample constants.
- Episode completion/update banner is a cream speech bubble (about 92% width and 6% height, 16 px radius) with episode-authored text and a blue question-mark affordance. Show on Messenger, Apps and Shop only when the active episode/player state supplies it.
- Bottom navigation has five equal-width targets: **Chat, Puzzle, Profile, Apps, Shop**. Dark navy `#141A2A`, white outline icons/labels, active icon filled white. Chat unread dot, Profile gem badge and Apps/WebFox badge are state-driven.
- Puzzle is visible only when included and unlocked by the active episode. Excluded features must not leave ghost tabs, badges, tiles or hidden routes.
- A reward screen may use its own top bar: hearts at left, rank centered, currency HUD at right.

### 3.4 Motion and shared feedback

- Toast: approximately 92% width and 6.5% height; slide/fade in 0.3 s, hold 3 s, fade out 0.3 s.
- Push notification: slide down in 0.3 s, hold up to 6 s, then slide away. Tapping opens its target.
- Drawer and choice sheet: 0.3 s transitions.
- Spinner: 8 dots, approximately 28 px, one rotation per second.
- Typing dots: approximately 0.8 s cycle, but only while an authorized episode typing event is active.
- Pressed feedback is immediate.
- All overlays support Android Back and must not leave invisible controls intercepting input.
- Motion must not imply a successful operation before the owning service confirms it.

---

## 4. Complete UI inventory and behavior

The initial shell contains 11 core screens. The expanded UI specification adds episode-configurable surfaces. Every surface below must be data-driven, responsive, navigable and tested in its applicable states.

### 4.1 Startup and consent

**1. Splash**
- Black background; centered original WAE STUDIO/NIGHTWIRE identity, temporary flame motif, small studio tagline, loading/version indicator and fiction disclaimer.
- Fade in over 0.5 s; automatically advances when initialization completes or a bounded fallback timeout is reached.
- States: initializing, loading, ready, recoverable initialization error.
- No tap-to-continue; no third-party studio branding.

**2. Title**
- Full-screen cinematic background placeholder, dark navy lower gradient, NIGHTWIRE title/subtitle, spinner then Start Story, version/studio credit.
- States: loading assets, ready, update required, offline, error.
- Start remains disabled until required local startup data is ready.
- Start Story opens consent if no choice is saved; otherwise enters Messenger/home. Fade to black before transition.

**3. Analytics consent**
- Dimmed background, centered navy card, illustration placeholder, concise explanation, privacy link, Allow and Do Not Allow.
- Consent is optional and persisted. Declining analytics never blocks the game.
- Both choices continue with distinct saved values.

### 4.2 Messaging and navigation

**4. Messenger home**
- Navy header with drawer, Messenger title/subtitle, add-person action and currency HUD.
- Optional episode banner and episode-provided stories row.
- White scrolling conversation list: avatar, online indicator, display name/identifier, latest-message preview, timestamp and unread marker. Support direct, secret and group chat labels.
- States: loading, empty, populated, unread, new request, offline/stale and error.
- Conversation opens by stable conversation ID. Story opens its own viewer. Notification opens its target.

**5. Settings drawer**
- Left slide-over, approximately 88% width, dark `#0F1424`, 0.3 s transition and dimmed outside area.
- Player avatar/ID, close action, Save/Load, episode/story/account actions, language/subtitles, help, privacy/data preferences, social links and version.
- Outside tap and Android Back close it.
- Reset Episode, Restart Story and Delete Account require distinct explicit confirmations. Destructive actions never execute from a generic row tap.
- Save/load, account and external operations show honest pending/success/failure states.

**6. Chat**
- Navy header with back, participant identity, online state and profile action.
- Chat background `#1B2233`; incoming dark bubbles with avatar/timestamps; outgoing cream bubbles/timestamps; light composer and send action.
- Shared renderer for direct, secret and group conversations.
- Extensible message types: text, image, audio, video, system/event, evidence and choice prompt.
- States: empty, history loading, timeline, sending, failed, typing, choice required and offline.
- Sending enqueues locally and clears the composer only after accepted enqueue. Scroll to newest over about 0.3 s when appropriate.
- Typing is episode-event-driven, not a UI timer that invents character behavior.
- Choice sheet slides up/down over 0.3 s. Prevent duplicate submission. Back returns to Messenger; profile opens the participant profile.

### 4.3 Player profile and progression

**7. Profile**
- Dark blurred/placeholder background; white rounded profile card beginning around 30% down; overlapping avatar.
- Player ID, Customize, configurable profile fields, Awards, Media, Achievements/progress, notification preference and Share.
- Profile values and progress belong to player state, not fixed episode constants.
- Scrollable above bottom navigation. Support empty/default, populated, edit, no-media and notifications-on/off states.

**8. Profile customization**
- Dark header with back, currency HUD, reward chest/Open Now and Done.
- Preview card with tabs: **Bio, Avatar, Frame, Background**.
- Bio fields; 3-column avatar grid; 2-column frame/background grids.
- Catalog and asset references are data-driven. Show owned, selected, locked, new and purchase/unlock-pending states.
- Owned item selects immediately; locked item opens an unlock/purchase confirmation. Insufficient currency is explicit. Done commits; Back discards or confirms unsaved changes.

**9. Puzzle / Daily Rewards**
- Dark blurred full-screen background; two centered frosted/ice-frame reward cards with icicle details.
- Available card: gold star, level/count, XP reward, progress bar and play/claim action. Locked card only appears when that reward slot exists but is not yet unlocked.
- Lower section: DAILY REWARDS title, explanatory text and reset-options action.
- Reward top bar may show hearts, rank and currency.
- Claim updates XP/currency only after authoritative eligibility and transaction result. Reset requires its own eligibility/confirmation flow.

**10. Achievements**
- Reward-style top bar; scrollable cream achievement cards.
- Episode and general progress bars, level/title pills, completion and reward states.
- Achievement definitions and progress are data-driven; rewards are never optimistic.

### 4.4 Apps, media and map

**11. Apps**
- Header and currency HUD; 4-column × 2-row app grid; availability/new indicators; descriptive text; recommended actions; eight-slot progress bar with reward markers; Fill the Bar action.
- App catalogue, unlocks, timers and rewards come from episode/player state.
- App tile opens only when available. Locked item explains its unlock condition only if the episode explicitly chooses to show a locked tile. Empty slots remain visually distinct.

**12. WebFox**
- Dedicated browser UI: dark purple header, secondary purple search strip, lock/search field, player avatar, light-gray body, centered fox identity and main search field.
- Focus opens keyboard. Validate query and feature permission.
- Search is a real backend/browser integration when configured. Never fabricate successful search results. If unavailable, show honest offline/unavailable/error state.
- If episode excludes WebFox, remove its tile and every route into it.

**13. Map**
- Loading screen: gray gradient, replaceable map icon and animated dots.
- Main view: episode-supplied map imagery/data, place selector/search, player avatar, close, zoom, primary/secondary pins, attribution and collapsible white place sheet.
- Place selector lists configured places; selection updates map and details.
- Expanded sheet may include photo carousel, hours, rating summary/distribution, review cards, rate-now stars, save/share actions.
- Map content/reviews/ratings are sample data until a real provider or episode package supplies them. Never imply unverified third-party data.
- Player ratings/saved places persist separately from immutable episode content. Clipboard share is an explicit fallback until native sharing exists.

**14. Gallery / Media**
- Episode-controlled gallery and media folders.
- Safe image/audio/video/document viewers with metadata, loading and missing/corrupt asset fallbacks.
- Favorite/like state belongs to player state. Asset paths must resolve inside the validated episode package.
- Feature entry points disappear when excluded.

**15. Stories viewer**
- Story circles appear only when supplied by episode data.
- Viewer supports episode-provided image/video, captions, comments and player like/unlike state.
- Stable story IDs; invalid media shows fallback; close returns to prior context.

**16. Character profile and media folders**
- Character identity, profile fields, relationship information and media catalogue come from episode data.
- Configurable fields may include status, relationship, meeting place, social media, zodiac, favorite color and hobbies. These are examples, not mandatory universal fields.
- Open media folders/items only when episode access rules permit. Use shared safe media viewers.

### 4.5 Calls, files and commerce

**17. Call dialer**
- Dark header/back; white body; 3×4 keypad with number/letter labels; green circular call action.
- States: empty, entered number, invalid, available, in progress, unavailable and ended.
- Call validates number/contact against episode-defined eligible contacts and call permissions. It does not invent a recipient or call.

**18. Incoming and active call UI**
- Episode-authored incoming call screen and active call sequence, with character portrait/video, caller identity, accept/decline/hang-up, transcript/subtitles and configured media.
- Handle accept, decline, timeout, no answer, busy, unavailable, voicemail, interruption/replacement, hang-up, media failure and teardown.
- Call state machine owns timers and transitions. Cancel timers/audio and stale callbacks on interruption, replacement, hang-up or app teardown.
- Character-to-character calls may occur only when episode-authored; show them to player only when explicitly configured as visible.
- Directional capabilities are independent: incoming, player-initiated outgoing and character-to-character. Per-character permission and availability must be checked.

**19. Universal file attachments**
- Support image, video, audio, document, archive and unknown-file presentation.
- Attachment metadata references a stable episode file ID; resolve through a validated package file catalogue.
- Transfer requires all applicable dimensions: episode includes file sharing; direction is permitted; sender/recipient and conversation scope match; file is in the episode catalogue; event/condition authorizes it; player visibility is allowed.
- Show pending, available, unavailable, failed, cancelled and completed states honestly.
- Player file picker appears only when a valid player-select transfer event exists and direction is authorized. Selection creates a pending request, not a fake completed transfer.
- Sender/recipient/direction and file metadata are validated by runtime before delivery. Support cancellation and interruption.

**20. Shop**
- Dark purple gradient; header/back/currency HUD; beginner and best-offer cards; gem/coin offer rows; offer tags; More Offers and Restore Purchases.
- Offers/prices/localization/region are provider/configuration data, never hardcoded into layout scripts.
- States: loading, loaded, offline/unavailable, pending, success, cancelled, failure and restore result.
- Real-money billing provider must confirm purchase. No fake success and no granting goods on button tap.
- Restore Purchases invokes provider restore. If billing is not configured, show honest unavailable state.

### 4.6 Shared overlays and platform behavior

- Dialogs, confirmations, toasts, push notifications, choice sheets, loading/error states and operation-status overlays are shared components.
- Modal stack must be deterministic. Android Back closes the top eligible overlay first.
- Outside taps close only overlays whose policy allows it.
- Destructive actions require explicit confirmation.
- Android clipboard/share, notification permission, keyboard, safe areas, lifecycle and native share sheet are platform-service responsibilities.
- External/backend actions remain visibly pending or unavailable until integrated.

---

## 5. Episode feature visibility model

The UI catalogue defines everything the engine can render. The active episode and player state determine what is currently visible and usable.

| State | Meaning | UI rule |
|---|---|---|
| `excluded` | Episode does not use this feature | Remove its tile, tab, badge, banner, placeholder, navigation target and hidden route |
| `included_locked` | Episode uses it but has not unlocked it | Hidden by default; show a locked tile only if episode design explicitly requests it |
| `unlocked` | Available now | Render configured UI and allow authorized entry |
| `temporarily_unavailable` | Included but currently unavailable | Show an appropriate disabled/loading/error state only where specified |

This applies to Puzzle, Map, Gallery, Stories, WebFox, calls, media, achievements, profile fields, attachments and all other feature entry points. Never confuse excluded with locked. Re-check feature state when opening a route and when committing a command.

---

## 6. Story and gameplay systems

### 6.1 Messenger and social world
- Stable character, group, conversation and message IDs.
- Direct, secret and group conversations share reusable renderers.
- Conversation list, unread state, participant presence and latest-message previews are derived from runtime state.
- Episode events can add/remove/update characters and groups only through the authorized world director.
- Player commands cannot mutate world state directly.

### 6.2 Branching dialogue, trust and choices
- Episode authors define prompts, options, eligibility conditions, costs and resulting effects.
- Choices can be free or premium (for example, a diamond-priced message choice).
- Validate condition, price, player balance, active episode and duplicate/idempotency key at commit time.
- Currency deduction and branch outcome are atomic. Insufficient balance or unmet conditions leave state unchanged.
- Never charge or reveal a premium choice from a UI-only optimistic update.

### 6.3 Typing indicators
- Capability and active typing event are separate.
- Episode declares whether a character may type in a conversation.
- An explicit active event starts typing; capability alone never creates an indicator.
- Missing capability denies typing. Stop/cancel on interruption, message delivery, event cancellation or conversation teardown.
- Support participant-aware group typing, delayed starts and cancellation.
- Player sending a message does not automatically cause character typing.

### 6.4 Calls
- Calls are authored by episode data, not generated by generic UI behavior.
- Support independent incoming, player-initiated and character-to-character permissions.
- Episode controls recipient, trigger, availability window, response mode, timing, audio/video/transcript assets, follow-up messages, interruption and outcome.
- Validate permission and state again at every transition.
- Clean up all timers, playback, signals and pending operations when call ends.

### 6.5 Evidence and investigation
- Evidence items have stable IDs, media references, unlock conditions and source/context.
- Evidence board presents discovered items and their relationships; only episode-defined clues can be surfaced.
- Hacker or character events may reveal evidence through authorized runtime commands.
- UI does not invent clues, infer story facts or grant discoveries on its own.

### 6.6 Progression and economy
- Player state owns currency, inventory, cosmetics, achievements, rewards, unlocks and save progress.
- Episode defines reward eligibility, payload and timing.
- Reward claims and purchases require authoritative transaction results.
- Keep economy state consistent across UI screens; no hardcoded sample balances in production.

---

## 7. Unknown-identity hacker NPC

The hacker is an optional episode-defined character, not a hardcoded engine character. The episode may enable a hidden contact and grant individual capabilities with explicit access scopes.

Potential abilities:
- Character/group management.
- Conversation access, message replay, live monitoring, conversation search and deleted-message recovery.
- Contact intelligence, evidence discovery, file intelligence and identity investigation.
- Threat alerts, mission guidance and emergency intervention.

Rules:
- Ability flag and target scope are both required. Wildcard scope means all entities in the current fictional episode only.
- Missing permission or scope denies the action.
- Live monitoring requires its own ability and only captures newly committed messages in authorized conversations.
- Deleted-message recovery requires message-recovery ability plus explicit deleted-message access.
- Emergency intervention can dispatch only an event already declared by the episode.
- Hacker messages and discoveries are delivered through the episode-defined hacker conversation.
- World changes are episode-scoped save overlays; never rewrite installed package files.
- Hacker abilities operate exclusively on fictional NIGHTWIRE data. No real device messages, accounts, networks or external systems are accessed.
- A different episode may define another hacker, different powers or no hacker at all.

See `docs/WORLD_AND_HACKER_SCHEMA.md` for the detailed JSON schema and action vocabulary.

---

## 8. Engine architecture

### 8.1 Responsibility split

**NIGHTWIRE Core owns:** application lifecycle, UI shell, reusable renderers, state services, event/condition/effect runtime, persistence, episode package manager, validation, media handling and platform integration.

**Episode package owns:** metadata, characters, profiles, conversations, messages, choices, calls, media, events, conditions, unlocks, evidence, localization and feature visibility.

Episode packages are immutable after validation/installation. Player changes live in save data and episode-scoped overlays.

### 8.2 Required logical modules

| Module | Responsibility |
|---|---|
| `core/` | lifecycle, service wiring, signals, config and versions |
| `systems/episodes/` | manifest, schema, compatibility, package validation/cache/activation and backend adapter |
| `systems/state/` | player state, save/load, inventory, currency, flags and progress |
| `systems/events/` | trigger evaluation, condition evaluator, scheduler and effect executor |
| `systems/messenger/` | conversation/message state, delivery/read state and commands |
| `systems/dialogue/` | choice prompts, conditions, idempotent selection and branch outcomes |
| `systems/characters/` | profiles, relationships and world director |
| `systems/calls/` | call state machine, directional permissions, timers and media lifecycle |
| `systems/media/` | safe package-relative asset resolution and playback/viewers |
| `systems/files/` | transfer permissions, catalogue, transfer state and cancellation |
| `systems/progression/` | rewards, achievements, unlocks and economy transactions |
| `systems/platform/` | clipboard/share, notification permission, Android Back and lifecycle |

Use GDScript and Godot-native resources/scenes. Keep UI presentation separated from authoritative systems.

### 8.3 Declarative conditions and effects

Conditions use allow-listed data operators, including:
- Boolean: `all`, `any`, `not`.
- State: `flag_equals`, `variable_equals`, `progress_at_least`.
- Economy: `currency_at_least`, `item_owned`.
- Feature/story: `feature_state_is`, `conversation_available`, `choice_selected`.
- Event: `event_completed`, `event_not_completed`.

Effects use allow-listed operations, including:
- `set_flag`, `set_variable`, `set_progress`.
- Validated `add_currency`, `grant_item`, `consume_item`.
- `append_message`, `set_unread`, `show_notification`.
- `start_typing`, `stop_typing`.
- `schedule_event`, `cancel_event`.
- `present_call`, `end_call`.
- Validated `unlock_feature`, `complete_reward`.
- Authorized `world_action` and `hacker_action`.

Unknown operators/effects fail closed. Never map arbitrary episode text to method names, scene paths or executable expressions.

### 8.4 Command and transaction contract

Every state-changing command includes:
- Unique `command_id` idempotency key.
- Active session ID.
- Episode ID and version.
- Namespaced command type.
- Stable entity IDs.
- Optional expected state version.
- Only user-selected or episode-authorized payload.

Results are explicit:
- `accepted`: authoritative resulting state/version.
- `rejected`: stable reason; no state mutation.
- `pending`: stable operation ID; no premature success.
- `failed` or `cancelled`: no partial commit unless a defined compensating event exists.

Duplicate commands must not duplicate messages, currency deductions, transfers, rewards or choice branches.

### 8.5 Runtime lifecycle

1. Load local configuration and compatible released manifest.
2. Select episode and validate schema, engine compatibility, checksum, package paths and media references.
3. Install to a staging location; activate atomically only after full validation.
4. Retain last known-good package until new activation succeeds.
5. Initialize episode context without overwriting durable player data.
6. Build UI view models from validated runtime state.
7. Evaluate triggers and schedule cancellable events.
8. Route UI commands through typed command router and re-check permissions/conditions at commit.
9. Save durable state atomically; recover last valid save after interruption.
10. On quit/interruption, cancel timers, playback, pending transient operations and stale callbacks.
11. Keep installed episodes playable offline.

---

## 9. Episode package and delivery pipeline

### 9.1 Package model

A package should include:
- Episode metadata and stable episode ID/version/schema version.
- Engine compatibility range and required capabilities.
- Characters and profile definitions.
- Conversations, messages, choices and participant lists.
- Events, triggers, timing, conditions, interruption policy and declarative effects.
- Feature visibility/unlock configuration.
- Calls, typing capabilities and file-transfer definitions.
- Evidence, achievements, rewards, offers and localization.
- Package-relative media files.
- Release manifest with published/released state, checksum and package size.

Current prototype episode directory: `episodes/ep01_signal_zero/episode.json`. Treat it as test content, not proof that the production publishing backend is complete.

### 9.2 Publishing flow

1. Author episode content in the separate private episode repository.
2. Push changes to that private repository.
3. Backend reads the repository using server-side credentials.
4. Backend exposes only validated, released episode metadata and approved package downloads.
5. Client checks the configured catalogue endpoint.
6. Client downloads, validates, caches and atomically activates compatible packages.
7. New compatible episode releases become available without a new APK.
8. Previously installed episodes remain playable offline.

### 9.3 Security and compatibility

- Never put GitHub tokens, private keys or repository credentials in APK/project/episode files.
- Backend serves approved released packages only; no arbitrary private-repository browsing.
- Validate IDs, paths, sizes, checksums, schema versions, engine compatibility and media references.
- Prevent path traversal and unsafe file resolution.
- Never execute downloaded code.
- Reject unsupported schemas clearly; do not silently reinterpret.
- Keep player saves separate from immutable package data.
- Backend owner/name, API base URL, endpoint contract and authentication details must come from project configuration. Do not guess them.

---

## 10. Save, persistence and offline behavior

- Persist player identity/display name, preferences, currency, inventory, selected cosmetics, story flags/progress, choice history, discovered evidence, achievements, saved places/ratings and episode-scoped world overlays as applicable.
- Use stable IDs, versioned save schema and atomic writes.
- Preserve last-known-good save and recover after interrupted writes.
- Episode update must not overwrite player progress.
- Package files remain immutable; player/world changes are overlays.
- Separate transient UI state (open drawer, scroll position, draft input) from durable game state.
- Offline play uses cached validated episode packages. Catalogue/update failure must not block installed content.
- Pending external transactions must be recoverable and must never be mistaken for success.

---

## 11. Development roadmap and gates

The work order is deliberate. Do not jump ahead to content infrastructure or APK packaging while the playable client is incomplete.

### Phase A — UI completion and acceptance
- Complete all core and expanded UI surfaces in the visual specification.
- Verify every visible control has a working action, explicit disabled state or honest not-connected state.
- Verify responsive layouts, navigation, Back, modal stack, scrolling, keyboard behavior, loading/empty/error/offline/locked states.
- Keep episode-specific content out of reusable screen scripts.
- Physical Android touch/safe-area validation is performed with the first complete Android build, not by exporting premature APKs.

### Phase B — Engine implementation
- Implement and test the GDScript services against the frozen UI-engine contract.
- Complete state ownership, command routing, idempotency, persistence and event scheduling.
- Complete messenger, dialogue/choices, characters/world, typing, calls, attachments, media, evidence and progression.
- Complete episode validation, package cache, activation and offline behavior.
- Use tests and CI to prove each subsystem; do not treat file existence as feature completion.

### Phase C — UI/engine integration
- Connect every screen to real view models and typed commands.
- Remove fake/sample-only behavior from production paths.
- Confirm pending/accepted/rejected/failed states.
- Validate all feature visibility transitions and deep links.
- Confirm all systems obey episode permissions at both navigation and commit time.

### Phase D — Episode pipeline
- Formalize the private episode repository and backend API configuration.
- Implement secure release discovery/download and package validation.
- Test a newly released package without changing the engine.
- Prove old cached content remains playable offline.

### Phase E — Complete-game verification
- Run end-to-end story from startup through meaningful progression.
- Test at least two distinct episode packages through the same engine.
- Test save/reload, interrupted operations, duplicate commands, offline mode, package update/rollback, missing media and incompatible schema.
- Validate calls, typing, files, choices, world mutations, hacker scope and rewards.
- Perform physical Android QA: safe areas, keyboard, scrolling, touch targets, performance, audio/video playback, notifications and lifecycle.

### Phase F — Android release build
- Only after all prior gates pass and owner authorizes it.
- Configure and verify Godot Android export templates/presets and signing requirements.
- Build APK for device testing; verify installation, startup, gameplay and offline behavior on physical Android.
- Keep CI test-focused until the release gate. APK artifacts are not the definition of game completion.

### Definition of complete
NIGHTWIRE is not complete because the UI renders, tests pass, or an APK exists. It is complete when a player can install and run the game, enter the story, receive episode-authored messages/calls, make valid choices, inspect evidence/media, progress and save/reload, and play a cached episode offline without bypassing permissions or losing state.

---

## 12. Current repository baseline (verified 2026-12-25)

This section is a snapshot, not a claim that all listed code is complete or release-ready.

- Repository: `WAE-Nahiyan/NIGHTWIRE-Modern`.
- Active development branch: `engine-development`.
- Phase 1 audit baseline: `fcffed53a65099c5fc0aaadc994ce4d12f2166cf`; post-audit CI/UI hardening snapshot: `78d78db47a84c6210150b8761f7291d7e8c534e9`.
- `main` was separately inspected at `e4fd338c2079669e0d95fe94224e08ef7c7a7b47`; do not modify it for this plan. GitHub branch metadata reports `protected: false` for both `main` and `engine-development`; required status checks are not enforced. The prior claim that `main` was protected was incorrect. Enable branch protection/rulesets in repository settings before relying on that safeguard.
- Other existing branches include `engine-runtime`, `feature/episode-driven-world-and-hacker` and `ui-completion`. Do not merge or switch branches without reviewing their current state.
- Godot project configuration and Android export preset exist.
- UI scripts exist under `scripts/ui/`; main UI orchestration is in `scripts/main.gd`.
- Engine scripts exist under `scripts/engine/`, including call system, command router, condition evaluator, effect executor, episode package store/release client/runtime/validator, event scheduler, file transfer system, player state, progression, save service and world director.
- Test suite includes `tests/engine_runtime_smoke.gd`.
- Docs already present: `UI_SPECIFICATION.md`, `ENGINE_ARCHITECTURE.md`, `IMPLEMENTATION_ROADMAP.md`, `UI_ENGINE_CONTRACT.md`, `UI_ENGINE_MAPPING.md`, `WORLD_AND_HACKER_SCHEMA.md`.
- Episode fixture exists at `episodes/ep01_signal_zero/episode.json`.
- The Android preview workflow that exported APKs on every `engine-development` push has been removed. UI/engine/world validation now runs on development pushes and pull requests without packaging. A pre-removal run had already created a temporary APK artifact; see `docs/PHASE_1_AUDIT_2026-12-25.md`.
- Existing source/docs describe a UI implementation and headless acceptance checkpoint, but physical Android QA and complete end-to-end gameplay remain release gates.
- The Phase 1 repository audit and CI hardening findings are recorded in `PHASE_1_AUDIT_2026-12-25.md`.
- A previous file-transfer pending-state correction was part of recent development context; its current full regression status must be verified by tests, not assumed from this document.
- Profile display-name editor, WebFox query validation and other UI refinements are recorded in the UI specification. Re-check current code/tests before treating each as verified.

### Phase 2 progress — persistence and command transaction hardening (2026-12-25)

- `submit_command()` checks episode-progress persistence and player-save results. Failed commits restore player state, episode progress, call state and staged presentation effects; a failed command ID remains retryable.
- Nested events and scheduled-event changes share the owning command's persistence boundary. Standalone event dispatch also checks both persistence steps and rolls back on failure.
- Save-service failure injection covers temporary-file open, backup rotation and final temporary-file promotion.
- Premium-choice regression verifies that currency cost, choice history, outcome event, branch flags, messages and notification delivery commit together or roll back together.
- Failed-event rollback coverage includes notification suppression, call replacement restoration, file-transfer status rollback, world-group mutation rollback and scheduled-event rollback.
- Profile bio, cosmetic selection, notification preferences, subtitle preferences and analytics consent now pass through the durable `profile.customize` command. The UI restores its view from authoritative PlayerState after a failed save; the ConfigFile is a compatibility mirror, not the source of truth.
- Currency HUD values, display name, profile identifier and bio synchronize from committed PlayerState.
- Latest full Godot 4.3 validation passed on commit `a45709a53123ecd967e870de51bb9a1f4600b759`: [workflow run 51764700482](https://github.com/WAE-Nahiyan/NIGHTWIRE-Modern/actions/runs/51764700482). It passed parsing, startup, UI, engine transaction and world/hacker suites.
- Added `tests/signal_zero_end_to_end.gd` and a dedicated CI step that walks all 21 Maya choice prompts through a valid ending, then reloads the saved player state and verifies the ending and final choice remain committed. The complete Godot 4.3 workflow passed: [workflow run 51765054202](https://github.com/WAE-Nahiyan/NIGHTWIRE-Modern/actions/runs/51765054202).
- Current transaction guarantees cover synchronous persistence failures. The post-commit presentation queue is in-memory, not a durable outbox. Current in-game presentation effects (typing, call UI, banners and toast-style notifications) are intentionally ephemeral; durable story consequences and player-visible history must already be saved. Any future external effect that must survive process death requires a persisted outbox with stable IDs and idempotent consumers.
- Active call state is transient. Synchronous rollback restores the previous call and timer, but process-death recovery for an active call is not implemented.
- No APK/AAB was generated. Physical Android QA, production episode backend configuration and complete end-to-end story verification remain release gates.

### Production gameplay integration audit — 2026-12-25

- Completed a first-pass UI-to-runtime audit and recorded the findings in [Production Gameplay Integration Audit](PRODUCTION_GAMEPLAY_INTEGRATION_AUDIT_2026-12-25.md).
- Fixed a misleading daily reward reset UI state: an active episode no longer makes RESET appear eligible unless episode data explicitly sets `reward_reset.eligible`. Runtime validation remains authoritative.
- Added UI regression coverage for both ineligible and explicitly eligible reset states in `tests/ui_navigation_smoke.gd`.
- Confirmed that WebFox search, store checkout/restore and the production release backend are not integrated; their current unavailable/presentation-only behavior is documented rather than presented as functional.
- Implemented condition-driven achievement eligibility and validator checks; connected the achievements screen to the durable `achievement.claim` command.
- Added four Signal Zero achievements and runtime/UI tests for eligibility, reward commit, duplicate prevention and save/reload. Full CI passed in [run 51766263702](https://github.com/WAE-Nahiyan/NIGHTWIRE-Modern/actions/runs/51766263702) on the achievement integration commit.
- Signal Zero feature flags: Messenger/Profile/Achievements unlocked; Calls/Evidence included but locked; Map/Puzzle/Apps excluded; Shop unlocked without a billing provider. Daily rewards remain undefined.
- Physical Android QA remains outstanding; headless Godot CI does not verify device lifecycle, keyboard, audio focus, media decoding or real-device GL performance.

### Immediate next priorities

1. Continue the first-episode UI action audit and add regression tests for actions that should be authoritative or explicitly unavailable.
2. Continue the first-episode UI action audit and add regression tests for actions that should be authoritative or explicitly unavailable.
3. Define backend contracts for episode releases, WebFox search and billing; implementation requires deployment endpoints/provider configuration and server-side verification.
4. Author a second distinct episode package before extending cross-episode end-to-end coverage.
5. Keep Android packaging deferred until the complete-game verification gate passes and owner authorization is given.
6. Enable GitHub branch protection/rulesets separately; the repository currently reports no branch protection on `main` or `engine-development`.

---

## 13. Source-of-truth documents

This master plan summarizes the project. The following files retain detailed implementation contracts and must be kept synchronized:

- [UI specification and interaction matrix](UI_SPECIFICATION.md) — screen-by-screen visual details, states, interactions, expanded UI, call flows, attachments, typing and premium choices.
- [Engine architecture](ENGINE_ARCHITECTURE.md) — client/content boundary, package release/security model, runtime and hacker architecture.
- [Implementation roadmap](IMPLEMENTATION_ROADMAP.md) — phase ordering and completion gates.
- [UI-to-engine contract](UI_ENGINE_CONTRACT.md) — data ownership, state and command contracts.
- [UI-to-engine mapping](UI_ENGINE_MAPPING.md) — screen-to-system mapping, command envelope, runtime lifecycle and module boundaries.
- [World and hacker schema](WORLD_AND_HACKER_SCHEMA.md) — character/group permissions, hacker abilities/access scopes and typing permissions.

**Change-control rule:** when a UI, schema, permission or engine contract changes, update the detailed source document and this master plan if the change affects product scope, architecture, security or milestones. Keep stable IDs and backward compatibility in mind. Do not silently weaken a permission or release gate.

---

## 14. Explicitly out of scope until later

- Premature APK/AAB builds and release packaging.
- Episode authoring tools inside the game.
- Private GitHub credentials or direct private-repository access from the client.
- Arbitrary executable episode scripts.
- Real-world surveillance or access to personal messages/accounts.
- Hardcoded episode-specific story branches in reusable engine code.
- Fake shop purchases, fake rewards, fake file transfers or fabricated WebFox/map results.
- Final actor footage, final cinematic artwork, final audio and final store configuration until approved assets/providers are supplied.

---

**Project north star:** Build the complete, reusable NIGHTWIRE game first. The episode should control the story; the engine should make that story playable; the UI should present it honestly; and the APK should come last.
