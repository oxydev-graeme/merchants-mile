# Status

Update this at the end of every session: what changed, what's next, known issues.

## Current version: v0.4 "news" (2026-11-28)

### What works
- **World**: seeded procedural continent (192x192 chunks, 3,072 tiles square), 9 biomes,
  ocean edges, ~30 towns of 9 types, a road network connecting every town (with bridges),
  chunk streaming, ground + object tile layers.
- **Economy**: per-town supply/demand for 14 goods, hourly drift, prices react to your trades.
  You only know prices you've seen; the map and the market show your best known prices.
- **Market events** (`market_events.json`): shortages, bumper harvests, festivals, sickness,
  cold snaps, mine collapses. Up to 6 at once, a few new each morning, 2 to 7 days each. They
  change a town's production/consumption, so prices move through the normal maths. News reaches
  you in towns within 700 tiles; heard events show on the notice board ("News from the road"),
  in the journal, as rings on the map (green = glut) and as "(in demand!)" / "(glut!)" tags in
  the market.
- **Trading UI**: market tab (buy/sell 1, Shift 10, Ctrl max), cargo by weight (capacity 60).
- **Day/night**: 10-minute days, dusk/night tint, player lantern, town lamps.
- **Danger**: 5 mob types (wolf, ghoul, night hound, bog lurker, sand scorpion), spawn rules by
  biome and time, more at night, fewer near roads, none near towns. Chase/give-up AI. Sprint
  with stamina to escape. Optional melee (Space/click). Kills can drop pelts.
- **Death**: lose cargo, wake at the last town at 07:00.
- **Towns**: safe zones, inn (rest until morning), notice board.
- **Quests**: framework plus two types: Supply (bring N of a good the town needs) and Courier
  (carry a parcel to another town by a deadline). Daily offers per town. Journal (J).
- **Map** (M): biomes, roads, towns, you; hover/cycle towns for known prices.
- **Transport**: pack mule, camel, hand cart, ox wagon (`transports.json`), bought in a town's
  Stable tab, trade-in at 50%. +50 to +220 cargo; carts are slow off-road. Follows you around.
- **Sound**: synthesised placeholders for coins, steps, swings, hits, hurt, mob alert sting, kill,
  death, quests, dawn; day/night ambience loops that cross-fade. Real files drop into `audio/`
  (docs/AUDIO.md). F8 mutes.
- **Base building** (B): campfire, tent, storage chest, palisade, stone wall
  (`structures.json`), paid for with timber/stone/cloth/tools from your cargo. Ghost placement
  in front of you or at the mouse; X takes things down for half the materials back. Lit fires
  keep creatures out (5 tiles) and burn 6 h per timber (E feeds them). Tents sleep you until
  morning if the fire will last. Chests hold 120 weight and survive death. Camps show on the map.
- **Saving**: autosave on entering a town, F5/F9, continue on launch.
- **Art**: Codex rounds 1 to 4 are live: all terrain, buildings, player, 5 mobs with walk cycles, 15 icons (see ART_PIPELINE.md).
- **Tests**: 198 unit checks + 22 smoke checks, all passing (`tools/test.sh`). A test that
  crashes before its first check now counts as a failure.

### Next steps (suggested order)
1. **Playtest the loop** (Graeme): is hauling goods through danger fun? Do carts make the
   road/off-road choice interesting? Do the placeholder sounds help or grate? Tune
   `config.json` and `transports.json` by feel.
2. **Real sounds**: replace the synth placeholders (see docs/AUDIO.md for ids and specs).
3. **Caravan risk** (optional): mobs that target the animal, or losing it on death, once
   the base loop is proven fun.
4. **Playtest camps** (Graeme): is a fire worth carrying timber for? Is a chest depot between
   towns useful? Tune fuel hours, safe radius and costs in `structures.json`.
5. **Playtest market events** (Graeme): is chasing a shortage worth the trip? Are there too
   many or too few? Tune `market_events` in config.json and the multipliers per event.
6. **Gear and affixes** (`items.json`, `affixes.json`), with a smith tab in towns.
7. **More quest types**: bounty, escort, find a lost caravan, deliver to a specific NPC.
8. **Title screen and new-game options** (seed, world size).
9. Scale the world to ~1,000 chunks, then thread chunk generation if it stutters.

### Known issues / rough edges
- Mobs have no pathfinding, so a wall pins a chasing mob against it rather than routing round.
- You can wall yourself in completely (X takes a wall down again).
- Placeholder sounds are untested by ear (levels were checked numerically; see AUDIO.md to
  export and listen).
- The pack animal has no collision and walks through trees (it follows your exact trail).
- No title screen; new game = `godot --path . -- --new` (or delete the save).
- Mobs walk straight at you (no pathfinding); they can get stuck on trees. Fine for now.
- Mobs can overlap each other (no mob-to-mob collision).
- Town names are drawn in-world with a small default font; may blur at some zooms.
- Market rows don't show the per-unit price creep when buying 10 at once (the total is correct).
- Prices for the current town in "Best known elsewhere" exclude the current town by design.
- Market events ignore quests: a shortage doesn't post a supply notice of its own (supply quests
  already pick wanted goods from the market, so they often line up by accident).
- News only arrives in towns. Camping in the wild, you hear nothing until you next arrive.
- The exported build won't include unimported PNGs: open the project in the editor once before exporting.

## Session log
- **2026-11-28**: Project created. Godot 4.7.2 installed to `~/.local/bin/godot`. Built v0.1 as
  above. Codex art rounds 1 and 2 done and live.
- **2026-11-28 (session 2)**: v0.2. Pack animals and carts (Stable tab, speed on/off road,
  follower, save v2 with migration). Sound system with synthesised fallbacks and ambience.
  Town prompt moved under the player (it overlapped the log). Test runner now catches crashed
  tests. Codex art round 3 (transport sprites) done and live.
- **2026-11-28 (session 3)**: v0.3. Base building: structures.json, GameState Structures API,
  StructureLayer/StructureNode, BuildMode placement, Build and Storage windows, campfire safe
  zones (mobs, spawner, regen), tent rest, chests, map markers, 4 new synth sounds, save v3 with
  migration, `--build=`/`--place=`/`--open=build|storage` debug flags. Codex art round 4 (camp structures) done and live.
- **2026-11-28 (session 4)**: v0.4. Market events: `market_events.json` (6 kinds), `MarketEvents`
  system on `day_started`, Market modifiers (`production_now`/`consumption_now`), news heard in
  towns within range, News on the notice board and in the journal, map rings, market row tags,
  save v4 with migration, `--event=id[@I]` debug flag, 29 new unit checks + 1 smoke check.
  Map says "You are here." for the current town.
