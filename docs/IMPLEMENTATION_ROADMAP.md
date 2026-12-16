# NIGHTWIRE Implementation Order

This roadmap is binding for NIGHTWIRE-Modern. The UI is designed and validated before the reusable engine architecture is finalized. The headless UI acceptance gate passed on 16 December 2026; physical device QA is deferred to the first complete Android build.

## Guiding decision

Do not design the dynamic engine from assumptions or build episode infrastructure ahead of the interfaces it must power. First establish the complete UI and its behavior. Then map each visible component and interaction to its data, state, and system requirements.

The UI prototype is not the finished game. It is the executable design specification for the engine.

## Phase 1: UI design completion

Complete the visual and interaction specification for every required screen:

1. Splash and title.
2. Analytics consent.
3. Messenger home.
4. Settings drawer.
5. Profile.
6. Profile customization: Bio, Avatar, Frame and Background.
7. Apps.
8. Call dialer.
9. Shop.
10. Chat.
11. Shared navigation, currency HUD, notifications, dialogs, loading, empty, error and offline states.
12. Universal file attachment cards and episode-conditional transfer controls across direct, secret and group chats.
13. Episode-controlled typing indicators with separate capability and active-event state, including delayed, interrupted and participant-specific group behavior.
14. Fully episode-authored call behavior in both directions, including per-character permissions, story triggers, availability windows, response outcomes, interruptions and character-to-character calls.
15. Episode-authored free and premium message choices, including diamond prices, eligibility, insufficient-balance handling, atomic deduction and branch outcomes.

For each screen, define:
- Layout, dimensions, typography, colors, spacing and responsive behavior.
- Default, loading, empty, populated, locked, unavailable and error states where applicable.
- Navigation entry/exit and back behavior.
- Every button, tap target, gesture and expected result.
- Animation timing and transitions.
- Which content is temporary placeholder art and which is final branding.

Do not mark a screen complete merely because it renders. Its specified interactions and relevant states must work.

## Phase 2: UI implementation and validation

Implement the screens in Godot using reusable visual components and temporary assets. Validate layout at the reference resolution and additional Android aspect ratios. Test navigation, overlays, scrolling, input, touch targets, transitions and screen state behavior.

Keep UI components separate from story content. Avoid introducing episode-specific logic into screen scripts. Typing indicators must be driven by explicit episode configuration and events, not automatic UI timers or assumptions. Call entry points, call initiation, recipient availability, triggers, timing and outcomes must likewise be episode-authored; the UI must never invent a call.

## Phase 3: UI-to-engine requirements mapping

Completed for the accepted UI contract in `docs/UI_ENGINE_MAPPING.md`. Keep this matrix synchronized when a confirmed UI defect requires a contract change. Only after the UI is sufficiently complete, create a component/system matrix. For every UI component, identify:

- Data source: static engine configuration, player save, episode package, or backend service.
- State owner and persistence requirements.
- Required data schema and stable IDs.
- Actions, events and validation rules.
- Offline behavior and failure states.
- Whether the component is shared across all episodes or is episode-configurable.

Examples:
- Messenger list: conversation records, unread state, participants and latest-message preview.
- Chat: message timeline, message types, timestamps, episode-controlled typing capability and active typing events, choices, branching outcomes, attachment metadata and conditional file-transfer permissions.
- Typing indicator: capability defaults to disabled; an active episode event is also required. Player messages must not automatically trigger character typing. Direct, secret and group chats share one participant-aware renderer.
- Profile: player profile data, achievements, notifications and relationship presentation.
- Avatar/frame/background grids: catalog definitions, ownership, unlock conditions and asset references.
- Shop: remotely configured offers, currency presentation, purchase state and restore behavior.
- Apps: app availability, unlock conditions, progress and navigation destinations.
- Call system: separate incoming/outgoing/character-to-character capabilities; per-recipient permission and availability; episode-authored triggers and timing; distinct outcomes; audio/transcript assets; interruption/cancellation; call history/notifications only when configured.

This matrix becomes the source for engine module boundaries and episode schemas. The mapping is now the binding source for Phase 4.

## Phase 4: Reusable dynamic engine

Implement the engine against the validated UI requirements. Use data-driven reusable renderers and services. Keep UI presentation separate from episode content, player state and backend transport.

No per-episode hardcoded screens or character-specific UI scripts. New episode data should be rendered by existing systems wherever the feature type is already supported.

## Phase 5: Private episode release pipeline

Connect the user's private GitHub episode repository through a secure backend. The backend alone holds repository credentials. The client discovers published releases through a controlled manifest/API, downloads packages, validates versions and checksums, caches them, and activates compatible content.

No private GitHub token in the APK. No arbitrary executable scripts in episode packages. No manual in-game episode import control. Previously installed content must remain playable offline.

## Phase 6: Integration and release verification

Test at least two distinct episode packages through the same engine to prove reuse. Verify save persistence, package updates, offline access, schema compatibility, media handling, and safe failure paths.

Only after all game systems and tests are complete may Android packaging be considered. GitHub CI during earlier phases is limited to project parsing, linting, schema validation and tests. Do not export APK/AAB before the owner explicitly authorizes the completed-game release build.

## Completion gate

The UI implementation and headless acceptance are complete. The UI-to-engine mapping and data contracts are frozen in `docs/UI_ENGINE_MAPPING.md` and `docs/UI_ENGINE_CONTRACT.md`. Phase 4 may proceed. Physical-device visual/touch QA is deferred until the first complete Android build, which remains the final release milestone. The private episode repository and backend endpoint are not yet named; implement the client adapter as configurable and do not invent those values.

The order remains: UI first, requirements mapping second, engine third, episode delivery fourth, release packaging last.


## Current UI implementation checkpoint — 16 December 2026

The following prototype capabilities are now present in the shared UI code:

- Attachment cards resolve an episode file ID through the configured file catalogue and transfer event. Directional permissions, condition state, player visibility, participant IDs and transfer status are checked before rendering.
- The composer exposes a player file picker only when an eligible `player_select` event exists for the active conversation and the episode permits that transfer direction. Selection creates a visible pending request state only; it does not claim that a transfer runtime has completed delivery.
- Image, video, audio, document, archive and unknown-file presentation categories are supported. Missing assets display an explicit unavailable state.
- Typing is participant- and conversation-aware. Capability defaults to denied, active events are explicit, delayed events can be cancelled, and multiple group participants can type independently.
- Incoming and outgoing call entry points enforce separate directional capabilities. Chat call actions and the dialer resolve configured, condition-satisfied episode contacts. Character-to-character call activity is surfaced only when explicitly visible to the player.
- Headless smoke tests cover the first attachment, typing and call permission paths.

This checkpoint is not a phase-completion declaration. Remaining acceptance work includes CI verification of the latest combined changes, deeper failure/interruption tests, premium-choice transaction UX, sample-data isolation, and physical Android visual/touch validation. Phase 3 must not begin until Phase 2 is reviewed and accepted.
