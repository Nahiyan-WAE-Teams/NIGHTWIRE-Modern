# NIGHTWIRE Implementation Order

This roadmap is binding for NIGHTWIRE-Modern. The UI is designed and validated before the reusable engine architecture is finalized.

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

Only after the UI is sufficiently complete, create a component/system matrix. For every UI component, identify:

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

This matrix becomes the source for engine module boundaries and episode schemas.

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

The engine design phase cannot be considered ready until:
- All required screens and meaningful states have been implemented and validated.
- UI-to-engine mapping is complete.
- Data contracts cover the actual interface requirements.
- Reusable systems are defined without episode-specific coupling.
- The private episode release path and security model are specified.

The order is intentional: UI first, requirements mapping second, engine third, episode delivery fourth, release packaging last.
