Round 8 of the pixel art for this game. Rounds 1 to 7 (see art/ART_LOG.md) are live in the
Godot game. There is one new good: the axe, used to chop trees down for timber (the same way
the pickaxe breaks rocks). It has no art yet. The attached screenshot is the Pack window with
an axe in it: the axe slot shows a plain colour swatch (the placeholder) next to your pickaxe
and timber sprites.

docs/ART_SPEC.md describes it (search for "axe"); please re-read the spec, then, keeping your
palette and style, draw:

1. art/icons/axe.png (16x16) and art/items/axe.png (32x32): a woodsman's felling axe, a broad
   iron head on a long wooden haft. It must read as clearly different from the pickaxe at a
   glance (one broad blade on one side, not a pointed pick), and match the outline weight,
   shading and lighting of the other icons and item sprites, especially pickaxe and tools.
2. Update your verify script for the new files, regenerate art/contact_sheet.png and append a
   "Round 8" section to art/ART_LOG.md.

Same rules as before: only write inside art/ (scripts in art/_work/), true-resolution pixel
art, one palette, transparent background, verify dimensions, look at your contact sheet and
fix what reads badly. Reply with a short summary.
