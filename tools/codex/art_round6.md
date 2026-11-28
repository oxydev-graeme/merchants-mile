Round 6 of the pixel art for this game. Rounds 1 to 5 (see art/ART_LOG.md) are live in the
Godot game. The game is getting an inventory window (the "Pack") that shows each carried good in a
32x32 slot area on a dark slot colour (#2a303c), at 2x. Until your sprites land it shows the
16x16 icons blown up to 2x as a stand-in.

docs/ART_SPEC.md has a new "Item sprites" section; please re-read it, then, keeping your
palette and style:

1. Draw art/items/<good_id>.png at 32x32 for every good in data/goods.json: grain, fish, ale,
   wool, cloth, timber, stone, iron_ore, tools, salt, spices, wine, pelts, torch, medicine,
   parcel (16 files). Same subject and colour identity as the matching 16x16 icon in
   art/icons/ so the two read as the same item, but use the extra resolution for material and
   detail: grain as a tied sheaf or sack with ears showing, fish with scales and a gill line,
   ale as a frothing tankard or small cask, wool as a fleece bundle, cloth as a folded bolt,
   timber as stacked logs with end grain, stone as cut blocks, iron ore as a rusty chunk with
   metallic flecks, tools as a hammer and tongs, salt as a sack or block with crystals, spices
   as small pouches or a jar in warm colours, wine as a bottle with a wax seal, pelts as a
   folded hide with fur edge, torch as a pitch torch (unlit), medicine as a stoppered vial with
   a herb, parcel as a string-tied paper package with a wax seal.
2. Every sprite: transparent background, dark 1px outline (it sits on a dark slot,
   #2a303c), light from the top-left, fill most of the frame with a pixel or two of margin,
   no glow, no text.
3. Make them a set: consistent outline weight, shading style and visual weight, so a full
   grid of them looks even.
4. Update your verify script (art/items/*.png must be 32x32 RGBA), regenerate
   art/contact_sheet.png (show the items as a grid at 4x on the slot colour #2a303c, next to
   their 16x16 icons) and append a "Round 6" section to art/ART_LOG.md.

Same rules as before: only write inside art/ (scripts in art/_work/), true-resolution pixel
art, one palette, verify dimensions, look at your contact sheet and fix what reads badly.
Reply with a short summary.
