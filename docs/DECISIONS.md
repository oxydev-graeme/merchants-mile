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


## 2026-11-28 (session 8): towns and wilds, from Graeme's "new features" note (by Claude, revisit freely)
- **Big props on a 3x3 lattice.** Large trees, boulders and crags are y-sorted sprites, at most
  one per 3x3 block, placed anywhere in the block except its last row/column. That guarantees a
  one-tile gap between any two props (forests always walkable) without neighbour checks, and the
  jitter hides the grid (a 2x2 lattice read as an orchard). Clumping is a low-frequency noise
  multiplier on density (`"clump"` per scatter/prop rule), so rocks and trees group.
- **Mining needs a pickaxe in the pack**, not a held/equipped tool: there's no equipment system
  yet. Space or a click strikes; rocks take 3 hits, boulders 6. Mined tiles live in
  `WorldModel.removed` and are saved (save v5). Mountains are not mineable (no tunnelling).
- **Rivers are overrides** (water tiles) written before roads; roads pay extra for river chunks
  so they cross rather than run alongside, and a crossing is one straight 3-wide deck
  (`bridge`, or `bridge_ew` = the same art rotated). Only river water is bridged: roads clipping
  the sea or bog pools are paved over as causeways. Towns keep a chunk clear of rivers.
- **Town layouts are generated data** (`TownLayout`, stored in `town.layout`, never saved):
  a square, 2 to 4 streets along the arriving roads, lots round the square (inn and tavern
  first) then down the streets. Roads inside a town are taken up and rejoined at a street end.
  The safe zone is now per town (`town.radius`, covers the streets).
- **Lamps 8 tiles apart, radius 64** (was three lamps within 3 tiles, radius 80): pools of
  light no longer merge into a wash.
- **Pedlars are stateless**: where each one is comes from the seed and the clock, and what you
  trade with one is remembered for that leg only (not saved). Pedlars may be anyone, so their
  window avoids he/she.
- **Tavern rumours** reveal unheard market news or a nearby town's full price list (as if you'd
  visited); three a day, so drinking isn't a free price scanner.
- **Debug console** (` or F1) reuses one `Console.run()` for typed commands, the `--cmd=` flag
  and tests.


## 2026-11-29 (session 9): axe and tree felling, smoother pack follower (by Claude, revisit freely)
- **Felling reuses Mining**, not a new system: trees are just `mine` blocks with `tool: axe`
  plus text/sound fields (`verb`, `done`, `material`). Oaks 6 hits for 2-4 timber, pines 5 for
  2-3, small trees 3 for 1. Felled trees stay gone like mined rocks (no regrowth yet), stored
  in the same `WorldModel.removed`, so no save-format change. Forge towns make axes, logging
  camps want them, mirroring the pickaxe. Timber yields are deliberately small: logging camps
  sell it at ~10 a unit, and felling should be for building materials in the wild, not
  a money printer.
- **Pack follower steers to the player's real position**, measured back along the trail. It
  used to measure from the last trail point (laid every 2 px), so slow transports stood still
  for several ticks then jumped, and every stop restarted the walk cycle. Now it moves every
  tick; the animation sees a smoothed velocity and the facing has hysteresis on diagonals.
- **Everything collectible lands on the ground first** (Graeme: "whatever is collectible on the
  ground should magnet to the player"): mining, felling, foraging and mob drops. The magnet makes
  it nearly as quick as straight-to-cargo, but you see the haul, and a full pack leaves it lying
  there (saved, rots after 48 game hours) instead of the old "the rest is left on the ground"
  message that silently destroyed it. Goods dropped from the Pack are still discarded (they'd
  fly straight back otherwise).
- **Bushes regrow, rocks and trees don't.** Foraging is a renewable trickle along your routes;
  felling and mining permanently change the map. Regrowth is a tile -> hour map, not a timer
  per node, so it costs nothing while you're away.
- **Market Max/All are buttons, not a quantity field**: one click, keyboard-focusable, and the
  Shift = 10 modifier still works on Buy/Sell.


## 2026-11-29 (session 10): deeper gameplay, from the vault plan "Deeper Gameplay" (by Claude, revisit freely)
Graeme said "build this" with the plan's decisions still open, so every one was taken at the
plan's recommendation. Each is cheap to reverse in `config.json`.
- **The long-term arc is the direction**: hauler, then known trader, then workshop owner, then
  a trading house. All six build steps are in v0.8; the side additions (perishables, tolls,
  points of interest, night finds, bounties, weather) are not.
- **Playtest alongside, not before.** Phase 1 was small; everything after it is new reasons to
  keep playing, so the v0.7 playtest still decides whether the base loop is fun.
- **Price ages are in game hours** (`known_prices[t].t`). The v7 migration works the hour out
  from the day and hour already saved, rather than "now" as the plan said, because it is exact.
  Past `knowledge.stale_days` a price shows as a range that widens with age.
- **Event quests are generated lazily from the running events**, not posted by a signal: the
  offers are a pure function of the event and seed, so nothing new is saved except which ones
  you took (`event_taken`). Only events marked dear or scarce post one (a glut wants no supply).
- **Reputation: a small discount plus unlocks, never a big discount.** Known cuts the 12% spread
  to 10%, Trusted 9%, Honoured 8%. Trade earns at most 6 points a town a day on a
  1 - e^(-value/300) curve, so a single huge sale can't buy standing; selling into a shortage
  counts double; quests are worth more than a day's trading.
- **Credit is per town with one due date** (5 days from the first borrowing). Late = one 30-point
  hit and credit frozen until paid, not interest: interest is bookkeeping the player can't see.
- **"First refusal" became held-back stock**: during an event, a Trusted trader can buy up to 6
  units of the affected good after the shelves are bare, at the going price. A cheaper price
  was rejected: you could buy at the cap and sell straight back at the shortage price.
- **Towns can decline as well as grow, but never below their starting size.** Prosperity fades
  3% a day, so neglect costs something; a 20% slack below a threshold stops flicker.
- **A town is always laid out at its largest band and shows a prefix of it.** That is what makes
  "grow outward, never move a building" true by construction: the buildings a village shows are
  the first ones placed in the city-sized layout. Streets are paved only as far as the shown
  houses; past that a road arm is plain road. The ground under each town before layout is
  remembered (`pre_layout`) so relaying out is exactly a fresh generation at that band (tested).
- **Nobody can build where a town could grow**: `build_blocker` measures against `max_radius`.
  (The cleared ground already refused building; this makes the rule explicit.) A town you are
  standing in waits until you leave before it changes size.
- **Growth counts only goods the town uses**, valued at base price against its daily need, capped
  at 2 days' need a day. Selling a town what it makes doesn't help it. Pedlars don't count (they
  never touch the markets); hired traders do.
- **Workshops at camps as well as in towns.** Camp workshops are free; town plots cost gold and
  need Honoured. Town workshops are virtual (a tab, not a building in the layout), which keeps
  the layout pure and avoids placing player buildings in streets. Workshops are lazy like
  campfire fuel: `ready_at` in game hours, caught up hourly.
- **Workshop margins are near zero at base prices** (forge 38 in, 42 out; loom 27 in, 24 out;
  brewery 18 in, 24 out; smokehouse 30 in, 32 out). They only pay when the inputs are bought
  cheap and the output sold dear, so they feed trading instead of replacing it.
- **Smoked fish is the smokehouse's own good** (mining towns, logging camps, bazaars and cities
  want it). It doesn't spoil yet: perishables wait for Hunger and Thirst, as recommended.
- **Hired traders can lose cargo**, or they are a money printer: up to 15% a leg in full dark,
  5% with a guard, scaled by the night hours of the leg. They pay wages daily (4, +3 for a
  guard) from their stake, then your purse, and quit if neither can pay.
- **Traders are simulated by events, not as a pure function of time like pedlars**, because they
  change the markets: each arrival is processed in order on the hourly tick (several at once
  after a long sleep). Their position for the map and the world is then derived from the leg.
- **A trader's visit refreshes your prices for that town**: the reason to have a trading house
  is partly information, which ties phase 5 back to phase 1.
