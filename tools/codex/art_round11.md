Round 11 of the pixel art for this game. Rounds 1 to 10 (see art/ART_LOG.md) are live in the
Godot game. New in game v0.9: rare things to gather in the wild (herbs, glowcaps that only open
at night, crystal outcrops with gems), an apothecary workshop that turns herbs into medicine,
and places of interest scattered across the wilds (ruined towers, wayside shrines, wrecked
wagons, abandoned camps) that you search once for salvage or rest at.

Attached (all greybox where your art is missing):
- v9_herb.png: hills with herb patches (thin green sprigs, centre right) and two crystal
  outcrops (grey rock with blue sticks, top and bottom) among your rocks and pines.
- v9_ruin.png: a ruined tower as a grey box in a meadow. v9_wreck.png: a wrecked wagon as a
  brown box in the hills. These are the places of interest.
- v9_pack.png: the Pack with herbs, glowcaps and gems as plain squares beside your smoked fish.

docs/ART_SPEC.md has a new "Round 11" section; please re-read the spec, then, keeping your
palette and style, draw:

1. Object tiles (64x16 strips, four variants, transparent): art/tiles/herb_patch.png,
   herb_patch_bare.png, glowcap.png, glowcap_bare.png, gem_rock.png. Each bare strip must match
   its full twin's footprint variant for variant (same plant, picked). Glowcaps are drawn in
   daylight; the engine adds a cyan glow at night.
2. Icons (16x16) and Pack sprites (32x32) for herbs, glowcap and gems (art/icons, art/items).
   Icons also show at 0.75x as pickups on the ground.
3. Sprites (transparent, bottom-centre anchored): apothecary (18x18, beside your forge,
   brewery and smokehouse), ruin (28x36), shrine (16x24), wreck and wreck_searched (28x18),
   abandoned_camp and abandoned_camp_searched (24x18). The places must read as landmarks from a
   distance at 3x, at the same scale as your houses and tent. The searched variants share the
   silhouette with the cargo or bedroll gone.
4. Update your verify script for the new files, regenerate art/contact_sheet.png and append a
   "Round 11" section to art/ART_LOG.md.

Same rules as before: only write inside art/ (scripts in art/_work/), true-resolution pixel
art, one palette, verify dimensions, look at your contact sheet and fix what reads badly.
Reply with a short summary.
