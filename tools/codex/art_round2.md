Round 2 of the pixel art for this game. Your round-1 work (see art/ART_LOG.md) is now running
in the actual Godot game, and it looks great. Two in-game screenshots are attached (one by day
in a town, one at night on the road, where the engine darkens the scene and adds lantern light).

docs/ART_SPEC.md has been updated. Please re-read it, then make these changes, keeping your
existing palette and style:

1. OBJECT LAYER. The engine now draws tall_grass, flowers, tree, rock and cactus on a separate
   layer ON TOP of the ground. Redraw those five tile strips with TRANSPARENT backgrounds (just
   the object, plus at most a small shadow). Right now each tree carries its own square of
   forest floor, which shows up as dark squares when trees grow in grassland (see the night
   screenshot).
2. TOWN FLOOR. town_floor reads as a stone wall in game (big blue-grey bricks, dark mortar).
   Redraw it as light, warm, low-contrast cobbled paving that clearly reads as floor and
   tiles seamlessly.
3. BUILDINGS ARE BIGGER NOW. Redraw at the new sizes: market_stall 32x24, house 32x32,
   inn 48x40, lamp_post 6x18. New: notice_board 16x20, well 16x16. The player is 12x16, so
   buildings should feel properly person-sized.
4. Update your verify script for the new contract, then regenerate art/contact_sheet.png and
   append a "Round 2" section to art/ART_LOG.md.

Same rules as before: only write inside art/ (scripts in art/_work/), true-resolution pixel
art, one palette, verify dimensions, look at your contact sheet and fix what reads badly.
Reply with a short summary.
