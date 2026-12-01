Title round 3 for **Merchant's Mile**: a short fix-up of the title screen you rebuilt in title
round 2 (see `tools/codex/title_round2.md` and the "Title round 2" section of `art/ART_LOG.md`).
The result is strong; keep everything that works and fix only these three things.

Attached: `title_1080.png` and `title_3440x1440.png`, your own captures from round 2.

## 1. The bridge
The bridge over the river is drawn top-down, so it lies flat on the road like a pallet of planks
instead of spanning the river. Redraw it to match the scene's side-on, three-quarter view: a
timber (or stone-and-timber) bridge whose deck carries the road over the river, with visible
side rails / parapet, posts or an arch underneath, the river visibly passing beneath it, and
the road's colour and texture meeting the deck cleanly on both banks. It should look like the
road crosses the river, not like something dropped onto it.

## 2. Menu scale on large windows
On 3440x1440 (and 2560x1440) the art scales up by a whole number but the menu stays at its
1080p size, so it looks tiny next to the art. Scale the menu with the window: pick the UiKit
font sizes / button sizes / panel width and padding from the same whole-number scale the art
uses (or an equivalent step by window height), so at 1440p the menu reads in proportion to the
logo and scene. Keep the text crisp (whole-number font sizes, no fractional Control scaling of
pixel fonts; check `UiKit` for how fonts are sized). The version line scales too. Keep the menu
on the left, clear of the town and caravan.

## 3. The road's left end
On wide windows the road stops under the left-hand oak instead of running off the screen. The
road must read as continuing out of frame on BOTH sides at every window size (1280x720,
1920x1080, 2560x1440, 3440x1440): extend it to the layer's edge, make it tile seamlessly where
the layer repeats, or otherwise make sure it never visibly ends in open grass.

## Rules
- Write only: `art/title/*`, `art/_work/*`, `scenes/title.tscn`, `src/ui/title_screen.gd`, the
  "Title" section of `docs/ART_SPEC.md`, and a new "Title round 3" section appended to
  `art/ART_LOG.md`. Do not edit any other file. Do not change anything under `art/hd/`.
- Keep the menu logic in `title_screen.gd` exactly as it is (save slots: Continue, New world,
  Load game, Settings, Quit; `has_any_save`, `_open_slots`, `_play_slot`, `_start_new`).
- HD palette (`art/hd/PALETTE.md`), true-resolution pixel art; verify with your verify script and
  regenerate `art/contact_sheet.png`.
- Typed GDScript; never infer a type from a Variant (`var x: Dictionary = d.get(...)`).
- Capture and LOOK at 1280x720, 1920x1080, 2560x1440 and 3440x1440 with
  `C:\Users\itsre\.local\bin\godot.exe --rendering-driver opengl3 --path . --resolution WxH -- --title-shot=<repo>\screenshots\title_<name>.png`
  (overwrite title_720, title_1080, title_1440, title_3440x1440). Iterate until all three fixes
  read well at every size.
- Then in Git Bash: `bash tools/test.sh` (must end "0 failures" for both suites).
- Reply with a short summary of what changed for each of the three points.
