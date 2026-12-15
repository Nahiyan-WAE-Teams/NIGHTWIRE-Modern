# NIGHTWIRE UI Specification and Interaction Matrix

Status: Phase 1/2 working specification. This document describes the UI target; a screen is not complete until its layout, states and interactions are implemented and validated.

## Global visual system

- Reference canvas: 480 × 1066 logical pixels; responsive canvas scaling for Android aspect ratios.
- Horizontal content inset: approximately 4% of screen width.
- Card radius: 12–18 px; pill buttons; restrained soft shadows.
- Typography: system sans-serif for UI. NIGHTWIRE/WAE STUDIO identity must be original; Moonvale/Everbyte are visual references only and must not appear as game branding.
- Type scale: title 22, subtitle 12, body 13–14, small 11, timestamp 10, buttons 13–15 logical px.
- Palette: black #000000; navy #141A2A; chat #1B2233; card #1A2133; drawer #0F1424; white #FFFFFF; field #E9EAF0; muted #9AA0B0; pink #E85CC0; purple #7B4DD6; accent #FF2E63; gold #FFC93C; cream #F2E8D5; incoming #2A2F3E.
- Currency HUD on game screens: coin and gem symbols approximately 24 px, bold amount 13 px, clearly legible pill backgrounds. Values must eventually come from player state, not literals.
- Bottom navigation: Chat, Profile, Apps, Shop; 4 equal-width targets; icon approximately 28 px and label 11 px. Active item dark, inactive muted. Chat unread and Apps availability indicators are state-driven.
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

- [ ] All 11 screens implemented with original NIGHTWIRE/WAE STUDIO branding.
- [ ] Responsive layout checked at reference and alternate Android aspect ratios.
- [ ] Every navigation and back path works.
- [ ] Every visible action has a real action, a clearly disabled state, or a documented placeholder label.
- [ ] Empty/loading/error/offline and locked/owned states are designed where applicable.
- [ ] Drawer, toast, notification and choice-sheet overlays dismiss correctly.
- [ ] Scroll containers and text input work with Android touch/keyboard behavior.
- [ ] Temporary art is isolated and replaceable.
- [ ] No episode-specific story content is hardcoded into reusable UI components.
- [ ] UI-to-engine data/state mapping is produced before engine architecture implementation.


## Current implementation snapshot

The current branch contains a navigable UI implementation for all eleven specified screens, shared theme/components, a settings drawer, toast/push-notification/choice overlays, local profile preference persistence, and a replaceable asset catalogue. A headless navigation smoke test is included in CI alongside Godot parsing and startup validation.

This is still a UI prototype, not a release-complete game:
- Final character, episode, shop and app artwork has not been supplied.
- Store purchases, episode-backed calls/messages, account actions, cloud saves and platform sharing are intentionally not connected.
- Android device layout/touch validation is still required.
- Do not begin engine or episode-system implementation until the UI is reviewed and approved.
