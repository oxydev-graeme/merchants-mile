# Art pipeline

## Current: Claude draws it (from run 11, 2026-12-23)
Codex is no longer available. New art is drawn by Claude with Python and Pillow, the method the
earlier runs in `art/hd/_work/` used.

1. Add the asset to `docs/ART_SPEC.md` (path, size, description).
2. Write `art/hd/_work/runN/draw.py`. Reuse the existing helpers: `run2/draw.py` for people and their
   walk sheets, `run4/common.py` for props, `run8/draw.py` for icons and Pack items. `run11/draw.py`
   shows how to load all three.
3. Use only the 48 colours in `art/hd/PALETTE.md`, with light from the top-left.
4. Write `review.py` beside it to check sizes, palette and walk frames and to build
   `art/hd/contact_sheet_runN.png` with the new art next to existing art. Look at the sheet.
5. Import with `godot --headless --path . --import`, look at it in game, then log the run in
   `art/hd/ART_LOG.md`.

Large portraits and painted key art are outside what this method does well.

# Codex (history, no longer available)

Graeme wants Codex (OpenAI) to make the pixel art, partly to test its pixel-art ability. Token
cost is not a concern ("burn those codex tokens").

## How to ask Codex for art
1. Update `docs/ART_SPEC.md` with the new or changed assets (path, size, description).
   Add data entries too if they're new ids.
2. Write the brief as `tools/codex/art_roundN.md`. Say what changed and why, and attach
   in-game screenshots so Codex sees how its art actually renders.
3. Run (from the repo root, takes 10 to 30 min, safe to background):
```bash
CODEX=$(ls -d ~/.vscode/extensions/openai.chatgpt-*/bin/linux-x86_64/codex | tail -1)
nohup "$CODEX" exec --skip-git-repo-check -s workspace-write -C "$PWD" \
  -c model_reasoning_effort='"high"' \
  -i screenshots/<shot>.png \
  -o tools/codex/art_roundN.result.md - < tools/codex/art_roundN.md \
  > tools/codex/art_roundN.log 2>&1 &
```
4. When done: read `tools/codex/art_roundN.result.md`, look at `art/contact_sheet.png`, take
   in-game screenshots (`tools/shot.sh`), and log the outcome below.

Codex is not on PATH; the binary ships with the VS Code ChatGPT extension (path above).
It is signed in via `~/.codex/auth.json`. Default model is set in `~/.codex/config.toml`.

## Rules given to Codex every round
- Write only inside `art/` (scratch scripts in `art/_work/`).
- True-resolution pixel art on the shared palette (`art/PALETTE.md`).
- Verify dimensions (`python3 art/_work/verify.py`), regenerate `art/contact_sheet.png`,
  append to `art/ART_LOG.md`.

## Rounds
| Round | Brief | Result |
|---|---|---|
| 1 | Full asset set from ART_SPEC v1 | 49 PNGs, 32-colour palette, walk cycles for player + 5 mobs. Drew at true resolution with Python/Pillow, hand-placed pixel clusters (didn't use image generation). ~66k tokens. Strong: reads well at 3x, consistent palette, good icons. Problems: obstacle tiles included their own ground (dark squares in grassland); town floor read as a wall; buildings too small (my spec). |
| 2 | Object tiles transparent, new town floor, larger buildings, notice board + well (in-game screenshots attached) | All fixed, 51 PNGs pass its verifier, ~49k tokens. In game: trees/rocks overlay any ground cleanly, cobbles read as floor, timber-framed buildings at person scale, notice board and roofed well. Took screenshot feedback well. |
| 3 | Pack mule, camel, hand cart, ox wagon (static + walk sheets), with Stable-tab and follower screenshots | 8 PNGs, all 59 game PNGs pass its verifier. Read well at 3x in the Stable tab and following the player; separated the cart handles and darkened the camel muzzle after checking its own contact sheet. Note: `codex exec` lingered after writing its result; the result file is the real "done" signal. |
| 4 | Campfire (lit + burnt out), tent, chest, palisade, stone wall, with camp and build-menu screenshots | 6 PNGs, all 65 game PNGs pass its verifier, ~35k tokens. In game: walls join seamlessly in rows and L-shapes, the fire reads as lit under the game's light, tent and chest sit at player scale. It lightened the ash and restaggered the stone courses after checking at 3x. |
| 5 | 8-frame player walk (96x64), held torch (3-frame flicker strip), torch icon, with day/night screenshots | 3 PNGs, all 67 game PNGs pass its verifier, ~57k tokens. Proper stride: arms counter-swing, 1 px body dip, pack and cloak hem lag a frame; right hand left clear for the torch. Hit the Codex usage limit right after writing the files, so `art_round5.result.md` is empty (its notes are in ART_LOG.md). |
| 6 | 16 Pack sprites at 32x32 (`art/items/`), one per good | First started on gpt-6.2-astra, restarted on **gpt-6.2-sol** (cheaper) before it drew anything. All 16 delivered, all 83 game PNGs pass its verifier, ~90k tokens. A clear set: even outline weight and shading, readable at 2x on the slot colour; it refined the torch, wax seals and spice-jar rim after reviewing the grid. |
| 7 | Big props (tree_large, pine, boulder, crag as variant strips), tavern, house_b, house_c, town clutter, 3 villagers + pedlar with walk sheets, street tile, redrawn rock tile, pickaxe icon/item (town screenshot attached) | 23 new PNGs + rock redraw, all 106 pass its verifier, ~105k tokens, gpt-6.2-sol. In game: forests of overlapping oaks and pines read well at 3x, boulders and crags give the hills and mountains relief, the rock variants finally differ. Delivered the first props while the code was still being written. |
| 8 | Axe icon (16x16) + Pack sprite (32x32), Pack screenshot showing the placeholder beside the pickaxe | 2 PNGs, all 108 pass its verifier, gpt-6.2-sol at **medium** effort (Graeme's call), ~15 min. Reads clearly as a broad-bladed felling axe beside the pickaxe at Pack scale; it widened the blade after comparing the two. Windows: the binary is `bin/windows-x86_64/codex.exe` under the extension, run with `-m gpt-6.2-sol -c model_reasoning_effort='"medium"'`. |
| 9 | Berry bush + picked (bare) bush object tiles (4 variants each), berries icon + Pack sprite, meadow screenshot with grey-box bushes and grain pickups | 4 PNGs, all 112 pass its verifier (incl. silhouette match between each bush and its bare twin), gpt-6.2-sol medium. In game: low brambles with purple berries read as forageable beside the tall grass and flowers; berry pickups read at 0.75x. |
| 10 | Forge, loom, brewery, smokehouse, smoked fish icon + Pack sprite, hired trader + walk sheet (camp and Pack screenshots) | 8 PNGs, all 120 pass its verifier, gpt-6.2-sol medium. In game: the four workshops read at camp scale beside the tent and fire (forge glow, barrels, smoke-black hut); smoked fish is a golden-brown pair tied at the tails, clearly not the raw fish; the trader's blue hood sets it apart from the pedlar. |
| 11 | Herb patch, glowcap (+ bare), gem outcrop tiles; herbs, glowcap, gems icons + Pack sprites; apothecary; ruin, shrine, wreck (+ searched), abandoned camp (+ searched) | 18 PNGs, all 138 pass its verifier, gpt-6.2-sol medium. In game: the ruined tower reads as a landmark across a meadow; the shrine's niche saint sits in its lamp's pool at night; herbs show cream flower heads, crystal outcrops jut blue among the hill rocks; herbs, glowcaps and gems are distinct in the Pack. |
| 12 | Smithy, stable, trading house, workshop yard (sized to their house stand-ins); steel axe, steel pickaxe, sword, steel sword, letter icons + Pack sprites (town and Smithy screenshots attached) | 14 PNGs, all 152 pass its verifier, gpt-6.2-sol medium. In game: the smithy reads at once (open hearth, anvil, smoking chimney), the trading house has a hanging lantern sign and strongbox, the workshop yard an open shed with planks; the steel tools read as a tier above the iron ones. |
| Title 1 | Title screen, art AND code: wordmark, 4 parallax dusk layers, caravan, menu wired to Continue / New world / Settings / Quit (tools/codex/title_round1.md) | `scenes/title.tscn`, `src/ui/title_screen.gd`, 7 PNGs in art/title. Layers drift at different speeds, far and near blurred by a shader (depth of field), caravan on the road, flickering windows, fireflies. Vulkan crashed in its own capture runs, so it checked with the OpenGL renderer; captures in Vulkan were fine here. Flow checked: title, new world, save to title, continue. |
| HD 1-4 | Full world redraw at 1.5x density into `art/hd/` (tools/codex/hd_round1-4.md: terrain, people and creatures, town, wilds/camp/transport), four parallel runs, 48-colour palette, longer walk cycles (people 8, animals 6, cart 4) | 99 PNGs, every run passed its own verifier, gpt-6.2-sol medium, all four done in about 40 min. In game: cobbles and roof tiles read as individual stones and tiles, the road has texture under the engine's new edge shading, oaks are clustered leaf clumps, the merchant has a face and a pack that lags the stride. Contact sheets `art/hd/contact_sheet_run1-4.png`. Icons, Pack items and the title were left at their own sizes. |
| HD 5-8 | Detail and randomness (tools/codex/hd_round5-8.md): 34 ground decal strips, bridge rails, water glint, 15 night-window overlays, chimney anchors, colour swaps, birds, leaves, smoke, butterflies; all 31 icons, Pack items and new ground pickups | 153 PNGs + anchors.json + swaps.json, all four verifiers passed, gpt-6.2-sol medium, about 30 min in parallel. In game: cracks, puddles and ruts break up the roads, windows glow at night, smoke drifts from chimneys, roofs and clothes vary house to house, crows peck in the woods. Note from run 7: some roof ramps share a shade with other building details, so a swap can touch a few non-roof pixels. |
| Title 2 | Title rebuilt on the HD art with a real wordmark (tools/codex/title_round2.md, restarted once to add the logo brief) | Two wordmark concepts (art/_work/title_wordmarks.png); kept the brass ribbon over bevelled gold serif MILE with a glint sweep, drop-in and bob. 48-colour dusk panorama: snow-capped ranges, clouds, moon, HD town on a hill with lit windows and smoke, river with bridge, textured road, merchant with ox wagon, pedlar and mule, roadside camp and fire, framing oaks. Menu moved left so the town and caravan stay clear; save-slot menu logic kept. gpt-6.2-sol high, about 25 min. Tests 0 failures. Vulkan crashed again for its captures, so it used OpenGL. |
| Title 3 | Fix-up (tools/codex/title_round3.md): bridge drawn side-on over the river, menu scales with the window, road runs off both edges | All three landed (checked at 1080p and 3440x1440). Hit the Codex usage limit during its final test run, so `title_round3.result.md` is empty; notes are in ART_LOG.md. ~213k tokens, gpt-6.2-sol high. It left a 38 MB project copy in art/_work/title3_snapshot (deleted). |
