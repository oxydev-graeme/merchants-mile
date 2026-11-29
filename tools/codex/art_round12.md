Round 12 of the pixel art for this game. Rounds 1 to 11 (see art/ART_LOG.md) are live in the
Godot game. New in game v0.10: each town service now has its own building that you walk up to
(market stall, notice board, inn, tavern, plus a new smithy, stable, trading house and workshop
yard), and tools have tiers: a smith reforges iron axes and pickaxes into steel and sells swords.

Attached: town_services.png shows a town today. The gold tags name the buildings. Smithy,
Stable, Traders and Workshop are wearing borrowed house sprites, so the town looks the same
everywhere; smithy.png shows the Smithy tab with placeholder squares for the sword and steel axe.

docs/ART_SPEC.md has a new "Round 12" section; please re-read the spec, then, keeping your
palette and style, draw:

1. Sprites (transparent, bottom-centre anchored), exactly these sizes: art/sprites/smithy.png
   (40x40), stable.png (40x40), trading_house.png (32x32), workshop_hall.png (32x32). They stand
   beside your inn, tavern and houses round the square and must each read as their trade at 3x
   from across the square.
2. Icons (16x16, art/icons) and Pack sprites (32x32, art/items) for steel_axe, steel_pickaxe,
   sword, steel_sword and letter. The steel tools must read as the same tools as your iron axe
   and pickaxe, a clear tier above.
3. Update your verify script for the new files, regenerate art/contact_sheet.png and append a
   "Round 12" section to art/ART_LOG.md.

Same rules as before: only write inside art/ (scripts in art/_work/), true-resolution pixel
art, one palette, verify dimensions, look at your contact sheet and fix what reads badly.
Reply with a short summary.
