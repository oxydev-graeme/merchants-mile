# Decisions

Newest at the bottom. Design rationale and game pillars are in the Obsidian notes
(`~/Dropbox/Obsidian/infinite-pixel-rpg/`).

## 2026-11-28: from the design discussion (decided by Graeme)
- Trade means **hauling goods between towns** (Kenshi / Sunless Sea), not selling loot.
- **Massive bounded world**, not infinite; edges are ocean.
- **Base building** is wanted (not built yet).
- **Dangerous nights**, **optional combat**: escape must always be viable.
- **Greybox first**; art drops in later.
- **Codex makes the pixel art**, and its pixel-art ability is being tested along the way.

## 2026-11-28: made while building v0.1 (by Claude, revisit freely)
- **Godot 4.7.2 + GDScript.** Built-in 2D lights, TileMapLayer, AStarGrid2D. C# only if
  profiling demands it (and C# would block web export).
- **Scene tree built in code** (main.gd), not .tscn files: easier to diff and to edit as text.
- **Content as JSON** in `data/`, not Godot .tres: human/AI-editable, diffable, validated on load.
- **Input map registered in code** (`Controls.BINDINGS`) for the same reason.
- **World size 192 chunks for now** (≈10 min to cross on foot) so playtests are quick; the
  target is ~1,000 chunks. Generation is ~0.5 s at 192.
- **World regenerated from seed on load**; the save holds only changes. Consequence: editing
  biomes/world config changes existing worlds. Acceptable pre-release. Once real players
  exist, pin a `content_version` in the save.
- **Market saves stock only**; production/consumption regenerated so tuning applies to saves.
- **Price knowledge is local**: you only know prices you've seen. That makes exploration and
  memory part of trading.
- **No kill XP.** Kills may drop goods. Progression = money (later: gear, carts, bases).
- **Death**: cargo lost, gold kept, wake at last town at 07:00. Harsh enough to fear the night,
  not so harsh it ends a run. Courier parcels are lost (quest fails).
- **Towns are safe zones**: no damage, no spawns, mobs won't enter, faster healing.
- **Inn**: pay 5 gold to sleep until 07:00, the answer to "it's getting dark".
- **World pauses while a menu is open.**
- **Two tile layers** (ground + objects) so trees/rocks overlay any ground, and so base
  building has a layer to write to.
- **Autosave on entering a town**, continue on launch; F5/F9 manual.
- **Bridges** are generated where roads cross water, so every town on the main landmass is
  reachable by road.

## 2026-11-28 (session 2): transport and sound (by Claude, revisit freely)
- **Pack animals and carts are bought, not equipped**: one at a time, traded in at 50%. They add
  capacity; carts are fast on roads and slow off them, which makes the road network matter and
  trades capacity against escape speed at night.
- **Death keeps the animal**, loses the cargo. Losing a 1,400-gold wagon on one bad night felt
  too harsh while the loop is unproven. Easy to change in `GameState.handle_death`.
- **Animals can't be attacked.** They're a visual follower with no collision. Revisit if
  protecting the caravan becomes a goal.
- **Sound is synthesised until real files exist**, the same placeholder-first rule as art.
  Ambience cross-fades with `GameClock.darkness()`. A mob alert sting tells you you've been seen.
- **Prompt moved under the player** (it overlapped the message log).

## 2026-11-28 (session 3): base building (by Claude, revisit freely)
- **Structures are nodes, not tiles.** One per tile, y-sorted with entities so the player walks
  behind a tent. The object tile layer stays purely generated (simpler to reason about).
- **Materials are trade goods** (timber, stone, cloth, tools) from your cargo, so building
  feeds the trade loop: you haul timber out to where you want a camp.
- **Campfires burn fuel** (6 h per timber, 24 h cap). A permanent safe zone for 2 timber would
  make nights trivial; fuel makes a camp an ongoing cost and a reason to carry timber.
- **Tents need a fire that lasts the night**, and not while something is chasing you. The inn
  stays the cheap option; a camp is for where there's no town.
- **Chests survive death.** They're a bank for cargo, which makes a halfway depot between
  two towns a real strategy.
- **No building within town radius + 2 tiles; walls can't go on roads** (campfires can).
- **Dismantling refunds half.** Building is a commitment but not a trap.
- **Building is real-time** (only the menu pauses), so building at dusk is a risk.

## 2026-11-28 (session 4): market events (by Claude, revisit freely)
- **Events change rates, not prices.** A shortage multiplies consumption and cuts stock once;
  the normal supply/demand maths does the rest, so your own selling still pushes the price down
  and the town recovers gradually after the event ends (drift), not with a snap.
- **News travels.** You only hear of an event in a town within `news_radius_tiles` (700, a few
  neighbours). Knowing about a festival two towns over is the advantage; the far side of the map
  stays a gamble. Your own town's events are always visible in its market.
- **Events favour towns near the player** (3x weight within twice the news radius), otherwise
  most of them would happen where you'll never go.
- **One event per town, at most 6 at once, 3 at the start of a game**, so day 1 already has
  something to chase. Rolls are seeded by world seed + day, so a reload doesn't reroll them.
- **Effects are tagged dear / cheap / scarce** for the UI only (market row tag, map ring colour).

## 2026-11-28 (session 6): UI pass (by Claude, revisit freely)
- **Font: Ark Pixel 12px proportional, Latin cut** (OFL, `fonts/OFL.txt`,
  github.com/TakWolf/ark-pixel-font). Auditioned Pixelify Sans, Jersey 10, VT323, Silkscreen,
  Press Start 2P, Micro 5 and DotGothic16. Pixelify's "5" reads as "S" and "B" is ambiguous (bad
  in a game of prices); Jersey 10's pixel grid is 18.67px (no crisp integer size); VT323 and
  Pixelify aren't on a pixel grid at all; Press Start 2P is too wide for the market table. Ark
  Pixel is drawn on an exact 12px grid and every glyph is distinct.
- **Crisp by construction**: the FontFile is rasterised at 12px (grayscale AA, which leaves no
  partial pixels on an exact grid; AA off dropped pixels on edge-aligned outlines) with
  integer-only scaling, so every font size in the code snaps to 12, 24 or 36. Code uses
  `UiKit.BODY` (12) and `UiKit.TITLE` (24).
- The theme is **merged into Godot's default theme** (`UiKit.install_theme`): a theme on the root
  window doesn't reach Controls under a CanvasLayer. Square corners everywhere (rounded ones
  anti-alias).
- Text drawn over the world (message log, key hints, prompts, town names) sits on a translucent
  dark strip (`UiKit.world_label`); 12px outlines alone weren't readable on sand and cobbles.
  Town names moved from world space to the Hud so they stay 12px instead of 36.
- **Settings** (volumes, mute, fullscreen, hints) live in `user://settings.cfg`, separate from
  saves, so they survive new games.
- Destructive menu actions (load, new world, quit without saving, drop all) ask twice by
  relabelling the button rather than opening a dialog: one less window to manage.
- Codex round 6 moved from gpt-6.2-astra to **gpt-6.2-sol** at Graeme's request (cheaper).

