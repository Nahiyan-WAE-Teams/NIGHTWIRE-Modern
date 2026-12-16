# NIGHTWIRE UI Specification and Interaction Matrix

Status: Phase 1/2 working specification. This document describes the UI target; a screen is not complete until its layout, states and interactions are implemented and validated.

## Global visual system

- Reference canvas: 480 × 1066 logical pixels; responsive canvas scaling for Android aspect ratios.
- Horizontal content inset: approximately 4% of screen width.
- Card radius: 12–18 px; pill buttons; restrained soft shadows.
- Typography: system sans-serif for UI. NIGHTWIRE/WAE STUDIO identity must be original; Moonvale/Everbyte are visual references only and must not appear as game branding.
- Type scale: title 22, subtitle 12, body 13–14, small 11, timestamp 10, buttons 13–15 logical px.
- Palette: black #000000; navy #141A2A; chat #1B2233; card #1A2133; drawer #0F1424; white #FFFFFF; field #E9EAF0; muted #9AA0B0; pink #E85CC0; purple #7B4DD6; accent #FF2E63; gold #FFC93C; cream #F2E8D5; incoming #2A2F3E.
- Currency HUD on eligible game screens: coin and gem symbols approximately 24 px, bold amount 13 px, clearly legible. Values come from player state, never hardcoded. A reward-screen top bar may instead show hearts, rank and currency as specified by that screen.
- Episode banner: on Messenger, Apps and Shop when the active episode has a completion/update banner; cream bubble, question-mark affordance, episode-supplied text. It is not a universal always-visible header.
- Stories row: Messenger may show episode-provided story circles between the episode banner and conversation list. Each story is independently available and opens its own viewer.
- Bottom navigation: Chat, Puzzle, Profile, Apps, Shop; 5 equal-width targets; dark navy #141A2A background, white outline icons and labels, active icon filled white. Chat unread dot, Profile gem badge and Apps WebFox badge are state-driven. Puzzle appears only when included and unlocked by the active episode.
- Gesture indicator and system status area must respect Android safe areas. Do not draw fake status icons over actual OS chrome.
- Placeholder art must be clearly replaceable and must not be mistaken for final game assets.

## Screen 1: Splash

Visual target:
- Black background, centered original WAE STUDIO/NIGHTWIRE identity with a temporary flame motif behind/near the mark.
- Small studio tagline, loading indicator/version and fiction disclaimer near bottom.
- No tap-to-continue interaction. Fade in over 0.5 seconds and transition automatically.

States:
- Initializing, loading, ready, recoverable initialization error.
- Do not show third-party studio branding or third-party game logos.

Interactions:
- None. Splash advances automatically when initialization completes or a bounded fallback timeout is reached.

## Screen 2: Title

Visual target:
- Full-screen cinematic placeholder background, dark navy lower gradient, NIGHTWIRE title and subtitle, centered loading spinner followed by Start Story, version/studio credit.
- Replace background placeholder with final approved artwork later.

States:
- Loading assets, ready, update required, offline, error.
- Start button disabled until required local startup data is ready.

Interactions:
- Start Story opens consent if no consent choice is saved; otherwise opens Messenger/home.
- Fade transition to black before entering the next screen.

## Screen 3: Analytics consent

Visual target:
- Dimmed background and centered navy card, illustration placeholder, title, concise explanation, privacy link, Allow and Do Not Allow actions.

States:
- Choice not yet made, allowed, declined.
- Consent is optional and persisted. Declining analytics must not block the game.

Interactions:
- Allow and Do Not Allow both continue to the game, persisting distinct choices.
- Privacy link opens the privacy destination.

## Screen 4: Messenger home

Visual target:
- Navy header with drawer control, Messenger title/subtitle, add-person action and prominent currency HUD.
- Optional push notification card; white conversation list with avatar, online indicator, contact identifier/name, latest message and unread marker.
- Chat bottom navigation active.

States:
- Loading, empty inbox, populated inbox, unread conversation, new chat request, offline/stale data, error.
- Notification card is transient and dismissible.

Interactions:
- Conversation row opens its chat by stable conversation ID.
- Drawer control opens settings drawer.
- Add-person action opens the contact/request flow.
- Bottom navigation opens Profile, Apps or Shop.
- Notification tap opens the relevant conversation/event.

## Screen 5: Settings drawer

Visual target:
- Slides from left over 0.3 seconds; width approximately 88%; dark #0F1424 surface.
- Player avatar and truncated player ID, close/back control, Save/Load gradient action, episode/story/account actions, language/subtitles, help, privacy/data preferences, social links and version.
- Dimmed outside area.

States:
- Open/closed; save/load progress; confirmation required; operation success/failure; settings values.
- Destructive actions require explicit confirmation and must never execute from a generic row tap.

Interactions:
- Outside tap and Android back close the drawer.
- Save/Load opens a dedicated selection/confirmation flow.
- Reset Episode, Restart Story and Delete Account open separate confirmation dialogs.
- Language and subtitles open selectors/toggles.
- Help/privacy/social rows navigate to their configured destinations.

## Screen 6: Profile

Visual target:
- Dark blurred/placeholder backdrop; white rounded profile card beginning around 30% down; avatar overlaps card top.
- Player identifier, Customize action, profile fields, Awards, Media, Achievements with progress, notification preference and Share section.
- Scrollable content above bottom navigation.

States:
- Empty/default profile, populated profile, edit state, achievement progress, no media, notifications on/off.
- Profile values and progress are player data, not episode-specific UI constants.

Interactions:
- Customize opens customization.
- Editable profile rows open field editors.
- Achievement rows open detail.
- Notification control persists preference.
- Share opens platform share flow where available.

## Screen 7: Profile customization

Visual target:
- Dark header with back action, currency HUD, chest/Open Now affordance and Done.
- Profile preview card with tabs Bio, Avatar, Frame and Background.
- Bio fields and own panel; 3-column avatar grid; 2-column frame/background grids.
- Scrollable item area; locked/new/gem/owned states clearly differentiated.

States:
- Tab selection, owned, locked, new, selected, purchase/unlock pending, insufficient currency, load failure.
- Catalog data and asset references are data-driven. Do not hardcode individual inventory items in screen scripts.

Interactions:
- Tabs switch instantly while preserving scroll/selection where sensible.
- Item tap selects owned item or opens unlock/purchase confirmation for locked item.
- Done commits selection and returns to Profile.
- Back discards or confirms unsaved changes when necessary.
- Open Now opens the relevant reward flow.

## Screen 8: Apps

Visual target:
- Header and currency HUD; 4-column × 2-row app grid; app availability/new indicators; descriptive text; recommended actions; progress bar with 8 slots and reward markers; Fill the Bar action.
- Apps bottom navigation active.

States:
- Available, locked, new, unavailable, progress incomplete/complete, offline.
- App catalogue and unlocks are configuration/state driven.

Interactions:
- App tile opens the associated app/system.
- Locked app explains unlock condition.
- Fill the Bar opens the reward/progression explanation.
- Empty slots remain visually distinct from available apps.

## Screen 9: Call dialer

Visual target:
- Dark header/back control; white body; 3 × 4 keypad; light gray rounded keys with number/letter labels; green circular call action.
- Bottom navigation shown with Apps active and phone availability badge.

States:
- Empty number, entered number, invalid number, call available, call in progress, call unavailable, call ended.
- Actual call content and media/event references are supplied by episode data.

Interactions:
- Key taps append symbols; delete clears last symbol; long-press clear may clear all.
- Call validates the entered number and opens the configured call experience.
- Back returns to Apps.

## Screen 10: Shop

Visual target:
- Dark purple gradient background; back/header/currency HUD; prominent beginner and best-offer cards; smaller gem/coin offer rows; offer tags; More Offers and Restore Purchases.
- Shop bottom navigation active.

States:
- Loading offers, loaded, unavailable/offline, purchase pending, success, cancelled, failure, restore pending/result.
- Prices, packages and labels must be configured by the shop provider, not embedded in UI layout code.
- Currency display is player state. Real-money purchase handling must be integrated with a supported billing provider before release.

Interactions:
- Offer tap opens purchase confirmation/provider flow.
- Restore Purchases invokes provider restore.
- More Offers expands or navigates to additional configured offers.
- Never show a fake successful purchase from a placeholder button.

## Screen 11: Chat

Visual target:
- Navy header with back, participant identifier, online state and profile action.
- Chat background #1B2233; incoming dark bubbles with avatar/timestamps; outgoing cream bubbles/timestamps.
- White/light input bar with rounded field and send action.
- Typing indicator, choice sheet and auto-scroll behavior.

States:
- Empty conversation, history loading, normal timeline, incoming/outgoing message, sending, failed send, typing, choice required, offline.
- Message types should be extensible: text, image, audio, video, system/event, evidence and choice prompt as required by the final content design.

Interactions:
- Send submits non-empty text and clears input only after accepted local enqueue.
- Timeline scrolls to newest message over 0.3 seconds when appropriate.
- Typing indicator animates at approximately 0.8-second cadence and stops when state changes.
- Choice sheet slides up/down over 0.3 seconds; selected choice is recorded and cannot be accidentally submitted twice.
- Back returns to Messenger; profile action opens participant profile.
- Message content is supplied by conversation data, never embedded in a character-specific screen.

## Shared overlays and micro-interactions

- Toast: 92% width, about 6.5% height, dark rounded surface; slide/fade in 0.3s, hold 3s, fade out 0.3s.
- Push notification: slide down 0.3s, hold up to 6s, slide away; tapping opens target.
- Drawer and choice sheet: 0.3s transitions.
- Spinner: 8 dots, 28 px, one rotation per second.
- Typing dots: 0.8-second cycle.
- Button pressed state changes immediately.
- All overlays must support Android back and must not leave invisible input-blocking controls.

## UI completion checklist

- [x] All 11 screens implemented with original NIGHTWIRE/WAE STUDIO branding.
- [x] Responsive portrait layout smoke-tested at reference and alternate logical Android aspect ratios.
- [x] Every navigation and back path works.
- [x] Every visible action has a real action, an explicit disabled state, or a documented honest placeholder.
- [x] Empty/loading/error/offline and locked/owned states are designed where applicable.
- [x] Drawer, toast, notification and choice-sheet overlays have dismissal/interaction coverage.
- [ ] Scroll containers and text input verified with Android touch/keyboard behavior.
- [x] Temporary art is isolated and replaceable.
- [x] Episode-specific story/progression content is supplied by episode/player data rather than hardcoded into reusable UI.
- [x] UI-to-engine data/state mapping is produced before engine architecture implementation.

## Current implementation snapshot

The current branch contains a navigable UI implementation for all specified screens and feature surfaces, shared theme/components, settings drawer, toast/push-notification/choice overlays, local player profile preference persistence, replaceable asset catalogue, episode-aware feature visibility, and shared chat/call/attachment renderers. Profile customization now includes a persistent display-name editor; WebFox validates search input; Map provides a clipboard share fallback; notification preferences and locked cosmetics have explicit interaction states; episode choices filter unmet conditions and reject insufficient/duplicate submissions.

The UI implementation and headless acceptance gate passed on 16 December 2026. The full UI-to-engine mapping is frozen in `docs/UI_ENGINE_MAPPING.md`. This is not a release-complete game:
- Final character, episode, shop and app artwork has not been supplied.
- Store purchases, episode-backed message/call transactions, account actions, cloud saves, native share sheet and WebFox backend search are intentionally not connected.
- Android safe-area, keyboard, scrolling, physical touch, OS notification permission and real audio/video playback validation are deferred until the first complete Android build.
- Engine implementation may now begin against the frozen contract; no APK/AAB is to be exported until the complete-game gate.

---

# Additional reference capture: progression-aware UI and expanded feature set

This section records the additional video observations supplied after the initial 11-screen reference. It extends the original specification; it does not replace the original Moonvale-derived visual language.

## Critical visibility and episode composition rule

**A UI feature existing in the project does not mean it is visible in every episode.**

The active episode declares which feature types it uses and when each becomes available. The UI must obey these rules:

1. `excluded`: the episode does not use this feature. Do not render its tab, app tile, badge, banner, entry point, empty placeholder, or navigation target unless a specific reference explicitly requires an empty slot.
2. `included_locked`: the episode uses this feature, but the story has not unlocked it yet. Keep it hidden by default. Render a locked tile only when the reference or episode design explicitly calls for a visible locked item.
3. `unlocked`: render the feature and its entry points.
4. `temporarily_unavailable`: the feature is part of the episode but cannot currently be used; show an appropriate disabled/loading/error state only where the reference calls for it.

Do not confuse `excluded` with `locked`. An episode that never uses WebFox must not show a grey WebFox icon saying Locked. An episode that unlocks WebFox later may reveal its icon at the correct story moment. The same rule applies to Puzzle, Map, Gallery, Stories, calls, media, achievements, profile fields and other feature entry points.

The UI catalogue defines what the application can render. Episode/player state decides what is currently visible. Screens must be able to render every supported feature for design/testing, while runtime visibility is filtered by the active episode state. Never hardcode one episode's unlock schedule into a reusable screen.

## Expanded global UI

- Currency reference values in the supplied capture: 552925 coins and 407762 gems, later increasing with rewards. These are visual reference values only; production UI binds to player currency.
- Episode completion banner: cream speech bubble, approximately 92% width × 6% height, 16 px radius, bold brown episode text and overlapping blue question-mark button. Appears on Messenger, Apps and Shop only when supplied by episode/player state.
- Bottom navigation: five equal-width tabs, Chat, Puzzle, Profile, Apps and Shop; dark navy background #141A2A; white outline icons and white 11sp labels; active icon filled white. Chat unread dot is pink. Profile can show a purple gem badge. Apps can show a WebFox/fox badge when available.
- Reward-screen top bar: heart count at left, rank in center, coin/gem HUD at right. Used by Daily Rewards and Achievements rather than the Messenger header.

## Messenger expanded list and stories

- Stories row sits below the episode banner. Four circular story previews are shown in the reference; story content, order, ring color and unread state are data-driven.
- Conversation list is a white scrolling surface. Rows contain avatar, bold black display name, one-line gray preview, right-aligned timestamp and a light divider. Rows support ordinary contacts, Secret Chat prefixes and Group Chat N Person labels.
- The reference list includes multiple named and identifier-only conversations, including Eric, Jessy, Ash, Charlie, Sophia, Dan and Cleo, Julie, Thomas, Lilly and several numbered contacts. These are sample reference data, not universal hardcoded characters.
- Tapping a row opens its conversation by stable conversation ID. Tapping a story opens that story's viewer. Smooth vertical scrolling must work on Android.

## Daily Rewards / Puzzle

- Dark blurred full-screen background; two centered ice-frame reward cards with frosted edges and icicle details.
- Available card: gold star with level/count, XP reward, progress bar and play/claim action.
- Locked card: dimmed lock presentation only when that reward slot exists but is not yet unlocked.
- Lower section contains DAILY REWARDS title, explanatory text and a reset-options action.
- Claiming rewards updates player state and currency/XP; reset action opens its own confirmation/eligibility flow. No fake reward success in UI-only preview.

## Expanded Profile

- Player profile uses a crow-on-rock background reference, cyan glowing avatar frame and player-supplied profile values.
- Profile fields are configurable, not fixed labels or fixed personal values. Example fields in the capture include status, relationship, meeting place, social media, zodiac, favorite color and hobbies.
- Awards can show level and title pills.
- Achievements progress supports multiple episode bars plus a general bar, with actual percentages from player state.
- Media empty state includes a bookmark prompt and star icon.
- Profile is scrollable through Awards, Media, Achievements, Notifications and Share.

## Apps and WebFox

- Apps grid supports Map, WebFox, Call, Gallery, Gems and episode-configured empty slots. App icons and new badges are replaceable assets.
- Reward progress panel supports eight reward markers, currency markers, timer state and Fill the Bar action. Timer and reward availability come from state.
- WebFox is a dedicated browser UI: dark purple header, secondary purple search strip, lock/search field, player avatar, light gray body, centered fox logo/title and main search field. Keyboard opens when search is focused. Search backend is a later integration, not simulated as a successful result.
- If an episode does not include WebFox, its tile and browser entry point remain absent.

## Map feature

- Map loading screen uses a gray gradient, replaceable map icon and animated loading dots.
- Map screen uses episode-supplied map imagery/data, top place selector/search, player avatar, close action, zoom controls, primary and secondary pins, attribution and a collapsible white place sheet.
- Place selector opens a dropdown of configured places. Selecting a place updates the map and place details.
- Expanded place sheet includes horizontal photo carousel, opening-hours row, rating summary, review distribution, review cards, rate-now stars and saved/share actions.
- Rating changes and achievement toasts are state-driven. Map imagery, place names, reviews and ratings in the supplied capture are reference/sample data only. Do not imply third-party map data or verified reviews in production unless a real provider supplies them.

## Achievements

- Reward-style top bar with heart count, rank and currency.
- Scrollable list of cream achievement cards. Each card contains badge number/icon, completion label, title and truncated description.
- Completed and incomplete rows have distinct visual treatments. The achievement catalogue and completion state are data-driven.
- Achievement toast: cream surface, badge, COMPLETED label, achievement title and gem reward; short slide-in/hold/slide-out animation.

## Character profiles, media folders and stories

- Character profile shares the same Moonvale visual language but uses character-specific episode assets and data. Includes avatar, optional verified marker, identifier, configurable profile fields, media visibility badge, folder card and three-column media grid.
- Media folders open a dedicated dark gallery grid. Items may be images or videos; video items show a play affordance. Favorite markers and folder counts are data-driven.
- Story viewer has a black header with story avatar/title/subtitle/close action, full-bleed replaceable media, and bottom comment/like controls. Comments open a comments view; like state persists according to game state.
- Secret/group chats reuse the same chat renderer with participant lists, per-participant avatars, incoming/outgoing alignment, timestamps and system presence messages such as offline status. These are message types, not separate hardcoded chat screens.

## Expanded Shop and chat

- Shop featured offers support popularity/best-offer ribbons, original/discounted gem amounts, coin bonuses, extra-percentage tags and region-configured prices. The captured BDT values are reference data only. Production offers and prices come from configured store data.
- More Offers expands the configured offer list. Purchase and restore actions must use a real billing integration before any success is shown.
- Chat supports character-specific online/offline state, centered system presence messages, group participant avatars and the same reusable incoming/outgoing bubble language. The supplied Eric offline and Dan/Cleo group examples are data fixtures, not universal text.

## UI completion and validation additions

- [ ] Five-tab navigation is episode-aware and reflects the supplied visual style.
- [ ] Episode banner and stories row appear only when configured and available.
- [ ] Excluded features produce no visible entry point.
- [ ] Included-but-locked features remain hidden unless a specific design requires a visible locked tile.
- [ ] Unlocking a feature reveals its entry point without redesigning the screen.
- [ ] Puzzle/Daily Rewards, WebFox, Map, Achievements, Story Viewer, Character Profile and Media Folder have dedicated reusable screen layouts.
- [ ] Messenger supports a long episode-configured conversation list and smooth scrolling.
- [ ] Profile, currency, reward, map and achievement values are data-driven.
- [ ] Group and secret chats use the shared conversation renderer.
- [ ] Every new screen follows the same Moonvale-derived visual system; no Duskwood UI language is mixed in.

## Incoming and active call sequence (reference clip 0s–59s)

- Incoming call and active call are full-screen, solid `#1A1E2E` surfaces. They have no in-game header, bottom navigation, or in-game status-bar element. The OS status bar should be hidden on these states and remain visible in chat.
- Incoming state: centered caller identifier at 15% height (28sp bold), subtitle at 19% (12sp), circular portrait at 35% (42% canvas width), red Decline and green Accept buttons at 72%. Both buttons are 18% canvas width, rounded 16px. Labels appear below.
- Accept performs a hard cut to active call. Active state retains caller, timer (MM:SS, 12sp), and portrait; only the red end-call button remains, with no caption or other call controls.
- Active timer increments once per second. The episode supplies call duration; the reference clip uses approximately 40 seconds. Ending the call performs a hard cut to chat.
- Chat header includes a call action when the episode enables calls. The call event is invoked by episode/dialogue code through `present_incoming_call(number, duration_seconds)`; the call feature remains absent when excluded.
- The reference conversation uses the existing incoming/outgoing bubble styles. After the call, three incoming messages are appended and separated from previous messages by a centered, non-interactive `NEW MESSAGES` pill. The chat scrolls to the latest message over the normal short scroll update.
- The separate Apps dialer remains a distinct screen; it is not the incoming-call UI.
- All identifiers, portrait art, dialogue, timestamps, and call duration are episode data/fixtures, not permanent global story content.


## Player-initiated calls, unavailable characters and voicemail

Two independent call directions must be supported by the same episode-aware call feature:

1. **Player calls a character, character unavailable:** show a full-screen outgoing-call state with the character identifier, portrait and `Calling...`. This state has no automatic timeout, no automatic voicemail and no fake answer. It persists until the player taps the red hang-up button or the episode explicitly changes the call state.
2. **Player calls a character, character does not answer and voicemail is configured:** show `Calling...` while ringing for the episode-configured ring duration. Then transition to a voicemail announcement screen and play the episode-provided voice asset. Default announcement copy: “This person is not available at the moment. Please leave a voicemail.” The copy and audio path are episode data. Hang-up remains available.
3. **No voicemail asset:** do not synthesize or pretend that audio played. Keep the announcement text visible and allow hang-up. The audio player starts only when a valid episode audio asset is supplied.
4. **Character calls player:** retain the incoming-call and active-call states already specified. This direction is independent from the player's outgoing call response mode.

Implementation entry point: `present_player_call(number, response_mode, ring_duration_seconds, avatar_asset_path, voicemail_asset_path, announcement)`. Valid response modes are `unavailable` (persistent Calling...) and `voicemail` (ring, then announcement/audio). Calls are rejected/hidden when the active episode excludes calls. A player hang-up cancels the practical call flow: delayed voicemail callbacks must check that the outgoing-call screen is still active before changing screens.


## Role-based player-to-character call outcomes

A player-initiated call is episode-authored and can resolve in distinct ways. These are separate outcomes, not interchangeable screens:

- **No answer / unavailable:** show the outgoing call screen with “Calling...” indefinitely. Do not auto-timeout or switch to voicemail. The player ends the call manually.
- **Voicemail:** show “Calling...” for the episode-configured ring duration, then show the voicemail announcement and play the episode-supplied voice asset. The default announcement is “This person is not available at the moment. Please leave a voicemail.” If no valid audio asset exists, do not fabricate playback. Hanging up cancels the pending transition and stops audio.
- **Brief scripted answer:** the character answers after the configured ring duration, the call connects, and an episode-supplied voice clip plays a short scripted exchange (for example, “Hello? Hello? Can you hear me?”). When that clip finishes, the character ends the call and the UI cuts back to the relevant chat. This simulates a live call without requiring player microphone input. The audio path and optional display transcript are episode data. If the audio asset is missing or invalid, do not claim that the character spoke; remain in the clearly non-connected Calling state.

Incoming character-to-player calls continue to use the incoming/active call UI. All call outcomes require the calls feature to be visible for the active episode. Call audio must stop on hang-up, scene teardown, or replacement by another call. Call transitions are state-driven and must not report a successful connection before the configured answer event.


## Universal file attachments and conditional transfer permissions

The shared chat renderer supports episode-configured file attachments. File sharing is not globally enabled: each episode explicitly controls transfer permissions by direction and recipient scope.

### Transfer permission dimensions

- `player_to_character`: whether the player may send a file to an individual character.
- `character_to_player`: whether a character may send a file to the player.
- `character_to_character`: whether characters may exchange files independently of the player's active chat.
- `player_to_group`: whether the player may send a file to a group conversation.
- `character_to_group`: whether a character may send a file to a group conversation.

Permissions are episode data and may additionally be narrowed per conversation or transfer event. A missing permission is denied by default. The UI must hide the player's attachment/send-file entry point when the active conversation does not permit player-originated transfers. The transfer action itself must validate permission again; hiding a button is not authorization.

### Attachment message model

Attachments are message records rendered by the same shared chat component used for text and system messages. Each attachment record has a stable message ID, sender/recipient context, timestamp, file metadata, and optional caption. The file metadata includes a display filename, MIME type or extension, byte size, and an episode asset reference or managed file reference.

Supported presentation categories:
- Images: image preview when a valid preview asset exists.
- Video: thumbnail preview and play affordance when a valid preview asset exists.
- Audio: audio attachment card with duration metadata when supplied.
- Documents: document card showing filename, extension/type and file size.
- Archives and unknown formats: generic file card. Unknown extensions must never break message rendering.

A missing or invalid asset must produce a clear unavailable-file state, not a fake preview or successful download. File display names and metadata are content, not trusted instructions. The client must not execute arbitrary attachments.

### Dynamic behavior

- Characters may send any supported file category to the player when the episode allows it.
- Characters may exchange files with one another through episode events, even when the player is not a participant in that conversation.
- The player may send files only when the episode permits the relevant direction and conversation scope.
- Group transfers are independently permissioned from one-to-one transfers.
- The same attachment renderer is reused across direct, secret and group chats. No character-specific attachment UI.
- Episode data supplies attachment records and available player-send choices. The UI does not invent files or claim a transfer succeeded before the transfer service/event confirms it.
- File selection, transfer progress, failed, unavailable and completed states must be represented explicitly when those interactions are implemented.

### UI acceptance cases

1. Player-send permission denied: no player attachment action is visible, and a direct attempt is rejected by the permission check.
2. Player-send permission allowed: attachment action appears only in eligible conversations.
3. Character-to-player allowed: incoming image, video, audio, document and unknown-file fixtures render in the shared chat.
4. Character-to-character allowed: episode event data can represent a transfer between two non-player participants without requiring an open player chat.
5. Direct permission does not imply group permission, or vice versa.
6. Missing permission defaults to denied.
7. Missing asset renders an unavailable-file card without crashing or claiming a successful open/download.



## Episode-controlled typing indicators

Typing indicators are not an automatic chat animation and must never be triggered merely because the player sent a message. The active episode controls both whether a participant is permitted to display typing activity and whether a typing event is currently happening.

### Capability and runtime event are separate

- **Capability/configuration:** an episode may enable or disable `typing_indicator` for a participant or conversation. Missing configuration defaults to disabled.
- **Runtime event:** a permitted participant may emit a typing-start event and later a typing-stop, message-sent, interrupted or cancelled event. The UI displays dots only while a valid event is active.
- A capability being enabled does not mean the character is currently typing. An active event cannot override a disabled capability.
- Direct, secret and group conversations use the same typing renderer. Group typing is participant-specific; multiple permitted participants may type independently.
- Episode-authored timing may include a delayed start, active duration, interruption/cancellation and the message that follows. If interrupted, clear the indicator and do not invent a message.
- When the participant sends a message, the corresponding typing indicator stops. A conversation change or event cancellation also clears stale indicators.
- The renderer may show participant avatar/name context where appropriate. It must not imply that a character is typing when no authorized active event exists.

### UI acceptance cases

1. No typing capability configured: indicator remains hidden.
2. Capability enabled but no active typing event: indicator remains hidden.
3. Capability enabled and valid active event received: indicator appears for the correct participant.
4. Event from a participant whose capability is disabled: reject it and keep the indicator hidden.
5. Delayed-start event: indicator appears only after the configured delay.
6. Interrupted/cancelled event: indicator clears immediately and no follow-up message is fabricated.
7. Message-sent event: that participant's indicator stops.
8. Group conversation: multiple participants can independently start/stop typing without overwriting one another.
9. Sending a player message alone never starts a character typing indicator.
10. Conversation/screen replacement clears stale typing presentation.



## Fully episode-authored call system

Calls are not globally available phone interactions. The active episode controls call capability, availability, initiation, timing, participants, outcomes and consequences. The reusable UI only presents the call state it is given.

### Independent call directions and permissions

- `character_to_player`: whether a character may initiate an incoming call to the player.
- `player_to_character`: whether the player may initiate an outgoing call to a specific character.
- `character_to_character`: whether characters may call one another as episode events, independently of the player's active screen.
- Group/conference calling is a separate capability and remains disabled unless explicitly configured.
- Each direction may be enabled globally for an episode and narrowed by participant, conversation, chapter, story flag or a specific call event.
- Missing capability or permission defaults to denied. A visible dialer or call button is not proof that a particular recipient is callable.
- The episode may expose the Apps dialer, a chat-header call action, a contact action, or no call entry point at all. The entry point itself is episode-controlled.

### Episode control of incoming character calls

For every incoming call event, episode data defines:
- Initiating character and caller identity/number.
- Trigger condition: scheduled story event, dialogue choice, player action, state/flag condition, or another episode event.
- Eligibility window and exact trigger timing, including delay or cancellation conditions.
- Whether the call is mandatory, optional, interruptive, or can be ignored.
- Ring presentation, ringtone/audio asset, caller portrait and displayed identity.
- What Accept and Decline do, including branching consequences and follow-up messages.
- Whether the call connects, its duration, voice assets/transcript, interruptions and ending behavior.
- Whether another call is blocked, queued, replaced or allowed while this call is active.

The UI must not invent incoming calls or trigger them merely because a chat opened. A call appears only after an authorized episode event.

### Episode control of player-initiated calls

For every callable contact/number, episode data defines:
- Whether the player can call this recipient at all, and the exact availability conditions.
- When the call action or dialer contact becomes visible, including story progression and temporary availability windows.
- Valid number/contact mapping and any restrictions on when the call can be placed.
- The response outcome and its timing. Supported outcomes include: unavailable/no answer, voicemail, brief scripted answer, connected scripted call, busy, rejected, interrupted, or a custom episode-defined result.
- Ring duration, answer delay, call duration, voice/audio assets, optional transcript and end-of-call behavior.
- Whether hang-up, decline, timeout or failed connection changes story state, creates a message, or has no consequence.
- Whether the same character responds differently on later attempts based on episode/player state.

A callable character is not automatically available. A call may be permitted only at a specific point in the story, only after a particular message, or only while a condition remains true. A denied or unavailable call must not silently fall back to another outcome.

### Character-to-character calls

Characters may call each other without the player being a participant or having the relevant chat open. The episode determines both participants, trigger, timing, visibility to the player, and any resulting story evidence/messages. Such events may be represented in the player's experience through later dialogue, call history or messages, but the UI must not imply the player witnessed a private call unless the episode explicitly reveals it.

### Call state and interruption rules

The shared call presentation must support explicit states such as scheduled, incoming, ringing, connecting, connected, scripted playback, busy, unavailable, voicemail, interrupted, declined, ended and failed. Only states required by the active episode need to be shown.

- State transitions come from episode events or confirmed call-system results, never guessed by a screen timer alone.
- Timers and delayed callbacks must be cancelled or invalidated when a call is declined, hung up, replaced, interrupted, or the relevant screen/session ends.
- A missing/invalid audio asset must not be represented as successful playback or a connected spoken exchange.
- The same reusable call renderer handles different characters and episodes. No character-specific call screens.
- The existing incoming/active call visual reference and outgoing/voicemail/scripted-answer layouts remain the presentation templates; episode data chooses which states are actually used.
- Call history, missed-call badges and notifications are shown only if the episode provides/enables them.

### Call UI acceptance cases

1. Calls excluded: no call tab, dialer entry, chat call button, badge or hidden tappable call route.
2. Incoming-call capability disabled: an incoming event for that character is rejected.
3. Incoming-call capability enabled but no trigger event: no call appears.
4. Valid incoming event: correct caller and configured incoming state appear at the configured story moment.
5. Player-call permission denied for a recipient: that recipient is not callable and direct invocation is rejected.
6. Player-call permission enabled but availability condition false: call action follows the episode's configured unavailable/hidden behavior; it must not invent a call outcome.
7. Player-call permission and conditions satisfied: the configured outgoing call begins.
8. No-answer, voicemail, scripted answer, busy and interrupted outcomes remain distinct.
9. Character-to-character call event can occur without opening a player conversation.
10. Decline, hang-up, replacement and screen teardown cancel pending timers/audio and stale transitions.
11. Missing audio never produces a false connected/playback success state.
12. Repeated calls can produce different outcomes when episode state says so.
13. No call is triggered merely by opening a chat, opening the dialer or sending a message unless an explicit episode event says so.



## Episode-authored premium message choices

Choice prompts are supplied by the active episode. Each option may be free or require a configured amount of the player's premium currency (diamonds/gems). The shared choice-sheet renderer presents the option text, price and availability without embedding episode-specific choice content.

### Choice option data

Each option should have a stable choice ID, display text, cost type (free or premium), currency identifier, price, availability conditions, and the episode-defined result/branch/event to execute after a successful selection. A free option has no currency deduction. A premium option must explicitly declare its price; missing or invalid price data must never silently turn it into a free option.

Example presentation:
- “I don't know” — Free.
- “I think you're doing too much” — Free.
- “Say nothing” — 10 diamonds.

The example text and price are illustrative only. The episode chooses the actual options, order, labels, costs, conditions and consequences. It may offer all-free choices, mixed free/premium choices, or no choice prompt at all.

### Purchase and selection rules

- The UI displays the premium currency icon and exact configured price beside the premium option.
- Selecting a premium option first checks current player balance and option eligibility. If balance is insufficient, show a clear insufficient-diamonds state and do not select the option or advance the story.
- If eligible, confirm the purchase where required by the UX, then request one atomic currency deduction and choice selection. Deduct only after the transaction is accepted; prevent double taps and duplicate deductions with a stable choice/transaction ID.
- If the transaction fails, is cancelled, or the option becomes ineligible, preserve the player's balance and remain on the choice prompt with a truthful error state.
- A successful premium choice records the selected choice ID and payment result, then executes only the outcome supplied by the episode.
- Hiding or disabling an option in the UI is not authorization. The selection action must revalidate episode permission, conditions, price and balance.
- Missing cost type defaults to free only for explicitly declared free options; malformed or missing option data is rejected rather than guessed. Missing premium price is invalid.
- The engine does not invent a paid branch or grant premium outcomes based solely on display state.

### UI acceptance cases

1. Free option displays without a price and selects without currency deduction.
2. Premium option displays its configured diamond price.
3. Sufficient balance allows one successful selection and exactly one deduction.
4. Insufficient balance prevents selection and story progression, with no deduction.
5. Double taps/retries cannot charge twice for one choice ID.
6. Cancelled or failed purchase leaves balance and story state unchanged.
7. Episode conditions can hide, disable or enable an option as configured.
8. Missing/invalid premium price is rejected and never treated as free.
9. Different episodes can use different free/premium options and outcomes through the same renderer.
