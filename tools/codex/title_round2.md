Title round 2 for **Merchant's Mile**. You built the title screen in title round 1
(`scenes/title.tscn`, `src/ui/title_screen.gd`, `art/title/*`, see the "Title round 1" section of
`art/ART_LOG.md`). Since then you redrew the whole world in HD rounds 1 to 8 (`art/hd/`: 48-colour
palette, 1.5x density, 8-frame people, 6-frame animals, night-window overlays, birds, smoke, leaves,
butterflies, colour swaps). The title screen still uses the old, flat round-1 art and now looks
poorer than the game behind it. This round makes the title the richest scene in the game.

Attached:
- `title_before.png`: the current title at 1920x1080. Problems: flat banded sky, hills are plain
  bands with a tick-mark fringe, the town is a row of dark boxes, the road is a flat strip with
  dashes, the caravan is tiny, the near layer is nearly empty (one milestone, one lamp post),
  big dead areas of plain green, the logo's motif (milestone) collides with the letters of MILE.
- `hd_town.png`: a town at night in game (HD houses, lit windows, lamp posts, cobbles).
- `hd_wilds.png`: a forest in game (HD oaks, pines, grass tufts, flowers, mushrooms).

## Goal
A dusk-into-night vista that shows off the HD art: the player should see the world they're about to
travel. Reuse the HD sprites wherever they fit (copy, recompose, re-light or redraw them as side-on
or three-quarter views in `art/title/`; the game's own sprites are top-down-ish three-quarter, so
buildings, trees, wagons and people mostly work as-is). Match the HD density and the 48-colour
palette in `art/hd/PALETTE.md`, not the round-1 32-colour look.

## What to make

### Art (inside `art/title/`, scripts in `art/_work/`)
Redraw or replace the round-1 layers; you may add more layers. Ideas, your call on the details:
- **Sky**: a smooth dithered dusk gradient (no hard bands), a large moon with a soft halo, layered
  drifting clouds lit from below by the last of the sun, twinkling stars that fade in toward the top.
- **Far**: mountain ranges with snow caps and atmospheric fade, maybe two ranges at different depths.
- **Mid**: rolling country with real texture: fields, hedgerows, clustered HD oaks and pines,
  boulders, a river or stream with a bridge (you drew bridge rails and water glint in HD 5-8).
  A proper **town** on a hill: the HD houses, inn, smithy, tavern, market stall, with their
  `_night` window overlays lit, chimney smoke (`smoke_puff`) rising and drifting, lamp posts.
- **Road**: textured like the in-game road (ruts, stones, puddles from your decal strips), winding
  from the foreground into the town so it leads the eye.
- **Life on the road**, larger than before (the round-1 caravan is too small to read): the HD
  player with the ox wagon or pack mule travelling, a pedlar or hired trader going the other way,
  using the HD walk sheets (8 frames people, 6 animals, 4 cart). Birds (`bird_crow`, `bird_gull`,
  `bird_sparrow`) crossing the sky now and then, falling leaves near the trees, fireflies and
  butterflies, a campfire with the merchant's camp by the roadside, lit by `campfire` flicker.
- **Near**: real foreground framing, blurred by the existing depth of field: big HD oak or pine
  trunks and canopy at one or both edges, tall grass, flowers, berry bushes, the milestone and a
  lantern post. Enough that the bottom of the screen is never empty green.
- **Wordmark: this is the centrepiece, spend real effort here.** The current `logo.png` is
  blocky 5x7 grid letters scaled up (it looks like a debug font), with a milestone that collides
  with MILE. Throw it away and design a proper game logo, drawn at true resolution as pixel art,
  the way a commercial pixel-art game's title would look:
  - Custom hand-drawn letterforms with character, not a grid font: e.g. a carved or embossed
    serif / blackletter-tinged display face suiting a medieval trading road, with varied stroke
    weight, ligatures or a swash on the M or the final E, "Merchant's" smaller above or in a
    ribbon, "MILE" large.
  - Real material and depth: gold or brass lettering with a multi-step ramp (highlight edge,
    mid gold, shadow, dark outline), a bevel or extruded drop face so the letters have thickness,
    small specular glints, maybe a worn-wood or stone signboard / hanging tavern-style sign or a
    banner ribbon behind it.
  - A motif that belongs: e.g. a road winding through or under the word, a milestone or
    signpost beside it, a hanging lantern from the sign, a coin for an "o" or the apostrophe, a
    cart wheel. It must never overlap letter strokes.
  - Draw it large enough to carry detail (around 320-420 px wide at 1x) and keep it crisp at
    whole-number scale (1x at 720p, 2x at 1080p and up is fine; pick the scale by window height).
  - In code: a slow light glint that sweeps across the gold every few seconds, a gentle bob or
    the lantern swaying, and a small fade/drop-in when the screen opens.
  - Try at least two concepts, render them side by side in a scratch sheet, look at them, and
    keep the stronger one. Mention both in your summary.

### Code (`scenes/title.tscn`, `src/ui/title_screen.gd`)
- **`src/ui/title_screen.gd` has uncommitted changes by another agent adding save slots**
  (`SaveSystem.has_any_save()`, a "Load game" button, `_open_slots`, `_play_slot`, `_start_new`,
  `src/ui/save_slots_panel.gd`). Keep ALL of that menu logic exactly as it is in the working
  tree; read the file first and change only the visuals around it. Do not touch
  `save_slots_panel.gd`, `save_system.gd`, `main.gd`, `pause_menu.gd` or `tests/`.
- Keep everything that works: menu behaviour (Continue / New world / Load game / Settings modal /
  Quit), keyboard and mouse, the `--title-shot=` capture, skipping the title when other user args
  are given, whole-number scaling with no bands at any window size, the depth-of-field blur.
- Add: dusk-to-night light (sky and land slowly darken a little over ~60 s and loop back, or a
  CanvasModulate with lights; window and lamp glow should brighten as it darkens), point-light or
  additive glow sprites on windows, lamps and the campfire, smoke particles from chimneys and the
  campfire, the moving people/animals animating their walk sheets properly at their own speed
  (not just sliding), occasional birds, a light gentle sway on the near foliage.
- Menu: keep `UiKit` buttons, but make the panel sit well over the scene (place it so it doesn't
  cover the town or the caravan; a slightly translucent panel, or a left-third or lower-centre
  position, your call by looking at the shots). Keep the tagline and the small version line
  ("v0.11").
- Performance: it must stay smooth; no per-frame image generation.

## Rules
- Write only: `art/title/*`, `art/_work/*`, `scenes/title.tscn`, `src/ui/title_screen.gd`
  (+ `.uid` if Godot makes one), the "Title" section of `docs/ART_SPEC.md`, and a new
  "Title round 2" section appended to `art/ART_LOG.md`. **Do not edit any other file**; in
  particular `src/autoload/save_system.gd` has uncommitted work by someone else; leave it alone.
  Do not change anything under `art/hd/`; copy from it.
- True-resolution pixel art on the HD palette; verify dimensions with your verify script, add the
  new files to it and regenerate `art/contact_sheet.png`.
- Typed GDScript. Inferring a type from a Variant is an error in this project, so write
  `var x: Dictionary = d.get(...)`, not `var x := d.get(...)`.
- If you add a class_name or new files, run once:
  `C:\Users\itsre\.local\bin\godot.exe --headless --path . --import`
- Check it: `C:\Users\itsre\.local\bin\godot.exe --path . --resolution 1920x1080 -- --title-shot=<repo>\screenshots\title_1080.png`
  and the same at 1280x720 and 2560x1440 and an ultrawide 3440x1440. Vulkan crashed in your
  capture runs last time; if it does again use `--rendering-driver opengl3`. **Look at every PNG**
  and iterate until it reads well: logo legible, menu readable, nothing important hidden behind
  the menu, no seams, no bands, no empty regions, caravan and town clearly readable.
- Then in Git Bash: `bash tools/test.sh` (must end "0 failures" for both suites).
- Reply with a short summary: files, what moves, what you reused from the HD art, any problems.
