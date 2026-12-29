# Merchant's Mile: notes for Claude

Top-down pixel-art trading RPG in **Godot 4.7 / GDScript**. Design notes (the "why") live in the
Obsidian vault: `~/Dropbox/Obsidian/infinite-pixel-rpg/`. This repo is the "how".

## Start here in a new session
1. Read `docs/STATUS.md`: what works, what's next, known issues.
2. Skim `docs/ARCHITECTURE.md` before changing code.
3. Run `tools/test.sh` to confirm a green baseline.

## Rules
- **Content is data.** Goods, towns, biomes, tiles, mobs, quests and tuning live in `data/*.json`.
  Prefer adding data over adding code. See `docs/ADDING_CONTENT.md`.
- **State lives in autoloads, not nodes.** Anything that must survive a save goes in
  `GameState` / `GameClock` with `to_save`/`from_save`. Scene nodes are views.
- **Systems talk through `Events`** (signal bus), not direct references.
- **The world is regenerated from the seed**; saves hold only the seed and what changed.
  If you change the save format, bump `SaveSystem.VERSION` and add a migration.
- **Art is by convention**: drop PNGs at the paths in `docs/ART_SPEC.md`; no code changes.
  Claude draws new art with Python/Pillow scripts in `art/hd/_work/runN/` (Codex drew runs 1 to 10
  and is no longer available). Change the script and rebuild; don't hand-edit PNGs. See `docs/ART_PIPELINE.md`.
- Typed GDScript. Inferring from a Variant is an error in this project (Godot's default
  warnings-as-errors for that case), so write `var x: Dictionary = d.get(...)`.
- Keep the game playable greyboxed: every visual must have a placeholder fallback, and every
  sound a synthesised one (`Sfx.synth`).
- A new `class_name` needs `godot --headless --path . --import` once before tests can see it.

## Commands
- `tools/test.sh`: unit tests + smoke test (real scene, simulated play), headless.
- `tools/shot.sh <name> [--seed=N --hour=H --town=I --offset=X,Y --mobs=N --open=harbour|shipyard|warehouse|customs|voyage|trade|map|journal|notices|stable|inn|tavern|workshop|traders|build|storage|camp_workshop|pack|menu|settings|controls|load|save_slots --give=good:qty --gold=N --transport=id --build=id@dx,dy --place=id --event=id[@I] --torch --walk=left|right|up|down --mile]`
  saves `screenshots/<name>.png`. **Look at a screenshot before calling UI work done.**
- In game, ` or F1 opens the **debug console** (`help`): `tp <town>`, `tp x y`, `find forest|bridge|pedlar`,
  `give`, `drop`, `strike`, `gold`, `time`, `god`, `mobs`, `wait`, `standing`, `grow`, `prosper`, `hire`,
  `find ruin|shrine|wreck|glowcap|lair`, `bounty`, `weather <id|auto>`, `find port`, `lanes`, `sail <port>`,
  `ship <class>`, `fleet`, `sink`, `chart`. `tools/shot.sh` takes `--cmd="find hills;give pickaxe 1"`
  and `--zoom=1` (whole-town shots).
- `godot --headless --path . res://tools/world_preview.tscn -- --seed=N --out=/abs/map.png`
  renders the world map and prints stats (for tuning world gen).
- `tools/route_sim.sh --fleet [--seeds=1,2,3 --days=30]`: one ship of each class on the best and a lazy
  two-port loop: gold home per day and days to pay her price back (see `RouteSim.fleet_run`).
- `tools/route_sim.sh [--seeds=1,2,3 --days=30 --day-only --no-upgrade --gold=N --log=oracle]`: headless
  trading bots (oracle, known, loop, random) play the real economy and compare gold per day. Use it to
  check a tuning or economy change doesn't create a dominant route (see `tools/route_sim.gd`).
- `godot --path . -s res://tools/font_preview.gd -- --out=/abs/p.png`: renders the UI font at
  several sizes (to check it stays crisp after changing `UiKit.FONT_PATH`).
- Run the game: `godot --path .` (add `-- --new` to ignore the save).
- Godot binary: `~/.local/bin/godot` (4.7.2 stable).

## Docs index
- `docs/STATUS.md`: progress log, next steps, known issues (update at the end of each session)
- `docs/ARCHITECTURE.md`: how the code fits together
- `docs/ADDING_CONTENT.md`: recipes for towns, goods, mobs, biomes, quests, art
- `docs/DECISIONS.md`: design and tech decisions with reasons
- `docs/ART_SPEC.md`: art contract (paths, sizes, style)
- `docs/ART_PIPELINE.md`: how art is drawn, checked and logged
- `docs/AUDIO.md`: sound ids, placeholder synth, how to drop in real sounds
