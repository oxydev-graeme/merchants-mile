Round 3 of the pixel art for this game. Rounds 1 and 2 (see art/ART_LOG.md) are live in the
Godot game and look great. Two screenshots are attached: the new Stable tab in a town, and the
player with a pack mule following behind (currently a brown placeholder square, which is what
you're replacing).

The game now has pack animals and carts that you buy in towns; one follows the player around.
docs/ART_SPEC.md has been updated. Please re-read it, then add, keeping your palette and style:

1. Static sprites (transparent background, bottom-centre anchored, true resolution):
   art/sprites/pack_mule.png 14x12, art/sprites/camel.png 16x16,
   art/sprites/hand_cart.png 14x10, art/sprites/ox_wagon.png 22x16.
   Descriptions are in ART_SPEC.md. No riders, no one pulling the hand cart. They must read
   next to the 12x16 player (a mule is about the player's height at the shoulder).
2. Walk sheets for all four: art/sprites/<id>_walk.png, 3 columns x 4 rows (down, left,
   right, up), each frame the static sprite's size. Same layout as your mob sheets.
3. Update your verify script for these, regenerate art/contact_sheet.png and append a
   "Round 3" section to art/ART_LOG.md.

Same rules as before: only write inside art/ (scripts in art/_work/), true-resolution pixel
art, one palette, verify dimensions, look at your contact sheet and fix what reads badly.
Reply with a short summary.
