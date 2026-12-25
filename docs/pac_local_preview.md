# Auto Chess eight-move frame trial (local only)

Source: keldaanCommunity/pokemonAutoChess @ e4d1e3f76e4e2a6c21e9a7cbb128cf23ec21b828.
All 261 PNG frames retain exact bytes and original order. Source provenance, SHA-256,
dimensions and 20 FPS configuration are in assets/art/pac_preview/manifest.json.
The upstream source-code GPL-3.0 license is not proof that every sprite is licensed
for redistribution. This experiment is for local evaluation; **do not publish/export
or push these third-party frames before confirming their redistribution rights**.

Eight original sequences are rendered through a separate nearest-filter overlay to
avoid changing earlier approved effects. Ingrain and Reflect follow actual status
and screen lifetimes; Hex, Acid Spray and Rock Tomb use actual projectile position
and landed-hit settlement; Hypnosis follows successful sleep; Nasty Plot follows
actual special-attack stage change; Ice Spinner follows actual soft-lock contact.
Every frame is visible on the original 20 FPS timeline in the recorded trial.
The visual code does not grant damage, stats or duration.

Mechanics regression: Ingrain heals 1/16 max HP every 600 battle ticks; major
status doubles Hex power; Acid Spray lowers special defense by two; Ice Spinner
clears terrain on successful hit; Reflect active for 3000 ticks (50 s), with native
Light Clay rules. Existing Hypnosis accuracy, Rock Tomb speed decrease and Nasty
Plot special-attack increase remain native.

No external sound/music resources have been imported. The inspection GIF is silent.

## Second batch, approved local trial continuation
Source pinned to same commit; assets/art/pac_preview/batch2_manifest.json
lists 133 additional original PNGs: Inferno 11 at 16 FPS, Ancient Power 21,
Night Shade 34, Heavy Slam 12, Sand Tomb 14, Feather Dance seven independent
feather sprites, Bulk Up 9, Tailwind 25. All registered non-Inferno temporal
sequences use 20 FPS; no new source music/audio. The original PNG pixels,
per-frame size, alpha and ordering are retained.

Mechanisms use actual gameplay: Inferno true burn upon hit; Ancient Power
native five-stat 10% boost; Night Shade fixed caster-level loss; Heavy Slam
remote tracking rush retaining weight damage; Sand Tomb true noncontact
ranged binding; Feather Dance actual attack −2; Bulk Up actual attack/defense
+1; Tailwind doubles the team's Speed for 40 seconds across switching, not
a permanent stat stage. Sand cloud maintained only for an actual Sand Tomb
bind; Feather Dance draws the seven separate original sprites as drifting
feathers; white Tailwind stream sprites orient to the actual battlefield
direction. The previous eight implements remain verified.

The legacy orange bind-position spinner is suppressed specifically while the
real Sand Tomb source animation owns the binding. Older trap art keeps its existing logic.
