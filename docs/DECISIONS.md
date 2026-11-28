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
