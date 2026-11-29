Round 10 of the pixel art for this game. Rounds 1 to 9 (see art/ART_LOG.md) are live in the
Godot game. New since round 9 (game v0.8): workshops you build at a camp that make goods while
you're away, a new good (smoked fish) made by the smokehouse, and traders you can hire who walk
the roads for you. All of these are grey boxes or borrowed art right now.

Attached:
- r10_camp.png: a camp in the forest with two workshops as grey-box squares (the dark one is the
  forge, the brown one the brewery) beside your campfire, trees and the player.
- r10_pack.png: the Pack with smoked fish as a plain brown square (second slot) next to your
  fish, tools and berries sprites.

docs/ART_SPEC.md has a "Round 10: workshops" section; please re-read the spec, then, keeping
your palette and style, draw:

1. art/sprites/forge.png (20x18), loom.png (18x16), brewery.png (20x18), smokehouse.png (18x18):
   player-built workshops, transparent background, bottom-centre anchored, at the same scale as
   your tent, campfire and chest (they stand next to them in a camp). Each must say what it
   makes at a glance: forge = stone hearth, chimney, anvil, red glow; loom = wooden loom with
   half-woven cloth under a lean-to; brewery = shed with barrels and a copper kettle on a fire;
   smokehouse = blackened plank hut with smoke wisps.
2. art/icons/smoked_fish.png (16x16) and art/items/smoked_fish.png (32x32): two or three
   golden-brown smoked fish tied by the tails with twine. It must read apart from your raw
   `fish` (blue-grey) at a glance. The icon is also shown at 0.75x as a pickup on the ground.
3. art/sprites/hired_trader.png (12x16) and art/sprites/hired_trader_walk.png (36x64, 3 columns x
   4 rows: down, left, right, up, like the pedlar's sheet): a trader the player hired. Blue tabard
   or hood (the map shows them as blue dots), sturdy pack frame, walking staff. Must read apart
   from your pedlar (wide hat, huge pack hung with pots) at a glance.
4. Update your verify script for the new files, regenerate art/contact_sheet.png and append a
   "Round 10" section to art/ART_LOG.md.

Same rules as before: only write inside art/ (scripts in art/_work/), true-resolution pixel
art, one palette, verify dimensions, look at your contact sheet and fix what reads badly.
Reply with a short summary.
