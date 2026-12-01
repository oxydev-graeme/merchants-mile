# HD art round 8: Trade icons, Pack items, ground pickups

Merchant's Mile just had a full HD redraw (HD runs 1 to 4: `art/hd/`, 24 px per 16 px world tile,
48-colour palette in `art/hd/PALETTE.md`). Now we're adding the small things that make it feel
premium and alive: randomised ground details, town life, ambient creatures. Four Codex runs work in
parallel; you are run 8 and own only the files listed below. The engine code that uses these files
is being written at the same time from the contract in this brief, so follow names, sizes and
layouts exactly.

## Read first
- `docs/ART_SPEC.md` (sections "HD art" and "Style") and `art/hd/ART_LOG.md` (how runs 1-4 worked).
- The HD art itself in `art/hd/` (tiles, sprites, contact sheets `art/hd/contact_sheet_run1-4.png`):
  your work must sit in the same world, same light, same palette, same outline and shading rules.
- Attached screenshots show the game now.

## Style (shared)
- Top-down 3/4 view, light from the top-left, daylight colours (the engine does night).
- Palette: only the 48 colours in `art/hd/PALETTE.md`. Fully transparent or fully opaque pixels,
  except where a section below says otherwise.
- Hand-pixelled: clusters, not noise. 3-5 step hue-shifted ramps, selective outlines. Readable at
  game scale (one HD pixel is 2-3 screen pixels).
- Sizes: every width and height a multiple of 3 (the engine divides by 1.5). Use the sizes given.

## Process
1. Scratch scripts in `art/hd/_work/run8/` (Python + Pillow), finished by hand-placed clusters.
2. Review every asset at 4x and composited on the ground or building it belongs to; iterate.
3. `art/hd/_work/run8/verify.py` checks every file: exact size, RGBA, palette, transparency rules,
   frame counts. Run until it passes.
4. `art/hd/contact_sheet_run8.png`: everything you made, labelled, at 3x, composited in context.
5. Append a section "HD run 8" to `art/hd/ART_LOG.md` (append only; other runs append too).

## Rules
- Write only your files, `art/hd/_work/run8/`, your contact sheet and your ART_LOG section.
  Don't touch other files, code, data or docs. Don't stop early: deliver every file.

## Redraw the item art to match the HD world
- **Icons** `art/icons/<good>.png`, **16x16** (UI trade lists). Redraw in place, same size, in the
  HD style and 48-colour palette: clearer silhouettes, a top-left highlight, consistent outline.
- **Pack items** `art/items/<good>.png`, **32x32** (Pack window at 2x, detail panel at 3x). Redraw
  in place with more material detail: grain sacks with stitching and spilled kernels, ale in a
  banded cask with a foam-topped tankard, iron ore with metallic flecks, wine bottle with a wax seal...
- **Ground pickups** `art/hd/pickups/<good>.png`, **18x18**, new: the same subject as the icon at HD
  density, as it lies on the ground when dropped (the engine draws it at 12 world px over grass,
  dirt, sand or cobbles), with a tiny soft shadow in Ink at alpha 60-90.
These two folders are outside `art/hd/` and are an exception to the usual rule: you may overwrite
`art/icons/*.png` and `art/items/*.png` (only the .png files, not the .import files).

Goods (31, all three sets): grain, fish, smoked_fish, ale, wool, cloth, timber, stone, iron_ore,
tools, salt, spices, wine, pelts, torch, medicine, pickaxe, axe, berries, herbs, glowcap, gems,
brandy, silk, tobacco, steel_pickaxe, steel_axe, sword, steel_sword, letter, parcel.
(brandy, silk and tobacco are smuggled contraband and have no art yet: a stoppered brandy bottle,
a folded bolt of bright silk, a twist of dark tobacco leaf.)
Keep each good recognisable from its old icon. Steel tools must stay clearly a tier above iron.
Contact sheet: the old and new icon, item and pickup for every good side by side.
