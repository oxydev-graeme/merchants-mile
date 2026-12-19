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

## 2026-11-29 (session 11): wilds and weather (by Claude, revisit freely)
Graeme said "continue deepening the game", so this took the side additions of the "Deeper
Gameplay" plan that don't wait on another decision. Perishables still wait for Hunger and
Thirst (its recommended answer); tolls and map fog were left for a later session.
- **Rare finds are mine blocks, like berry bushes**: data only plus `night_only`. Nobody makes
  them, so they're only ever found; a low `target_stock` keeps them scarce in markets, and the
  consumers (monastery, city, bazaar...) pay up to ~3x. Gems sit in hills next to iron ore.
- **New scatter rules go at the end of a biome's list.** Inserting one shifts the hash salts of
  everything after it and reshuffles every existing world's rocks and trees (a test caught it).
- **Glowcaps open only in the dark** (the plan's "night-only finds"): pushing on at dusk is now
  sometimes the point. They glow so you can find them; lights are pooled near the player.
- **Sites come from their own RNG after everything else**, so v0.9 adds them to old worlds
  without moving a town or road. Their state is a small saved dictionary (seen, looted, prayed).
- **Loot is fixed per site** (seeded), so reloading doesn't reroll a ruin. Wrecks carry ordinary
  trade goods (6-60 base), not rare finds: finding gems should mean digging.
- **Ruins at night wake ghouls**: the same risk-for-reward trade as the road at night.
- **A shrine heals but isn't a safe zone**: the campfire stays the only way to hold the night
  off, so building camps keeps its point.
- **Bounties are a quest template, the pack lives at its lair while the quest is open** (spawned
  out of sight, leashed with `Mob.home`). Kills count by kind and distance from the lair, which
  needs no tagging and survives saves. Reward scales with how dangerous the creature is (hp x
  damage, capped at 3x a wolf). They make combat pay without making it compulsory.
- **Weather is a pure function of seed and hour**, like pedlars: nothing saved, the same on
  reload. 6-hour spells; the first day is always fair so a new game doesn't open in a storm.
  Fog only before 10:00. Effects are deliberately few: mud for wheeled transports (new
  `wheels` flag), creature sight, sky tint. Deserts stay dry (by the player's biome).

## 2026-11-29 (session 12): perishables, tolls, map fog, smugglers (by Claude, revisit freely)
Graeme asked for the four remaining side additions of "Deeper Gameplay".
- **Perishables went in without Hunger and Thirst**, because Graeme asked for them now. They
  touch only value, not eating, so H&T can add a "food" block later without undoing anything.
- **A lot's age is a mean, not per unit**: one number per good per store, no per-unit state in
  saves. Off at perish_days for the whole lot, so mixing has a small cost and a small exploit.
- **Value falls to 25%, then the lot rots**: a straight line is easy to read in the Pack.
- **Tolls by weight, not value**: it punishes hauling heavy cheap goods (stone, timber) over
  rivers, and leaves spices nearly free, which keeps light dear goods the trader's prize.
- **Fords are the back road**: placing new roads would have moved every existing world's towns
  and roads. Fords come after everything else (own RNG), so they don't. Slow wading off the road
  is the price. City gates have no walls; the watch roll is the risk of the fields.
- **Turned back, not in debt**: can't pay means you can't cross. Simple and fair.
- **Fog at chunk resolution**: 192x192 bytes, deflated in the save. A copy of the local map is
  a tavern service, once per town. Old saves get the country round their visited towns.
- **Contraband sells only under the counter**: keeping it out of markets avoids it moving prices
  and feeding prosperity, and gives taverns a second job. Seizure costs standing in the nearest
  town, which ties smuggling back to reputation.
- **Smugglers come only to lit fires at night**: it makes a camp worth lighting and pushes the
  night trade-off the plan wanted.

## 2026-11-29 (session 13): deeper markets, Max and All show their totals (by Claude)
Graeme found he lost money buying low and selling high. The maths was right; the cause was
quantity: every unit moves the price, the screen shows only the first unit's price, and the
spread takes about 25% on a round trip. Ale x40 farm to mine cost 761 and fetched 485.
- **Deeper markets, not a flatter curve.** Lowering elasticity or raising target stock alone
  also shrinks the gap between producer and consumer towns, so trading got worse. Scaling
  target, production and consumption together (`economy.market_depth: 3`) keeps the gaps and
  cuts each unit's impact to a third. Grain x80 now pays (+316); about 80 units of one good is
  still near break-even, so a single good can't fill an ox wagon at a profit.
- **Depth, not "move stock by 0.35 per unit"**: same prices, but the Stock column still counts
  units you can actually buy.
- **Show totals, don't hide them.** Max and All carry "n: total g" and an average in the
  tooltip, so a bad dump is visible before the click.
- **All stops at cost** (average paid, `player.paid`); Ctrl+Sell still sells the lot. Max has
  no guard: a buy can't know where you'll sell.
- Hired traders trade the same deeper markets, so their routes pay more too. Watch for it in
  the playtest. Prosperity divides consumption by depth so towns don't need 3x the hauling.

## 2026-11-29 (session 13): town life, gear, danger (by Claude, revisit freely)
Graeme's second "new features" list.
- **No player levelling; danger rises by region instead.** Graeme asked for levels with enemies
  scaling to them. That breaks pillar 4 (no kill XP, avoiding fights is never wrong), and enemies
  that scale with you make levels pointless. Graeme agreed: harder country further from the start;
  progression stays money, gear and transport. Creature speed is capped so running stays possible.
- **Service buildings** open into walkable rooms on black. E uses the counter from anywhere except the doorway. Market stalls and notice boards open directly.
- **Every town has every service building**; the stable lot is a house where no animals are sold,
  so a town that opens a stable later doesn't move anything.
- **Tool tiers + wear**: gives iron ore and the smith a job and makes tools a running cost. Steel
  and swords are gear, not market goods, so they don't disturb the economy.
- **Errands come from people, not the board**, and go to a named person marked with a gold "!".
- **Trees and rocks regrow** slowly and out of sight: a finite world with permanent felling would
  strip the land round the towns you use most.

## 2026-12-01 (session 17): the sea (by Claude, from the vault plan "Ports and Shipping")
Graeme took every recommendation in the plan: islands yes, voyages as a fast-forward, ships can
be lost (rarely, insured, wreck left as salvage), no ship combat, the animal sails or waits in the
stable, Trusted to buy a ship, harbour towns as well as grown ports. Decided while building:
- **The sea comes last in world gen, from its own RNG**, after `Sites.place`, so old worlds keep
  their towns, roads and site ids. Islands are smooth swells raised out of open sea (the continent
  fills most of the map and natural islands are rare and tiny); harbour towns are extra towns, not
  re-typed ones, so no existing town changes type.
- **Harbour towns go where islands need them.** One on the mainland coast nearest each island
  with no day-one passage port within 40 chunks; without this every island got a lane to the one
  harbour town, up to 6,000 tiles away.
- **Lanes are capped** (2,600 tiles, half again to an island): a lane round half the continent is
  what the road is for.
- **A ship is a hired trader** (`traders` with `"kind": "ship"`), as the plan said: one system,
  one save list, one journal.
- **Captain's choice orders.** Market depth means one good per stop fills ~20-60 units before the
  price runs 15% up, so a cog's 700-unit hold was mostly empty and every ship lost money. The
  captain fills the hold across all goods by your known prices at the next port. Caravans keep
  one good per stop.
- **Ships mend themselves at shipyards** (below 70% hull) from their purse, then yours, and moor
  rather than sail on a failing hull with no money. Hull wear is per 100 tiles, not per leg.
- **Prices from the sim**, not the plan's placeholders: smack 800, coaster 1,200, cog 3,800,
  carrack 7,000; crews cut to match what two ports can actually trade.
- **Reputation at sea: no.** Ship arrivals feed a town's prosperity (as caravans do), not your
  standing (`sea.fleet_standing` false), so standing still means showing up yourself.
- **Section 8 extras**: fishing (a moored smack), ship names and a captain's log built; charters
  and shares in a voyage not built.

## 2026-11-29 (session 13): click to use, forgiving roads (by Claude)
- **Click to use, alongside E.** In a crowd E picks whoever is nearest, so a click on a
  townsperson or a service building walks up and opens that one. Same walk-up-then-act pattern
  as clicking a mob or a rock; townsfolk are followed as they wander. Only town folk and
  buildings for now; camp structures, pedlars and sites still use E.
- **Road speed by margin, not by tile.** Diagonal roads are staircases of tiles, so walking
  along one clipped the corners and dropped to off-road speed. Paved ground within 12 px (3/4 of
  a tile, 8 directions) counts. Tolls and build rules still use the exact tile.
- **Fill any window, UI at 1:1.** Stretch mode "disabled": no black bands, and the UI keeps
  its pixel size (crisp font, same size as at 1280x720). The world zoom is multiplied by window
  height / 720, so a maximised window shows the same country, bigger; spawn ranges and night
  sight stay as tuned. Minimum window 1280x720. Very high-DPI screens (4K) will show a small UI;
  a UI scale setting is the fix if that comes up.

## 2026-11-29 (session 13): name, settings, rocks (by Claude)
- **Name: Merchant's Mile** (Graeme's pick). Godot's user folder follows the name, so the dev
  save and settings were copied from "Pixel RPG (working title)" by hand. GitHub repo renamed
  merchants-mile and made private.
- **Settings in one panel** (`SettingsPanel`, tabs Sound / Display / Gameplay) shared by the pause
  menu and the title screen. Window mode replaces the old fullscreen tick (old "fullscreen: true"
  becomes borderless). Interface size is the root `content_scale_factor`; Auto picks whole numbers
  only (1, or 2 on a 4K screen) because the pixel font goes soft at 1.25x/1.5x, which stay
  selectable and say so. Sizes that don't fit the usable screen (less the taskbar) aren't offered.
  World zoom already follows the visible rect, so the country looks the same at any UI size.
- **Window mode is pushed only when it changes**, so maximising by hand isn't undone the next
  time any setting is saved.
- **Rocks, trees, bushes and cactus collide as an octagon** inset 2 px with 4 px corners cut, so
  two touching at a corner leave an 11 px diagonal gap (the player needs 10). Water and mountains
  keep full squares. The pathfinder still treats them as whole tiles, so click paths go round.
