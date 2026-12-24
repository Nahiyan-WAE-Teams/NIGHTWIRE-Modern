# NIGHTWIRE

A cinematic interactive mystery game by **WAE STUDIO (We Are Everything)**.

## Current development state

NIGHTWIRE is being built in Godot 4.3 with GDScript. The active development branch is `engine-development`; the protected main branch is not the working branch.

The current build contains:

- A responsive 480 × 1066 portrait UI shell and navigation for the main game screens.
- A reusable, data-driven episode runtime with validated episode activation.
- Persistent player identity, preferences, profile, currencies, inventory, and episode-scoped progress.
- Branching choices, conditions, declarative effects, scheduled events, and save recovery.
- Episode-controlled calls, typing indicators, file transfers, feature visibility, and messenger conversations.
- Episode-authored character/group mutations and a permission-scoped hacker NPC system.
- A bundled Signal Zero episode package and headless smoke coverage for the UI, engine, world, and hacker systems.

These systems are under active development. Passing smoke tests confirms the covered paths, not that the complete game is finished or ready for release.

## Episode delivery

Episodes are data-only JSON packages. The client validates schema, IDs, references, media paths, and package checksums before installation. Installed packages are cached locally so an installed episode can be played offline.

The client includes an HTTPS release-service adapter, but the production backend endpoint and private episode-repository credentials are not configured. Private GitHub credentials must remain server-side and must never be embedded in the game.

There is no in-game manual “Add Episode” feature. New compatible episodes are intended to become available through the release service.

## Validation and Android builds

- GitHub Actions CI runs project parsing, startup checks, UI navigation tests, engine runtime tests, and world/hacker tests.
- APK/AAB export is **manual-only** through the Android Preview workflow. Pushes and pull requests must not trigger Android exports.
- Android packaging is for device testing, not a release declaration. Release packaging follows completion and device validation of the full game.

To request a preview APK, open **Actions → Android Preview → Run workflow** on `engine-development`.

## Remaining work

1. Finish and integrate the complete playable UI and game systems.
2. Complete the first episode's playable story flow, content, media, and ending paths.
3. Resolve remaining runtime, save, accessibility, and Android-device issues through testing.
4. Configure and verify the production episode release backend.
5. Perform a manual Android build and test it on physical devices.
6. Harden the project for release only after the full game is complete.

## Open in Godot

1. Import this repository's `project.godot` in Godot 4.3 or a compatible Godot 4 release.
2. Run the project using the configured main scene.

The repository is a clean rebuild and does not inherit code from `NIGHTWIRE-experimental-`.
