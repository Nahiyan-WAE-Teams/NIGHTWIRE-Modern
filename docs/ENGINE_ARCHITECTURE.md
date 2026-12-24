# NIGHTWIRE Engine and Episode Delivery Architecture

Status: binding architecture requirements for NIGHTWIRE-Modern.

## Core principle

NIGHTWIRE is a reusable presentation/runtime engine. Episodes are independently authored, versioned content packages. New episode releases must not require hardcoding new characters, conversations, events, or screens into the engine.

The current UI prototype is not yet this architecture. This document defines the target architecture that subsequent implementation must follow.

## 1. Separation of responsibilities

### Game client: NIGHTWIRE Core

The installed Godot application owns reusable systems:

- UI shell, navigation, themes, reusable screen components and accessibility/layout behavior.
- Messenger/chat renderer, message bubbles, timestamps, typing indicators and choice sheets.
- Character/profile renderer and relationship-state presentation.
- Calls, video/media playback and audio presentation.
- Notifications, timed events and event sequencing.
- Branching dialogue and choice evaluation.
- Evidence/investigation interfaces and unlock presentation.
- Save/load, player progress, inventory/currency presentation and episode state.
- Episode catalogue, update checking, package download, validation, local cache and activation.
- Compatibility checks for episode schema and required engine capabilities.

The engine must not contain episode-specific story content as hardcoded logic. It interprets content through stable, reusable renderers and systems.

### Episode content

Episode packages contain data and media, not executable scripts. They may define:

- Episode metadata, release state and version.
- Characters, profile fields, avatars and relationship data.
- Conversations, messages, dialogue branches and choices.
- Calls, video references, audio, images and other media.
- Events, notifications, triggers, conditions and unlock requirements.
- Evidence items, clues and investigation content.
- Localization strings and presentation metadata.

Episode data must use stable IDs and explicit references. Avoid relying on array order as identity.

## 2. Private GitHub episode repository and release flow

The user-owned private GitHub repository is the source of truth for episode content. It is separate from the public or distributable NIGHTWIRE game repository.

Expected release flow:

1. Episode authoring changes are pushed to the private episode repository.
2. A backend service with server-side repository credentials reads the repository's release manifest and package files.
3. The backend exposes only published/released episode metadata and approved package downloads through an authenticated/controlled API.
4. NIGHTWIRE checks the backend for available episode updates.
5. The game downloads newly released packages, validates manifest/schema/version/checksums, and stores them in its local cache.
6. The engine activates compatible packages and makes new episodes available without an APK update.
7. Player progress and installed episode data remain available offline after download.

The game must automatically discover newly released episodes. Do not add an in-game manual "Add Episode" feature.

### Security requirements

- Never embed a GitHub personal access token, private key, or private repository credential in the APK, Godot project, client config, or downloadable episode files.
- Only the backend may access the private GitHub repository.
- Keep backend credentials in server-side environment secrets or a proper secret manager.
- The backend must not expose private repository browsing or arbitrary file access. It should serve only validated, released episode packages.
- Validate package IDs, paths, checksums, schema versions, sizes and media references before installation.
- Treat downloaded episode content as untrusted data. Do not execute scripts supplied by an episode package.

## 3. Manifest and package contract

Use a versioned manifest. Illustrative shape:

```json
{
  "manifest_version": 1,
  "engine_compatibility": {
    "minimum": "1.0.0",
    "maximum_tested": "1.x"
  },
  "episodes": [
    {
      "id": "episode_001",
      "version": "1.0.0",
      "title": "Episode 1",
      "released": true,
      "schema_version": 1,
      "package": "episodes/episode_001/",
      "checksum": "sha256:...",
      "minimum_engine_version": "1.0.0"
    }
  ]
}
```

This is a contract example, not a deployed backend/API implementation. Exact fields and endpoint formats should be formalized before shipping.

Each episode package should have its own metadata file and organized data/media directories. Use schema migrations or explicit compatibility rejection when formats change. Never silently reinterpret an unsupported schema.

## 4. Runtime architecture

Recommended module boundaries:

- `core/`: application lifecycle, service registry, signals/events, configuration.
- `ui/`: reusable screens, components, theme, navigation and responsive layout.
- `systems/messenger/`: chat rendering and message state.
- `systems/characters/`: profiles and relationship presentation.
- `systems/dialogue/`: branching dialogue and choices.
- `systems/media/`: image, audio and video handling.
- `systems/events/`: triggers, notifications and event scheduling.
- `systems/evidence/`: evidence and investigation presentation.
- `systems/progression/`: saves, unlocks and episode progression.
- `systems/episodes/`: manifest parsing, compatibility, download, validation, cache and activation.
- `data/schemas/`: versioned data contracts and validators.

These are logical boundaries; they may be implemented as Godot scenes, scripts, resources or services as appropriate. Keep dependencies one-directional: reusable systems consume episode data through defined interfaces, while episode packages do not depend on internal UI implementation.

## 5. Dynamic content rules

- Every entity and event has a stable unique ID.
- Screens render from data models rather than episode-specific hardcoded labels.
- Unknown optional fields are safely ignored; missing required fields produce clear validation errors.
- Conditions and effects use a constrained, documented data format. No arbitrary episode-provided code execution.
- Media paths are package-relative and validated.
- Player choices and progress are saved independently from package files.
- Episode updates must not overwrite player save data.
- Package installation should be atomic: validate first, then activate.
- Keep a local package cache and last-known-good installed version so temporary network failure does not break already installed episodes.

## 6. Release and build policy

- GitHub Actions may run linting, parsing, schema checks, unit tests and project validation during development.
- Do not run Android APK/AAB exports until the full game is complete and the owner explicitly authorizes release packaging.
- Episode content releases should flow through the backend and private repository, not through a new APK, whenever they remain compatible with the installed engine.
- Engine/API changes that require a new client build must be versioned and documented.

## 7. Acceptance criteria

The architecture is not complete until:

1. A new episode can be added to the private repository using the agreed schema without editing core engine scripts.
2. Publishing its manifest entry as released makes it discoverable by the game through the backend.
3. The game downloads, validates, caches and activates the package.
4. Characters, profiles, chats, choices, media, calls and events are rendered by reusable systems.
5. The game never contains private GitHub credentials.
6. A previously installed episode remains playable offline.
7. Episode updates do not corrupt existing player saves.
8. Unsupported schema or engine versions fail safely with a useful message.
9. The client has no manual "Add Episode" control.
10. Automated CI validates the project and content contracts without exporting APK/AAB files.


## 8. Episode-driven world and NPC control

The episode is authoritative for the fictional social world. It defines the initial character and group catalogue, which mutations are permitted, which actor may perform each mutation, and the conditions/events that cause changes. The engine supplies generic operations; it must not hardcode story-specific characters or group behaviour.

Supported world actions:
- `character.create`, `character.update`, `character.remove`
- `group.create`, `group.update`, `group.add_member`, `group.remove_member`, `group.delete`

World changes are stored in episode-scoped save state as overlays, never written back into the downloaded episode package. Removed characters and deleted groups are retained as tombstones so save restoration and story history remain deterministic. Group membership references must resolve to an active character or the player.

Episode packages may define `world_management` rules for character operations, group operations and player permissions. A missing permission is denied. All mutations pass through the world director, regardless of whether they originate from a story event, an NPC action or a player command.

## 9. Hacker NPC capability model

A hacker is an ordinary episode character with an optional `npc_profiles` entry whose role is `hacker`. The profile can define a hidden contact conversation, an ability map and explicit data-access scope. The reusable engine exposes capabilities; the episode grants or denies each capability and determines the allowed conversations, characters, event triggers, message recovery and delivery destination.

The supported capability vocabulary includes:
- Character and group management.
- Conversation access, message replay, live monitoring, conversation search and message recovery.
- Contact intelligence, evidence discovery, file intelligence and identity investigation.
- Threat alerts, mission guidance and emergency intervention.

A capability flag alone never grants unrestricted access. Conversation and character scope must also permit the requested target. Deleted-message recovery additionally requires the message-recovery ability and the episode's deleted-message access flag. Live monitoring requires the separate live-monitoring ability. Revealed information is surfaced through the episode-defined hacker conversation and a runtime signal for the UI.

Hacker powers operate only on fictional episode data stored in NIGHTWIRE. They do not access real device messages, accounts, networks or external systems. Episodes contain declarative action data only; no scripts or executable payloads are accepted.

The world director persists character/group overlays and the hacker's revealed-intelligence history with the active episode's player progress. New episode data can therefore define a different hacker, a different ability set, or no hacker at all without changing engine code.
