Title screen for this game, which now has a name: **Merchant's Mile**. You drew all its pixel
art in rounds 1 to 12 (see art/ART_LOG.md). This round is art AND code: build the opening
screen and its menu in Godot 4.7 (GDScript), using your art.

## What the game is
A top-down pixel-art trading RPG. Buy goods cheap where they're made, haul them along roads
across a big procedurally generated country by foot, mule, cart or ox wagon, and sell them where
they're wanted. Night falls often and the roads get dangerous; lanterns, torches and campfires
are the light. Attached: in_town.png (a town at 1920x1080) shows the in-game look.

## What to make

### 1. Art (only inside art/title/, scripts in art/_work/)
- **Wordmark** `art/title/logo.png`: "Merchant's Mile" as hand-placed pixel lettering on the
  shared palette, warm gold on a dark outline, with a small motif (a milestone, a road sign or a
  lantern; your call). It must stay crisp when scaled by whole numbers (2x, 3x, 4x).
- **Parallax background**, a wide landscape at dusk drawn at true resolution in separate
  transparent layers, back to front, e.g.:
  `sky.png` (gradient, first stars), `far.png` (distant hills or mountains),
  `mid.png` (rolling country with a road winding through it, a town's lit windows far off),
  `near.png` (foreground framing: grass, a milestone, a lantern post or tree trunks).
  Make the layers wide enough to tile horizontally (seamless left/right edges) so they can
  scroll forever.
- **Something alive on the road**: a small caravan (your ox wagon or hand cart with a walker,
  reuse the existing walk sheets in art/sprites/ where they fit) travelling along the mid layer,
  plus small touches: flickering windows or lantern glow, a bird or two, drifting fireflies.

### 2. Code (only these files)
- `scenes/title.tscn` (root a Control, full rect) + `src/ui/title_screen.gd` (class_name
  TitleScreen). Set `run/main_scene="res://scenes/title.tscn"` in project.godot (the only line
  you may change there).
- **Moving background with depth of field**: layers scroll slowly sideways at different speeds
  (parallax). The mid layer and the caravan are in focus; the near layer and the far layer are
  softly blurred (a small blur shader on those layers, or pre-blurred art; your choice, keep it
  pixel-y, not smeary). A slow, calm drift; a light vignette.
- **Menu** (use the existing look: call `UiKit.install_theme()` and `Settings.load_and_apply()`
  in _ready, build buttons with `UiKit.button`, panels with `UiKit.panel`):
  - **Continue** (only if `SaveSystem.has_save()`): `get_tree().change_scene_to_file("res://scenes/main.tscn")`.
    main.gd loads the save itself when `GameState.has_game()` is false.
  - **New world**: if a save exists, ask once (the button relabels "Really start a new world? Your
    saved world is lost when you next save" and needs a second press); then
    `GameState.new_game(-1)` and change to main.tscn.
  - **Settings**: open a modal (`UiKit.modal`) holding `SettingsPanel.new()`
    (src/ui/settings_panel.gd, already built); close it on its `back` signal.
  - **Quit**: `get_tree().quit()`.
  - Keyboard and mouse both work: first button focused, arrows/Enter, Esc closes Settings.
  - Small version line in a corner: read the `VERSION`-style text from `docs/STATUS.md`'s
    "Current version" heading, or just show "v0.10"; and a muted hint "Esc: quit" is not needed.
- **Any window size.** The project uses stretch mode "disabled": the window is 1:1 pixels, any
  size from 1280x720 up (1920x1080, 2560x1440, ultrawide). Scale the background by a whole number
  chosen so it covers the window height (repeat it sideways), keep the logo at a whole-number
  scale that suits the height, centre the menu. No black bands, no blurry non-integer scaling of
  the art.
- **Skip the title for tools and tests**: if `OS.get_cmdline_user_args()` contains any argument
  (tools/shot.sh passes `--shot=...`, `--new`, `--seed=...` and so on), change straight to
  main.tscn in _ready, EXCEPT `--title-shot=<abs path>`: then render the title for 3 seconds,
  save the viewport to that PNG and quit (that's how you check your work).
- Sound: `Sfx.play("coin", -6.0)` on button press is enough; the ambience can stay silent.

## Rules
- Write only: `art/title/*`, `art/_work/*`, `scenes/title.tscn`, `src/ui/title_screen.gd` (+ its
  .uid if Godot makes one), the one project.godot line, a "Title" section appended to
  `docs/ART_SPEC.md`, and a "Title round 1" section appended to `art/ART_LOG.md`. Do not edit any
  other file (another agent is working in src/ and data/ at the same time).
- True-resolution pixel art on the shared palette (`art/PALETTE.md`); verify dimensions with
  your verify script; add the new files to it and regenerate `art/contact_sheet.png`.
- Typed GDScript. Inferring a type from a Variant is an error in this project, so write
  `var x: Dictionary = d.get(...)`, not `var x := d.get(...)`.
- After adding the new class_name run once:
  `C:\Users\itsre\.local\bin\godot.exe --headless --path . --import`
- Check it: `C:\Users\itsre\.local\bin\godot.exe --path . --resolution 1920x1080 -- --title-shot=<repo>\screenshots\title_1080.png`
  and the same at 1280x720 and 2560x1440 (`--resolution 2560x1440`). Look at the PNGs and fix
  what reads badly: logo legible, menu readable over the background, no seams, no bands.
- Then run the tests in Git Bash: `bash tools/test.sh` (must end "0 failures" twice).
- Reply with a short summary: files, what moves, how the depth of field works, any problems.
