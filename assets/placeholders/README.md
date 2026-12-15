# NIGHTWIRE replaceable UI assets

The UI is deliberately built around stable asset IDs and a single Moonvale-derived visual language. Replace artwork files without rewriting screen layout or navigation.

## Asset contract

| Asset group | Registry / expected IDs | Used by |
|---|---|---|
| Title art | `title_background` | Title screen cinematic backdrop |
| Studio mark | `wae_studio_logo` | Splash and studio credit |
| Character avatars | `avatar_01` … `avatar_09` | Profile, chat and customization |
| Avatar frames | `frame_01` … `frame_06` | Profile customization |
| Profile backgrounds | `background_forest`, `background_lanterns`, `background_city`, `background_flowers`, `background_rain`, `background_blue_hour` | Profile customization |
| Shop illustrations | `shop_beginner`, `shop_best_offer`, `shop_gem_*` | Shop cards and offers |
| App icons | `app_phone`, `app_gallery`, `app_shop`, `app_notes`, `app_browser`, `app_mail`, `app_map`, `app_files` | Apps grid |
| UI sound | `ui_tap`, `ui_notification`, `ui_transition` | Interface feedback |

## Data and layout separation

- `scripts/ui/ui_catalog.gd` owns replaceable item IDs, display names, availability, ownership and prices.
- Screen scripts should refer to catalogue IDs, never depend on a specific image filename or character-specific story content.
- Placeholder art may be procedural until approved final files are supplied.
- Keep final assets under this directory or a clearly named subdirectory. Update the catalogue's asset reference only when the replacement path changes.
- Do not put Moonvale or Everbyte logos/names in shipped NIGHTWIRE assets. Their UI is a visual reference only; shipped branding is NIGHTWIRE / WAE STUDIO.

## Current status

Initial replaceable SVG artwork is now present:
- `title_background.svg` for the title screen.
- `wae_studio_logo.svg` for original WAE STUDIO splash branding.
- `profile_background.svg` for the profile backdrop.
- `avatar_placeholder.svg` and `frame_placeholder.svg` for customization previews.

These are deliberately generic temporary assets, not final character or story art. The asset paths are centralized in `scripts/ui/ui_catalog.gd`. Replace the files or update the registry paths when final art is ready. No final character, episode, shop or app artwork has been supplied yet.
