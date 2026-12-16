# NIGHTWIRE

A fresh Godot 4 project by **WAE STUDIO (We Are Everything)**.

## Project status

This repository is the clean rebuild. It does not inherit code from `NIGHTWIRE-experimental-`.

### Current foundation
- Godot 4 project configuration targeting a 480 × 1066 reference canvas.
- Programmatic UI shell with responsive canvas-item scaling.
- Initial navigation and screen scaffolds: Messenger, Chat, Profile, Customize, Apps, Call, Shop, Settings, Consent, Title, and Splash.
- Shared dark visual palette, reusable cards/buttons, currency HUD, and toast notifications.

## Open in Godot

1. Install Godot 4.3 or a compatible Godot 4 release.
2. Import this repository's `project.godot`.
3. Run the project.

## Build roadmap
- Episode progress, map state, reward claims, and delayed events persist independently per episode.
- Calls and file transfers use episode-authored permissions, lifecycle states, and event triggers.
- The GDScript episode runtime foundation is under automated validation; Android APK/AAB export remains deferred until full engine integration.

1. Complete visual pass for all screens and responsive layouts.
2. Add story/runtime architecture, dialogue data, save/load, and profile persistence.
3. Integrate approved WAE STUDIO logo, game icon, loading artwork, and audio assets.
4. Configure Android export and CI APK generation.
5. Test on physical Android devices.

## Important

The current UI is a foundation prototype. Store purchases, cloud services, story progression, and persistent save data are not wired yet.
