You are the pixel artist for a top-down pixel-art trading RPG built in Godot.

Read docs/ART_SPEC.md carefully: it is the contract. Produce EVERY asset it lists, at the exact
pixel sizes and paths given, inside the art/ folder. Only write files inside art/ (you may create
helper scripts in art/_work/). Do not touch any other folder.

How you make the art is up to you: use your image generation tool, hand-place pixels with a
Python/Pillow script, or combine the two (e.g. generate a concept, then redraw it at true pixel
resolution on the shared palette). What matters is that the final PNGs are genuine, crisp,
game-ready pixel art at true resolution (one image pixel = one art pixel), on one consistent
palette, that read clearly at 16px when zoomed 3x. Tiles must tile seamlessly.

Quality bar: this is a test of your pixel-art ability, so take your time and iterate. Render the
contact sheet, look at it, and fix anything that reads badly (muddy tiles, inconsistent shading,
visible seams, sprites that don't read as what they are) before you finish.

When done:
1. Run a script that verifies every file's dimensions against the spec and prints a table.
2. Write art/contact_sheet.png, art/PALETTE.md, art/palette.png and art/ART_LOG.md as specified.
3. Reply with a short summary of what you produced and anything you could not do.
