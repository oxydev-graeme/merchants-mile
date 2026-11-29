Round 9 of the pixel art for this game. Rounds 1 to 8 (see art/ART_LOG.md) are live in the
Godot game. New this round: berry bushes that grow wild in meadows and forests. Walking up
and pressing Space picks the berries, which pop out onto the ground and fly into your pack;
the bush then shows bare for a few days before it fruits again. The attached screenshot shows
the two bushes as grey-box placeholders (the round green blobs with pink dots, top right) next
to your trees, rocks, tall grass and flowers, plus a pile of grain pickups beside the player.

docs/ART_SPEC.md has a new "Round 9: foraging" section; please re-read the spec, then, keeping
your palette and style, draw:

1. art/tiles/berry_bush.png and art/tiles/berry_bush_bare.png: object tiles, 64x16 (four 16x16
   variants each), transparent background. The bare variants must match the fruiting ones
   shape for shape (same bush, berries gone), so a picked bush reads as the same plant.
   They sit next to your `tree`, `tall_grass` and `flowers` tiles; make them clearly a low
   bush, not a small tree.
2. art/icons/berries.png (16x16) and art/items/berries.png (32x32), matching the other icons
   and item sprites. The icon is also shown at 0.75x as a pickup lying on the ground, so it
   has to read small.
3. Update your verify script for the new files, regenerate art/contact_sheet.png and append a
   "Round 9" section to art/ART_LOG.md.

Same rules as before: only write inside art/ (scripts in art/_work/), true-resolution pixel
art, one palette, verify dimensions, look at your contact sheet and fix what reads badly.
Reply with a short summary.
