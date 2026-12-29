# Status

Update this at the end of every session: what changed, what's next, known issues.

## v1.5.0 | The First Mile (2026-12-29)

Step 1 of the vault plan `Copper Finch and the First Mile`, built with its recommended answers. New games open with Copper Finch's loan, a tip from live prices, a stranded cart, a return load and an introduction to The Salt Road. "I know the road" skips it. Save v25 adds `player.finch`. Code in `src/quests/first_mile.gd` and `src/entities/finch_layer.gd`, words and numbers in `data/finch.json`. See [release notes](releases/v1.5.0.md).

- `tests/first_mile.tscn` checks 12 seeds, the whole path, the debt, the carter, saves and the real scene. Run it with `-- 1-100` for the full tip sweep or `-- scene` for everything except the tips.
- On seeds 1 to 100, 81 start with a trade and 19 with a delivery. The buyer is 134 to 478 tiles away by road (median 354, about 90 seconds on foot). Expected profit runs from 24 to 363 gold (median 124).
- Balance to watch: the median tip nearly covers the whole 150 gold loan in one trip, so the deadline rarely bites. Lower the tip's quantity or raise the loan in `data/finch.json` if testers never think about it.
- Next: watch three to five new players before starting the rivalry (step 2, planned as v1.6). Regard, Finch's purse, the journal page and the story beats are not built.

## v1.1.0 | The Living Village (2026-12-19)

Residents walk to work, visit the market and shelter from rain. Meet them inside town buildings, listen for price leads at tavern tables and inspect stock on display. The home and ten service interiors share continuous walking, diagonal input and click paths. Expeditions use the same controls. Save format remains 24.

Run `bash tools/test.sh` for the release checks, including the interior and village scenes. See [release notes](releases/v1.1.0.md).

## v1.0.1 | Woodland graphics pass (2026-12-19)

New tree silhouettes, terrain, ground detail, animals and seasonal shading share the HD grid. Wind moves crowns by whole texels. The title has a new riverbank, framing and compact menu layout. HUD meters and shortcut hints have higher contrast. World scale, collisions and save format are unchanged.

Run `test_woodland_art` for frame and pickup sizes. For visual comparisons use seed 4242 at noon, `tp 2168 1533` for pines and `tp 2152 1526` for grassland. Check the title with and without saves before the next release.

## v1.0.0 | Merchant's Mile (2026-12-18)

- Release builds for Windows and Linux x64 use Godot 4.7.2. Save format stays at 24. See [release notes](releases/v1.0.0.md).
- A purchase preview shows hiring cost, current materials and wages, break-even batches and warnings for unprofitable sites. Brewery wages are 2g per batch and weavery wages 6g. In the 40-day seed 4242 check with a funded business at every town, 8 of 43 breweries and 20 of 43 weaveries recovered setup costs, compared with 6 and 39 before tuning. Results vary by seed, local stock and trade.
- Site prompts and discovery reuse candidates until the player changes chunk or a wreck appears. The accounts page skips copying the complete ledger when no filter is active. Run tools/release_check.tscn headless to repeat the site and workshop checks.
- The 30-day route simulation on seeds 1, 2 and 3 averaged 144 gold/day using known prices and 85 on a fixed loop. The omniscient strategy averaged 1796. It is an upper bound, not a player target.

## v0.26 development build | People and Promises (2026-12-18)

- After a favour, choose Promise in conversation. Each resident has one optional unpaid request with an inclusive deadline. Keeping it improves emergency cash aid. Late delivery requires one extra unit to restore trust. Further errands preserve the outcome.
- J > Community lists friends, deadlines, relationship history and personal stories. J > Legacies shows the earliest open promise. Each friend can host one story. The Night Bell and The Seed Tin unlock after keeping or repairing a promise. Their permanent endings change local road risk or grain supplies, or pay once.
- Save v24 preserves earlier contacts and stories. Requests, dialogue and rewards live in data/legacies.json. See docs/COMMUNITY.md for details. Preview with --shot and --open=friend or --open=promises.
- Next planned milestone is v1.0. Playtest the two-day deadline and the combined effect of road protection and market supply before release.

## v0.25 development build | Uncharted Lands (2026-12-18)

- M then A opens the Atlas. Select a discovery or known island port to centre the map. Blue dashed lines mark traversed passages.
- Press E again at a searched ruined tower to enter a seeded maze. Pairs of towers share one chest and a two-way passage. An unpaired tower has a chest only. The far tower retains its own surface loot.
- Searched island wrecks offer a skiff to a small walkable islet. Light both shore beacons during one visit. Personal shipwrecks never offer this trip. Both excursion types pause the surface world and return you to the entrance on Esc. Islets are separate scenes reached from existing islands. World generation and sea lanes are unchanged.
- Save v23 stores progress under sites. Rewards and names live in data/travel.json. For previews use --open=cave, --open=islet or --open=atlas with --shot.
- Next planned phase is v0.26 People and Promises. Playtest how shortcuts affect the value of long overland routes.

## v0.24 development build | Merchant Dynasties (2026-12-18)

- Traders > Company lets you name a firm, open one permanent workshop per town, hire a named worker and pause or resume production locally. The company ledger shows setup costs in net earnings and tracks rival operating profits separately.
- At dawn a brewery converts grain to ale or a weavery converts wool to cloth through the local market. Workers skip shortages, losses and unaffordable orders. Experts can make a second batch after five successful shifts. Copper Finch gets first choice on even days and makes at most one batch per site each day.
- Save v22 adds player.company. Rules live in data/travel.json and src/economy/company.gd. Preview with --open=traders --page=company --gold=500 in screenshot mode.
- 75 focused checks and gameplay smoke passed. Long-run returns and competition still need balancing. Next planned phase is v0.25 Uncharted Lands.

## v0.23 development build | Hearth and Home (2026-12-18)

- Existing room owners can enter their home through the town inn. The indoor view uses the paused trade window. WASD or arrows move the player, E interacts and Esc returns to the inn. Rest explicitly advances the clock.
- Room, townhouse and estate use the same floor plan with different finishes, storage and harvest multipliers. All use the inn entrance. No new outdoor building footprints. Furniture placement checks access to all four stations and the exit. Durable cargo keeps average purchase cost in the local chest. One relic can be displayed per home.
- Cook, smoke fish, adopt Pip, hire a caretaker or grow an orchard. Harvest work stops without enough cash or storage. Pip follows the player and can stay indoors. Companion behaviour is visual only.
- Save v21 retains v20 rooms and crops. New fields default to the original room tier. Rules live in data/travel.json and src/world/home.gd. For previews use --shot with --open=home, --open=home --estate --page=grounds or --dog --walk=right.
- The focused rerun passed 126 checks including movement, room entry and exit, upgrades, storage, cooking, caretaker costs and reloads. Gameplay smoke and Legacy checks passed during development. Long-term upgrade economics and larger decoration collections still need playtesting.

## v0.22 development build and first v0.23 feature (2026-12-18)

- v0.21 Fortunes and Relics. Taverns offer one free chart at a time to the nearest unsearched tower by straight-line distance. The golden X on M marks it even in fog. Charted towers guarantee Rare or better. All towers and some wagon wrecks and abandoned camps yield seeded equipment. A player's sunken cargo never generates a relic. I > Relics holds one equipped kit and one charm plus the collection. Capacity checks protect swaps.
- v0.22 The Four Seasons. Each season lasts ten days, starting with spring. I > Calendar lists the production and consumption multipliers applied at each hourly tick, including skipped time. Each fair adds daily demand of three units per market depth for each listed good. Weather uses seasonal lighting, autumn leaves and winter snow in place of rain. Fair effects are economic. Snow does not change collision or freeze rivers.
- v0.23 first feature. Buy a room per town through the inn. Its private garden takes one grain or herbs. Harvest five grain after four growing days or three herbs after three. Autumn grain and spring herbs yield two extra. Winter pauses growth. Partial harvests wait for the player. The v0.23 entry above covers the completed indoor view.
- Save v20 adds rooms, relics, equipment and an optional treasure target under player. The calendar derives from the existing clock. Content and tuning live in data/travel.json. Preview with --shot plus --open=relics, --open=calendar --day=24, --open=inn --garden --day=21 or --day=34 --cmd="weather rain".
- Verification during development included 5,800 focused checks, campaign and gameplay smoke. A later 41-check run covered charts, gardens, map, tavern and save behaviour, followed by another passing smoke run. Counts overlap. Multi-year economic balancing and playtesting chart accessibility are still open.

## v0.20 development build | Light and Atmosphere | 2026-12-18

Dawn is rose coloured and dusk turns amber. Occupied windows spill light onto streets, lamps flicker and quay lanterns reflect offshore. Shoreline foam moves in bands. Rain follows gusts and draws rings on open water. The sky and local lights follow the clock.

Storm flashes have an 8% chance to attempt ignition on nearby grass, hills or forest floor. Wind favours eastward spread and rain reduces spread and burn time. Roads, cleared tiles, town grounds and a two-tile buffer around structures block ignition. Each fire can reach 12 tiles over at most 18 seconds, with 30 seconds of cooldown. Fire is cosmetic, does no damage and clears on reload. Tune the wildfire section of data/config.json.

## v0.19 development build | The Living World | 2026-12-18

Residents favour the market in the morning and at lunch, work streets during the day and the inn in the evening or during storms. They use existing walk points. Watch the workbenches from 07:00 to 18:00. Rabbits graze and flee nearby movement. Loaded traders and independent owners pull carts. Fleet ships appear while under way.

Successful daily Salt Road and Free Coast transactions mark the day in the existing legacy record. The visible cart and coaster leave at 06:00, stop at noon and return between 14:00 and 20:00. This timetable illustrates the dawn transfers without trading a second time. The journal shows the stops. Public freight has no extra cargo interactions.

OpenGL preview arguments for seed 4242 with --shot include --freight=road --hour=10, --freight=sea --hour=9, --cmd="find port" --hour=20 and --cmd="tp 2152 1510;weather storm" --hour=19 --strike. The last forces a local ignition attempt for screenshots only.

Focused runs passed 391 checks across town layout, weather, fire, clearing and settlements, then 118 checks covering the final carter and ship movement, traders and weather. Counts overlap. Gameplay smoke and campaign checks also passed. Long-session frame timing still needs profiling.

## Working tree after v0.18.1 (2026-12-18)

- Save v19 adds permanently cleared tiles. Carry a scythe from any market and press R to cut a 3x3 patch around your feet, also while building. Loose goods are collected up to capacity. Harvest plants before clearing if you want their yields. Trees, rocks, structures and roads are protected.
- New world accepts a seed or a blank for a random start. Retiring creates a separate illustrated entry under Chronicles on the title screen. Each retirement writes its own local JSON file, independent of the eight playable slots. Existing retirements have no archive until recorded by this build.
- Salt Road now scores the approach and return journey by connected road length. It prefers fishing ports and farming villages, checks salt and grain, and verifies a road to the mainland harbour. A regular harbour can host the yard when fishing ports are missing. On return, look for the smoking rack or loaded cart beside the market.
- Traders can select Trader's choice at a road stop. This uses remembered destination stock and the same margin threshold as ships. Missing quotes can result in empty trips. Independent traders retain their proceeds. The journal shows cargo and purse changes per stop. Earlier reports opens the existing bounded log (five reports by road, eight by sea).
- Reproduce the route check with Godot headless and res://tools/coast_sweep.tscn. Seeds 1 through 100 found one failure, 53. After the harbour fallback, 53 passed separately (456 road tiles) and both campaign branches passed on 4242, 1, 53 and 2. This checks the road graph, not walking collisions or elapsed play time.
- res://tools/history_benchmark.tscn measures synthetic histories including disk and world regeneration. Full save/load in ms for 1k, 10k and 100k rows was 9/3198, 60/3221 and 436/3864 in one concurrent test run. At 100k rows opening Accounts took 202 ms and paging 13 ms.
- The broad run passed 7,170 checks during development. Later targeted runs covered automatic trading, guidance, sea and community (99 checks) and the expanded Legacy scenarios. OpenGL previews checked seed entry, archive, trading reports and both yards. Use --shot with --yard=smokehouse or --yard=depot for the market previews and --open=records for the journal.
- Outstanding validation includes actual travel to the first change (target 20-30 minutes), player discovery of Personal, natural trial margins, low-demand settlement growth, long-running independent routes, night combat with a cart and intermittent stalls on real saves. Check landmark accessibility and buyer routes separately. The original v0.12 lists below are historical.
- Further design work includes conflicting Atlas clues and a traversable discovery, richer promises, escorts and missing caravans. World size remains fixed. The archive uses existing item art and a short account of the ending.

## v0.18.0 "Market Atlas" (2026-12-16)

- Town reports show illustrated buy and sell grids, dated quotes and event banners. Journal, workshop and warehouse rows use the same goods art.
- At 2x zoom the map samples nine points per chunk and draws river courses under the fog. Preview with `--open=map --cmd=reveal --mapzoom=4 --event=shortage`.
- Bundles the milestones since the v0.12.0 public release. Save format stays at v18.

## Current work (2026-12-14)

- Added The Brass Key and The Last Bolt. Talk to a friend through Personal, then follow J > Community. Two residents, four permanent endings, optional paid help, later greetings and town effects. See [Community](COMMUNITY.md).
- Save v18 adds story records. Existing contacts, businesses and rescues carry over. Playtest the visibility of Personal and the long-term value of the dispensary and apprentices.
- The broader run passed 7,165 checks plus smoke and Legacy. After the middle chapters and binding stories at first conversation, 86 focused checks passed. Inspected both dilemmas, the approach and confirmation screens and the journal on Vulkan.

## Merchant relief (2026-12-14)

- Established cloth merchants remember the stall you funded when you need help. After three batches they offer 40 gold instead of 25. The Community page shows the amount before acceptance. Healing still takes priority and each friend can help once.
- Uses existing sales and rescue records. No save changes. Passed 7,148 unit checks, gameplay smoke and Legacy tests using an isolated profile. Inspected the rendered offer in Ironmoor.

## v0.17.1 "Campfires" (2026-12-13)

- Animated pixel flames and rising sparks over the stone ring. Flames disappear at burnout and restart with fuel. Sfx reads ignition variants and the positional loop on a low-priority worker. The scene attaches audio on the main thread when ready.
- Build controls are reused. Inventory changes skip hidden market repricing. Placement adds the fire to the safe-zone index directly. Placing a structure does not trigger an autosave.
- Profiled a copied slot 3 with audio on after visiting a market. Placement fell from about 23 ms to 1.2-1.5 ms and menu opening from 15 to 2 ms. The reported multi-second stall did not recur during profiling. Look for Slow placement and Slow frame after placing in godot.log for delays above 50 ms.
- Verified 139 focused checks and gameplay smoke. Inspected multiple rendered flame frames and confirmed three ignition variants and one ambient fire loop loaded. No save changes.

## v0.17 "Living settlements" (2026-12-13)

- After four market days, build a family cottage with B. Plan the next profession and name the settlement under J, Community, Manage. E beside a cottage opens the market. See [Living settlements](SETTLEMENTS.md).
- Four households can grow to twelve residents. Cottage doors connect to the founding chest by permanent streets. Families source materials and export surplus through their neighbouring town.
- Save v17 retains existing village progress. Verified 109 focused checks, the gameplay smoke test and Legacy suite. Inspected the settlement, market and build screen in a seeded test world. Longer-term production balancing still needs playtesting.

## v0.16.1 "Local colour" (2026-12-13)

- New seeded ground details across nine terrain types. GroundFlora builds a shared 150-tile pixel atlas on first use. ChunkManager streams the decorative layer with the ground. Tall stems move with the wind and wavelets glint.
- TownTrim draws a stone border, compass inlay, local banners, bunting, market crates, hedges, window boxes and washing lines. These are visual details only. Tune the palette and density in data/config.json under scenery. No save changes.
- Verified 282 focused checks plus gameplay smoke. Compared matching screenshots for seed 4242 at noon in Ironmoor, nearby woodland and Hartbridge.
- Resolved both Hartbridge geometry errors. Godot lost 24 collision results when merging disconnected scenery shapes. The object layer now keeps one physics cell per tile. Ground batching is unchanged. The new test_hartbridge compares all 12,544 tile centres across 49 chunks on seed 4242. Zero mismatches after the fix. Repeated the in-game teleport with a clean log.

## v0.16 "Community" (2026-12-13)

- Open J and select Community. Sponsor residents, accept one-time emergency aid, release experienced road traders, dedicate a harbour granary or open Market Square to travellers. See [Community](COMMUNITY.md) for requirements and trade-offs.
- The carter remembers the yard decision through the finale. Publishing the atlas brings competing shipments. The founder's chronicle includes community outcomes. Free Coast guidance covers the next action, chapter goal and optional projects after completion.
- Save v16 adds public works and independent routes. Earlier saves keep contacts and story outcomes. Older published atlases now attract rivals.
- Inspected the Journal and confirmation flow using a copy of slot 3. The full run passed 7,097 checks plus smoke and Legacy suites. A separate run passed 163 focused checks after the last changes. Further playtesting should assess shop output and the long-term viability of trader-owned routes.

## v0.15.1 "Familiar faces" (2026-12-13)

- Complete a resident's errand and visit again for a personal greeting, market news or another request. Both ends of a delivered letter remember you. Completing a job prevents repeating that same offer today. Active errands and Salt Road dialogue retain priority.
- J shows the nearest accepted deadline and the tracked Legacy step. Quests and trading house lists people helped, their towns, favour counts and last memories.
- Save v15 keeps one record per resident in GameState.contacts. Earlier saves start with an empty list because individual hand-ins were not recorded.
- Verified 50 targeted checks, Legacy and smoke suites. Inspected both journal pages and resident dialogue using a copied v14 save and sample favours. The torch smoke check now waits for physics updates.
- Next story work could connect repeat favours to specific decisions and help during crises.

## v0.15 "Accounts" (2026-12-13)

Market search and sorting, journal cashbook, and tracked Legacy guidance. Save v14 starts recording transactions on upgrade. See [market handoff](MARKET_HANDOFF.md) for controls, accounting assumptions and verification.

Accounts follow-up (2026-12-13). Cached filter totals and distinct menu names. See the market handoff for the 100,000-entry benchmark. With isolated writable APPDATA, 7,053 unit checks, smoke and Legacy suites passed. The new paging test passed six checks separately. Inspected a trader hire and remittance in the journal.

### Pikebridge passage fix (2026-12-13)

Some coasts have no room for a harbour master. Press E at the quay or open the market stall and choose Harbour. Port markets also offer the other local maritime services unlocked by town growth. Existing worlds keep their layouts and saves. Verified on a copy of seed 887078, isle_2, sailing to Ravenfield with a hand cart. The Pikebridge, town services and sea tests passed 52 checks.

See [Going forward](GOING_FORWARD.md) for proposed story milestones. Its version numbers overlap shipped updates. Track progress by feature. Recurring residents and clearer short-term journal goals remain candidates for the next story update.

## v0.14 "Town ledger" (2026-12-13)

- J opens the journal. **Town ledger** shows known towns, progress to the next reputation rank, credit and debt, local production and needs, known notices, heard events and remembered prices. Select a good to compare towns by selling price. The HUD displays standing in town and a row of hotkeys.
- Sales fill local supply notices automatically. Accepted work has priority, then urgent offers, then daily offers. Partial sales persist until the notice expires. Sale proceeds count toward the promised total. Accept a job to keep it beyond today's board until its deadline.
- Towns have connecting streets, extra building lots and junctions for villagers. Building clicks mark the actual click while routing to the door. Clicking outside pause resumes. Wilderness props have seeded silhouettes, clustered ground details, ferns, mushrooms, shale and cairns.
- Q dodges in the movement direction or steps back. It costs 25 stamina. Enemies telegraph attacks with orange arcs and have different windups. Three connected hits within one second of each other produce a stronger third strike.
- Save v13 stores daily and event offers. Arrivals snapshot on the game thread and serialize and write on a low-priority worker. See [the v0.14 handoff](TOWN_LEDGER_HANDOFF.md) for test results, profiling and outstanding playtesting.

## v0.13 "Merchant Legacies" (2026-12-13)

Open J for three optional stories. The Free Coast links a farming village, fishing port,
mainland harbour and island. The Last Atlas follows three landmarks. A Town of Our Own
turns a camp into Market Square. Quests, news and trading records have their own journal page.
Save v12 migrates existing worlds without starting a story. Start with
[the implementation handoff](LEGACIES_HANDOFF.md) for coverage, limitations and next tests.

## v0.12 "Ports and shipping" (2026-12-01)

### What works
- **Scenery clearance**: smaller collision shapes let you steer between adjacent rocks and
  bushes and closer around tree trunks and boulder bases. The player collides at his feet
  with a 6 by 4 px box.
- **The sea** (session 17, from the vault plan "Ports and Shipping", all recommendations taken;
  save v11). Code in `src/sea/`: `SeaGen` (world-gen stage), `Harbour` (the quay), `SeaLanes`,
  `Ports` (runtime), `Fleet` (your ships). Everything below is greybox until Codex draws it.
  - **Ports**: every coastal town has a harbour quarter: a quay road down to the shore, a plank
    pier, and buildings round it shown by level: harbour master (jetty: any coastal town),
    warehouse (harbour: band 2+, a fishing port once grown, harbour towns and islands from the
    start), shipyard (harbour towns, band 3+), customs house (band 3+). New town type
    **harbour town** (rope, tar, salt); 1 to 3 per world, one on the coast nearest each island.
  - **Sea lanes**: A* over sea chunks between pier tips, Kruskal plus extras, capped at 2,600
    tiles (3,900 to an island) so nothing sails round half the continent. "Coastal" lanes (little
    open water) are the only ones a smack or coaster may sail. Shown dashed on the map once you
    buy a harbour master's sea chart or sail them; ports have a blue ring.
  - **Islands**: 3 to 6 per world raised out of open sea, each with an island port (island port:
    coffee, dyes; pearl isle: pearls, amber) that wants grain, timber, cloth, tools. Each has a
    lane to a mainland port selling passage from day one, and a wreck on its beach.
  - **Passage** (Harbour tab): a timetable (1-2 sailings a day per lane, 2-3 from port cities),
    fare by distance, freight by weight, a fee for your animal or leave it in the harbour stable
    (3 a day). Booking fast-forwards to the sailing and through the voyage; one event card at most
    (storm, pirates: pay or run, becalmed, fair winds, stowaway, sick sailor, a bottle with a
    rumour of a wreck or cove). Port cities charge import duty by value (10%) and may search for
    contraband; you can insure the cargo there, or land it into bond.
  - **Ships** (Shipyard tab, Trusted): smack 800, coaster 1,200, cog 3,800, carrack 7,000
    (ships.json). A ship is a hired trader with `"kind": "ship"`: route of 2-4 ports, a purse,
    crew and mooring paid daily, marines, insurance (Customs tab), hull that wears by distance
    and in storms, mended at any shipyard she calls at from her purse (then yours); a captain
    with no money to mend her moors rather than sink her. She can sink (storm on a bad hull,
    rarely pirates): her cargo washes up as a wreck site. **Captain's choice** orders fill the
    hold with whatever the next port is known to pay for (a 700-unit hold can't be filled from one
    good: market depth). Sail on your own ship for free, animal included, and land quietly on a
    beach at night past a customs house. A smack moored with no route fishes.
  - **Warehouses** (Warehouse tab): rent by the day at any harbour; ships told "use mine" unload
    into it and load from it. **Bonded warehouse** at port cities: no duty until goods leave it.
  - **The sea comes alive**: market events merchant fleet (tea, porcelain, indigo cheap; buys
    local goods dear), harbour closed, fish run. 1-2 pirate coves raise sea danger nearby; a port
    city's notice board can post a **pirate bounty** (new mob: pirate) that clears the cove for 10
    days. **Lighthouses** (Harbour tab, Honoured): cut storm and night risk on lanes round them.
  - Console: `find port`, `lanes`, `sail <port>`, `ship <class>`, `fleet`, `sink`, `chart`.
    Shots: `--open=harbour|shipyard|warehouse|customs|voyage`.
- **Save slots** (session 16): up to 8 saved games side by side (`user://save_N.json`; the old
  `save_1.json` is slot 1, so nothing to migrate). Title: Continue (newest save), New world (first
  empty slot; when all 8 are full, pick one to replace), Load game (newest first, Delete asks twice).
  Esc menu: Save game (this slot), Save to another slot (then carry on from there), Load game.
  Autosaves, F5 and F9 use the current slot. `--new` starts in an empty slot. Each save carries a
  `summary` (town name) for the list; older saves show without one until saved again.
  `--open=load|save_slots` for shots.
- **HD graphics and real sound** (session 15, v0.11 in progress): all world art redrawn by Codex
  at 1.5x density in `art/hd/` (24 px per tile; engine draws it at the same world size via
  `HdTexture` and 2/3-scaled tile layers, so no gameplay change). Terrain borders get edge shading
  (`blend.edge`, per-tile `"edge"`): a worn, shaded verge on roads, wet rim and foam line on sand.
  Sounds replaced with CC0/CC-BY recordings (`audio/CREDITS.md`): random variations per id,
  footsteps by surface (tiles.json `"step"`), creature-specific alerts, thunder delayed by
  distance, a rain loop under the weather, positional campfire crackle. Musical cues still synth.
- **Detail and randomness** (session 15): seeded ground decals (road cracks, puddles, wheel ruts,
  cracked and mossy cobbles, leaves, toadstools, shells, bones, lily pads...), bridge rails, shoreline
  foam and water glints, wind sway on trees and grass, chips/dust/ripples/kicked-up leaves, chimney
  smoke, glowing windows at night, random roofs and clothes, random prop shades, birds that take off,
  falling leaves, butterflies, fireflies, cloud shadows, distant animal calls, HD rain, new icons,
  Pack items and ground pickups. See ART_SPEC "Detail and randomness".
- **Route sim** (`tools/route_sim.sh`, session 14): headless bots play the real economy for N
  days and compare strategies. First results (3 seeds, 30 days): see "Sim findings" below.
- **Market buttons stay put** (session 14): every market column has a fixed width and the
  buttons have fixed labels (Buy, Max next to the buy price; Sell, All next to the sell price).
  What a button would do ("Buy as many as you can afford and carry: 36 for 722 gold...") shows
  in the footer line while it's hovered or focused. Smoke-tested: a trade moves nothing.
- **Plain-English standing**: "Your standing here: Stranger. 15 more reputation to reach Known."
  on its own line, with a tooltip on how reputation is earned and what each rank gives. Town size
  reads "a village (0 of 60 prosperity to grow into a town)".
- **Rain splashes stay on the ground** where they land instead of sliding with the camera.
- **Town buildings** (v0.10): every service is its own building round the square: market stall,
  notice board, inn, tavern, smithy, trading house (Traders), workshop yard (Workshop), and a stable
  where the town sells animals (else that lot is a house). Press E to enter, then E to use the counter or leave at the door.
  Gold name tags float over nearby buildings. Outdoor market stalls and boards open directly. Art from Codex round 12 (smithy, stable, trading house, workshop
  yard, steel tools, swords, letter); `"stand_in"` in visuals.json covers any future building.
- **Townsfolk**: every villager has a name. E beside one: a line of chatter (a price heard on the
  road, the weather, the country; data/chatter.json), or an **errand** (quest template "errand",
  never on the board): fetch a few cheap goods for them, or carry their letter to a named person
  in another town. The person you owe shows a gold "!" over their head in their town (and the
  town gets a "!" on the map); talk to them to hand it over.
- **Tools and weapons have tiers and wear** (`Gear`, goods.json "gear"): iron axe/pickaxe (60
  uses), steel ones (2 hits per swing, 160 uses), sword (+8 damage) and steel sword (+18). The
  best in your pack is used; it breaks when spent. New **Smithy** tab: mend (gold), buy a sword,
  reforge iron into steel (gold + iron ore). Steel and swords aren't market goods.
- **Danger by region, no player level** (`Danger`; see DECISIONS.md): 1 (Tame) round the starting
  town to 5 (Deadly) on the far side, +1 in swamps and mountains. Creatures there have more health
  and damage (speed capped at +10%, so you can still run), drop more, are tinted redder ("Fierce",
  "Dire" at 4 and 5), and more come out at night. Ruins and wrecks out there hold more gold. Shown
  in the HUD ("Wild country") and on the map.
- **Trees and rocks grow back**: felled trees after 10 days, mined rocks after 30, never in sight
  of you or under something you built (config "regrow").
- **Zoom**: mouse wheel zooms the game view (2x to 5x in 0.5 steps, remembered in settings). On
  the map: wheel or +/- zooms, drag pans, C centres on you, 0 shows it all.
- Rain splashes on the ground; the console log scrolls (wheel, PgUp/PgDn) and keeps 400 lines; a
  second click while the walk marker fades no longer hides the new marker.
- Console: `errand`, `danger`, `zoom <n>`.
- **Perishables** (v0.9.1, save v9): fish (4 days) and berries (3 days) lose value as they age
  in the pack, from full price to 25%, then go off and are thrown out. Smoked fish keeps. Ages
  follow goods into chests and onto the ground. Market rows show "12 (yours 7)"; the Pack says
  how old a lot is and when it goes off. (Built without Hunger and Thirst, at Graeme's request.)
- **Tolls and fords**: every road bridge has a keeper's hut and charges 0.1 gold per unit of
  cargo weight (free with an empty pack); cities (size band 3+) charge 0.15 at the gate, waived
  when Honoured. Can't pay: you're turned back. The back way: 1-2 fords per river, well away
  from bridges (slow: half speed, slower with wheels; off the road, where creatures are thicker),
  or into a city across the fields (the watch may catch you: double toll and a search).
  Keepers search 35% of the time; contraband is seized with a fine and lost standing.
- **Map fog**: the map starts hidden and fills in within 40 tiles of wherever you walk; only
  towns you know of show. A tavern sells the local map (40 gold + 10 per size band; reveals 640
  tiles round the town, once per town). Toll bridges (coin) and fords (blue tick) are marked.
  Old saves open with 160 tiles round each visited town revealed.
- **Smugglers at camps**: after dark, a smuggler may sit at one of your lit campfires (55% of
  nights per fire, a pure function of seed, night and tile) selling brandy, silk or tobacco at
  55-75% of their worth. Markets won't touch contraband; tavern keepers buy it under the counter
  (Tavern tab, up to 12 units per town per day, more in cities, ports and mining towns).
- Console: `find ford|toll`, `toll`, `smuggler`, `age <good> <days>`, `fog [clear]`; `reveal`
  also lifts the fog. `--open=smuggler` for shots.
- **Rare finds** (v0.9): herb patches (forests, meadows, hills, swamps; gathered by hand, regrow
  in 4 days), glowcaps (swamps and deep woods; shut by day, picked only in the dark, and they
  glow), crystal outcrops in the hills (pickaxe, 6 hits, gems). No town makes them; monasteries,
  cities, bazaars, forge and weavers' towns pay over the odds. New workshop: the apothecary
  (herbs into medicine).
- **Places in the wild** (save v8): ~140 ruined towers, wayside shrines, wrecked wagons (beside
  roads) and abandoned camps per world, from their own RNG (towns and roads don't move). Walk
  past one and it's found (message, diamond on the map). E searches it once: goods pop out,
  plus some gold. A ruin searched at night wakes two ghouls. A shrine heals you fully and
  restores stamina, once a day, and its lamp glows at night.
- **Bounties**: a notice-board quest. A pack (wolves, scorpions, or night creatures that only
  come out after dark) harries one of the town's roads; its lair is a red cross on the map. Kill
  N there and come back. The pack keeps topping up near the lair while the bounty is open.
- **Weather**: clear, overcast, rain, storm, fog in 6-hour spells, a pure function of the seed
  and the hour (nothing saved; the first day is always fair). Rain and storms bog carts down off
  the road and cut how far creatures see; storms darken the sky and flash with lightning
  (synth thunder); fog only in the small hours and mornings, hiding you and them. No rain in the
  desert. Shown in the HUD clock line.
- Codex rounds 10 and 11 delivered: forge, loom, brewery, smokehouse, apothecary, smoked fish,
  a blue-hooded hired trader with a walk cycle, the four places (with searched wreck and camp),
  herb, glowcap and crystal tiles, and herbs, glowcap and gems icons and Pack sprites.
- Console: `find ruin|shrine|wreck|abandoned_camp`, `find herb_patch|glowcap|gem_rock`,
  `find lair`, `bounty`, `weather <id|auto>`.
- **Prices go stale** (v0.8, save v7): every known price carries the hour it was seen. The
  market's "Best known elsewhere" says "3 d ago" and fades; past 4 days it shows a range
  ("~28-40"). Map towns fade from yellow to grey as your prices age.
- **Urgent notices**: a shortage, festival, sickness, cold snap or mine collapse posts an urgent
  supply notice in that town (better pay, deadline = the end of the event). News lines say so.
- **Standing per town**: Stranger, Known, Trusted, Honoured, earned by trading (capped per day),
  quests and supplying shortages; lost by failing quests or paying late. Known: a slightly
  better spread. Trusted: credit at the market (pay within 5 days; Repay in the town window) and
  first refusal on a few units in a shortage. Honoured: a plot in town, quests pay 25% more.
  Shown in the town window header, the map and the journal.
- **Towns grow and decline**: prosperity rises when goods a town uses are sold into it (by you
  or your traders) and with quests, and fades daily. A town moves up to two size bands (village,
  town, city, great city): more houses further out, longer streets, a bigger market, more notices,
  a stable once it's a city. Nothing already built moves. Never below its starting size.
- **Workshops**: forge, loom, brewery, smokehouse. Build at a camp (B) or on a town plot
  (Workshop tab, Honoured). Load inputs from your pack; it works while you're away and holds
  up to 12 output. New good: smoked fish.
- **Hired traders** (Traders tab, Trusted): a route of 2-4 towns, what to buy and the top price
  at each stop, a stake, optional guard. They walk the roads (you can meet them; blue dots on
  the map), trade through the real markets, refresh your prices for each town they visit, send
  profit home, draw wages, and can be robbed on night legs. The journal is the trading house:
  status, profit a day, losses, Dismiss.
- Console: `wait <h>`, `standing <n>`, `grow <band>`, `prosper <n>`, `hire`, `find trader`.
- **Towns** (v0.7): generated layouts (`TownLayout`): a cobbled square, 2 to 4 streets along the
  roads, 10 to 30 buildings (inn, tavern, three kinds of house) round the square and down the
  streets, barrels/crates/benches/planters/haybales by the doors, lamps spaced 8 tiles apart
  (no more wash-out), villagers walking between the square and the streets (most go in at
  night). Size by town type (hamlet to city). Safe zone covers the streets.
- **Tavern** tab: a drink (3 gold) refills stamina and tells you a rumour: unheard market news
  or a nearby town's prices. Three rumours a day.
- **Pedlars**: 8 lone traders walk the roads town to town, resting in squares. E to trade:
  they sell what was cheap where they set out and buy at a cut of the next town's price.
- **Big trees, boulders, crags** (`props.json`): y-sorted, canopies fade when you walk behind;
  forests are dense clumps of oaks and pines but always walkable; hills have boulder fields;
  mountains have crags. Rocks, trees and grass come in clumps instead of evenly.
- **Mining**: carry a pickaxe (new good: forge towns make them, mining towns want them) and strike
  a rock (3 hits) or boulder (6) with Space or a click: stone, sometimes iron ore. Mined rocks
  stay gone (save v5).
- **Felling** (v0.7.1): carry an axe (forge towns make them, logging camps want them) and chop
  a tree: oak 6 hits (2-4 timber), pine 5 (2-3), small tree 3 (1). Chop/fall sounds are
  synthesised; axe art not drawn yet.
- **Pack follower** glides behind you at every speed (the ox wagon used to stop and lurch).
- **Things on the ground** (v0.7.2, save v6): everything you break, fell, pick or kill drops its
  goods on the ground; they fly into your pack when you come near (with a soft blip), stay put
  if it's full, are saved, and rot after 2 days. Felled trees topple away from you and leave
  their logs along the trunk.
- **Foraging**: berry bushes in meadows and forests. Space picks one (no tool), it shows bare
  for 3 days, then fruits again. Berries are a cheap light good (cities want a few); they're
  meant as food for hunger (planned: vault note "Hunger and Thirst").
- **Market Max / All** buttons: buy as many as you can afford and carry, sell all you have.
- Console: `drop <good> [qty]` (on the ground beside you), `strike [n]` (swing at the nearest
  tree/rock/bush, tool lent).
- **Rivers**: ~18 per world from the hills to the sea (or a lake), impassable except by the
  bridges where roads cross: straight plank decks, rotated for east-west crossings.
- **Debug console** (` or F1): tp to a town or tile, find a biome/bridge/pedlar, give, gold,
  time, god, mobs, reveal. `--cmd=` and `--zoom=` for screenshots.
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
- **Day/night**: 10-minute days, dusk/night tint, town lamps. A screen vignette (`Vignette`)
  is gentle by day and closes in hard at night; a torch, a lamplit town or a lit campfire eases
  it back (`config.json` "vignette"). Without a torch you have only a faint glow at your feet.
- **Soft biome edges**: higher-priority ground (`"blend"` in tiles.json) spills ~5 px over its
  neighbours with wobbly edges, round outer corners, filleted inner corners and a 1 px dithered
  rim, cut from the terrain's own texture (no extra art). Coasts, forest edges, ponds and
  diagonal roads no longer stair-step. Tuning in `config.json` "blend".
- **Movement**: eased (exponential accel/decel, `player.accel`/`decel`); 8-frame player walk
  cycle that advances with distance walked, so feet don't skate; footsteps fire on the footfall
  frames; dust puffs when sprinting off-road.
- **Click to walk**: left-click the ground to walk there by A* (`Pathfinder`: terrain, trees,
  rocks, solid structures, town buildings), with string-pulled smooth paths, an ease-in at the
  end, a destination marker, and drag-to-steer. Click a creature to walk up and strike it. Any
  movement key cancels. Space still attacks; click places in build mode.
- **Torch**: a cheap good (0.5 weight) every market stocks; logging camps and ports make them,
  mines use them. T holds one up (only if you have one in your pack): a flickering warm light,
  drawn in your hand per facing, but creatures see you from 1.3x further at night
  (`torch.mob_sight_mult`). Selling or losing your last torch puts it out. Saved as
  `player.torch_lit` (no migration needed).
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
- **UI**: pixel font throughout (Ark Pixel 12px, crisp at 12/24/36), square pixel-style theme
  for buttons, tabs, sliders, checkboxes. HUD has Pack and Menu buttons; over-world text
  (log, hints, prompts, town names) sits on dark strips.
- **Pack** (I or the HUD button): cargo as a slot grid with 32x32 item sprites and quantities,
  a detail panel (description, weight, best known price), hold/put away a torch, drop 1, drop
  all (asks twice). Shows capacity and your pack animal or cart.
- **Menu** (Esc or the HUD button): resume, save, load last save, settings (sound and ambience
  volume, mute, fullscreen, key hints; kept in `user://settings.cfg`), controls list, new world,
  save and quit, quit without saving. Load, new world and quit-without-saving ask twice.
- **Art**: Codex rounds 1 to 5 are live: all terrain, buildings, player (8-frame walk), 5 mobs with walk cycles, held torch, 16 icons (see ART_PIPELINE.md).
- **Tests**: 844 unit checks + ~52 smoke checks, all passing (`tools/test.sh`). A test that
  crashes before its first check now counts as a failure.

### Sim findings (2026-12-01, seeds 1-3, 30 days, buys transport when it can)
| strategy | gold/day, walks at night | gold/day, day travel only |
|---|---|---|
| oracle (sees every live price) | 1,216 | 824 |
| known (only prices it has seen) | 256 | 398 |
| loop (one fixed 2-town route) | 109 | 150 |
| random | 6 | 5 |
- **No money pump.** The oracle's best route is only 7-22% of its profit; deep markets punish
  hauling the same goods again, so a fixed loop earns 9-18% of the oracle. Reading the market pays.
- **Information is worth roughly half the profit** (known is 21-48% of oracle): stale prices,
  rumours and maps matter.
- **Walking at night earns ~50% more** for the oracle and costs it nothing here, because the sim
  ignores mobs. Whether night danger costs more than that is the open question for pillar 3.
- **Gold has nowhere to go.** The oracle has an ox wagon (the top transport) by day 3-5 and ends
  on 23,000-40,000 gold from 200. Progression in transport ends inside the first hour of play.
- **Random trading loses or breaks even**: you have to think to earn.

### Sea sim findings (2026-12-01, `route_sim.sh --fleet`, seeds 1-5, 30 days, 2-port loops)
- **Ships pay back in 13-66 days on the best loop** (cog 15-66 d where it has a good coast; smack
  13-25 d; carrack 30-43 d). Two seeds have no coast worth a cog. Never under 10 days.
- **A lazy route loses money on every seed** (one good bought at any price, sold anywhere): -30
  to -100 a day.
- **Passage doesn't dominate.** Adding passage to the oracle and known bots changed nothing in 30
  days on seeds 1-3: on the one mainland pair with passage both ends (634 tiles) the road earns 50
  gold/h, the sea 30. Passage pays to and from the islands (7 to 125 gold/h per leg).

### Next steps (suggested order)
00. **Playtest the sea** (Graeme): `find port`, book a passage, buy a chart; `ship cog` then
   give her captain's-choice orders and `wait 48`; rent a warehouse; take a pirate bounty at a
   port city. Tune config "sea" and ships.json. Then Codex art for the harbour (ART_SPEC round 13).
0. **Playtest v0.9** (Graeme): walk the wilds and see whether places are too rare or too common
   (config "sites"), pick glowcaps at night (`find glowcap`, `time 23`), take a bounty, sit out
   a storm with a wagon (`weather storm`). Tune config "weather", "sites", the bounty params in
   quests.json and the rare-find densities in biomes.json.
   **Playtest v0.8 alongside v0.7** (Graeme): become Trusted somewhere (console: `standing 60`),
   buy on credit, hire a trader (`hire` is the quick way), grow a town (`prosper 200` then
   `wait 24`), build a forge at a camp. Tune config "standing", "growth", "traders",
   "workshops". Then the v0.7 list:
   **Playtest v0.7** (Graeme): walk a town at dusk, drink in a tavern, find a pedlar
   (console: find pedlar), mine a boulder field (give pickaxe 1), cross a river. Tune
   config "towns", "pedlars", "tavern" and biome densities by feel.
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
6. **Gear and affixes** (`items.json`, `affixes.json`), with a smith tab in towns (a grown
   town opening a smith is the plan's next growth unlock).
6b. **Playtest v0.9.1** (Graeme): carry fish inland (`age fish 3` to skip ahead), cross a toll
   bridge with a full wagon and then find the ford (`find ford`), buy a map in a tavern, run
   brandy from a camp (`smuggler`) into a city by the fields. Tune config "perish", "tolls",
   "fog", "smugglers", "fords" and goods' `perish_days` / `fence`.
7. **More quest types**: escort, find a lost caravan, deliver to a specific NPC.
8. **Title screen and new-game options** (seed, world size). The pause menu already has New
   world; a title screen can reuse PauseMenu's page style.
9. Scale the world to ~1,000 chunks, then thread chunk generation if it stutters.

### Known issues / rough edges
- (v0.12) Old worlds gain islands, harbour towns and harbour quarters; the town a new harbour
  town's road joins is laid out again (its houses move). Towns and sites otherwise stay put.
- (v0.12) The pier and harbour buildings are greybox stand-ins; ships at sea aren't drawn in the
  world yet (only moored ones, and on the map).
- (v0.12) Sea danger reuses land danger by distance from the start, so most lanes read Perilous
  or Deadly. Pirates in passage scale from danger 2 up.
- (v0.12) Hired caravans can't take captain's-choice orders (ships only).
- (v0.12, pre-existing) `test_pedlars` fails on seed 777: a pedlar walking the road centreline
  between Highby and its neighbour passes a tile that's a tree in the unmodified world too (the
  2-wide road is laid on one side of the line). The extra towns only changed which pedlar is
  sampled there.
- (v0.10) At night the person you owe an errand may be indoors: their tag says so; come back in
  the morning.
- (v0.10) Half-step zooms (2.5, 3.5, 4.5) can shimmer slightly on pixel art; whole numbers are crisp.
- (v0.10) Town layouts changed (four more buildings), so existing worlds' towns look different.
  Nothing in a town is saved, so saves are unaffected.
- (v0.10) Selling a worn tool fetches the full market price.
- (v0.9.1) A lot's age is a mean over its units, so topping old fish up with fresh ones
  stretches the old ones' life a little. Workshop inputs taken back out come back fresh.
- (v0.9.1) Hired traders and pedlars pay no tolls and their fish don't spoil.
- (v0.9.1) Toll huts are greybox (art: `art/sprites/toll_booth.png`, `smuggler.png`,
  `art/tiles/ford.png`, icons for brandy, silk, tobacco).
- (v0.9.1) Smuggler trades are remembered for that night in memory only (like pedlars).
- (v0.9.1) Walking off the edge of a city's road to dodge the gate needs only a few steps; the
  watch roll (30%) is the whole deterrent.
- (v0.9) Sites are new ground in existing worlds: a camp built before v0.9 could sit where a
  site now clears its patch (rare; the site's collider overlaps it).
- (v0.9) Weather doesn't touch camps (fires burn the same in rain) or hired traders' risk yet.
- (v0.9) Any creature of the bounty's kind killed near the lair counts, not only the pack.
- (v0.7) Pedlar trades aren't saved (they're per leg, in memory), and pedlars ignore danger.
- (v0.7) Villagers walk through each other and through clutter (no collision, by design).
- (v0.7) Town buildings all face the camera, so south-side houses on east-west streets show
  their front away from the street.
- (v0.7) A town's cleared ground is a visible disc in forests (no trees inside the town radius).
- (v0.7) Mountains are flat impassable ground with crags on top; no cliff edges yet.
- (v0.7) World generation takes ~1.3 s (was ~0.7 s) with rivers and town layouts.
- The market and stable lists still use the 16x16 icons; the 32x32 item sprites are only in
  the Pack.
- Only one save slot. The menu's Load loads it; there's no slot picker yet.
- 12px body text is small on big monitors (it's 1x of a 12px pixel font at 1280x720). If it's
  too small, the next step is a UI scale setting (render UI at 2x a 640x360 base).
- Click paths are planned once (and re-planned if stuck), so a mob stepping into the way can
  nudge you; the pack animal still ignores collision.
- Clicking a chest or fire walks you next to it but doesn't open/use it (E still does).
- The night vignette is screen-space, so it doesn't know about other light sources out in the
  world (a distant town still sits in the dark band until you're in it).
- Torches never burn out. If that feels too cheap, a burn time per torch is the next step.
- Mobs have no pathfinding (only the player's click-to-walk does), so a wall pins a chasing mob against it rather than routing round.
- You can wall yourself in completely (X takes a wall down again).
- Placeholder sounds are untested by ear (levels were checked numerically; see AUDIO.md to
  export and listen).
- The pack animal has no collision and walks through trees (it follows your exact trail).
- No title screen; new game = `godot --path . -- --new` (or delete the save).
- Mobs walk straight at you (no pathfinding); they can get stuck on trees. Fine for now.
- Mobs can overlap each other (no mob-to-mob collision).
- Market rows don't show the per-unit price creep when buying 10 at once (the total is correct).
- Prices for the current town in "Best known elsewhere" exclude the current town by design.
- (v0.8) Workshops in the wild face no risk yet (no raids). Town workshops are a tab, not a
  building you can see in the town.
- (v0.8) Pedlars' trades don't count toward a town's prosperity (they never touch the markets).
- (v0.8) Hired traders sell everything their stop doesn't buy, even at a loss: the route you
  set is the whole strategy. They use your standing's spread at each market.
- (v0.8) A grown town's layout changes the shape of existing worlds slightly: towns are now laid
  out at their largest size and show a part of it, so v0.7 towns look a little different.
- (v0.8) Workshop sprites and the smoked fish icon are greybox until Codex round 10.
- News only arrives in towns. Camping in the wild, you hear nothing until you next arrive.
- Soft edges are visual only: collision is still per tile, so a coast's sand lip overhangs water
  you can't walk on (up to ~5 px), and a 1-tile gap can look narrower than it is.
- Bridges don't blend, so on roads over bog the plank tiles sit inside the soft road like rafts.
  A road-edged bridge art piece (or letting bridges blend under roads) would fix it.
- The exported build won't include unimported PNGs: open the project in the editor once before exporting.

## Session log
- **2026-12-01 (session 17)**: v0.12 the sea. `src/sea/` (SeaGen, Harbour, SeaLanes, Ports,
  Fleet), `WorldModel.isles/lanes/lanes_of` (island swells in `elevation()`), `WorldGen._lay_one_road`
  and `SeaGen.add` after `Sites.place`, `Harbour.lay_out` in `relayout_town`, `TownLayout` keeps
  `occupied`. TradingHouse: `kind: "ship"`, `leg_path/leg_hours/wage_of`, warehouse stops, captain's
  choice (`CAPTAIN`, `captain_load`). UI: HarbourPanel, ShipyardPanel, WarehousePanel (also the
  Customs tab), VoyageWindow; map lanes, ports, ships; journal ships. Market events: `port` filter,
  `stock_add`, `wants`. Pirate bounty in BountyQuest. `tile_palette` "art_as". Save v11 (`sea`).
  RouteSim strategies `sea`, `oracle_sea` and `--fleet`. `test_sea` (36 checks).
- **2026-12-01 (session 14)**: `RouteSim` (tools/route_sim.gd, route_sim_main.gd, route_sim.sh,
  route_sim.tscn) with `test_route_sim`. Market tab: fixed `MARKET_COLS` widths, `_trade_button`,
  footer quote line (`_show_quote` / `quote_text`), smoke check that buttons don't move through a
  trade. `Standing.sentence` / `explain`, reworded `Standing.summary` and `Prosperity.summary`.
  `WeatherLayer` splashes stored in world coordinates. Title screen guards `_update_layers` after
  teardown (the "sky" script error in every `--shot`).
- **2026-11-29 (session 13)**: v0.10 from Graeme's second "new features" note: `TownLayout.SERVICE_BUILDINGS`,
  `TownNode.services/service_near`, `TradeWindow.open(town, tab)` + Smithy tab, `Visuals` stand-ins,
  `Errands` + errand quest + `TalkWindow` + chatter.json, `Gear`, `Danger`, regrowth in `GameState._regrow`,
  map zoom/pan (`MapCanvas._to`), wheel camera zoom (`main.set_zoom`), rain splashes, console scroll,
  click-marker fix. 6 new unit tests. No save bump: new fields read with defaults (`player.wear`;
  "mined" entries gain a regrow hour). Codex round 12 delivered (buildings, steel tools, swords, letter).
- **2026-11-29 (session 13)**: deeper markets (`economy.market_depth` 3; stock saved per unit
  of depth), `player.paid` average cost, `GameState.quote_buy / quote_sell`, Max and All show
  "n: total g", All stops at cost. Save v10. 2 unit tests. Then: click a townsperson or a town
  building to walk up and use it (`Main.use_at`, `Player.use_at` / `_use`; pointing-hand cursor
  over them), and road speed reaches `player.road_margin_px` (12) past the drawn edge
  (`WorldModel.is_paved_near`). 1 unit test, 3 smoke checks.
  Then: fills any window with no bands (stretch "disabled", UI 1:1), world zoom x window
  height / 720 (`Main._view_scale`), minimum window 1280x720.
  Then: named Merchant's Mile; `SettingsPanel` (sound, window mode, UI scale, v-sync, frame cap,
  zoom, autosave, pause on focus loss); "Save and go to title" in the pause menu; object tiles
  collide as octagons (slip between rocks). Title screen: Codex, tools/codex/title_round1.md.
- **2026-11-29 (session 12)**: v0.9.1, the remaining "Deeper Gameplay" side additions:
  `Perish` (freshness maps on pack and chests, ground `made`), `Tolls` + `WorldModel.bridges /
  bridge_tiles / fords / ground_speed` + `WorldGen._place_fords` + toll huts and the
  turn-back in main, `Fog` (GameState.explored, map overlay, tavern maps), `Smugglers` +
  contraband goods (excluded from markets, pedlars, wrecks, trader routes) + smuggler mode in
  PedlarWindow + fence in the Tavern tab. Save v9. 4 unit tests, smoke checks for the
  smuggler, a toll bridge and the fogged map. Built alongside another session's gear/danger work.
- **2026-11-29 (session 11)**: v0.9 "wilds and weather", from the side additions of the vault
  plan "Deeper Gameplay": rare finds (herbs, night-only glowcaps with `GlowLayer`, gem outcrops;
  `Mining.open_now`), apothecary workshop, `Sites` + `SiteNode` + data/sites.json (WorldGen stage
  5, save v8), `BountyQuest` + `MobSpawner._bounty_packs` + `Mob.home`, `Weather` +
  `WeatherLayer` (rain, fog, lightning, thunder synth; cart mud, mob sight, sky tint), map
  diamonds and lair crosses, console commands, 4 new unit tests and smoke checks. Codex round 10
  (workshops, smoked fish, hired trader) and round 11 (finds, places, apothecary) landed.
- **2026-11-29 (session 10)**: v0.8 "deeper gameplay", all six build steps of the vault plan
  "Deeper Gameplay" with its recommended answers (see DECISIONS.md): stale prices, event quests,
  `Standing`, `Prosperity` + band-aware `TownLayout` + `WorldGen.relayout_town`, `Workshops` +
  `WorkshopPanel`/`WorkshopWindow`, `TradingHouse` + `TraderLayer`, Workshop and Traders tabs,
  journal sections, map dots, save v7 with migration, console commands. 7 new unit tests
  (110 checks). Smoke test's campfire check now puts the wolf on open ground (the larger town
  clearing had put a tree behind it).
- **2026-11-29 (session 9)**: axe and tree felling (generalised Mining text/sound: `verb`,
  `done`, `material`; `rock_struck` now carries the material), chop and timber_fall synth
  sounds, pack follower stop-and-lurch fixed (smoke test counts stalled ticks). Windows setup:
  Godot 4.7.2 at `~/.local/bin/godot.exe` + `godot_console.exe`, with a bash `godot` wrapper.
  Axe art: Codex round 8 (Sol, medium). Then: ground pickups with magnet + pickup blip, falling
  trees, berry bushes with regrowth (save v6), market Max/All, console drop/strike. Codex round 9
  for the bush tiles and berries. Hunger/thirst planned in the vault, not built.
- **2026-11-28 (session 8)**: v0.7 from Graeme's "new features" note: console, props + clumping,
  mining + pickaxe (save v5), rivers and straight bridges, town layouts with streets, tavern,
  villagers, pedlars, lamp spacing. Codex round 7 (props, town sprites, people, street, rock
  redraw, pickaxe). Fixed a flaky smoke check (a leftover mob could kill the player mid-test).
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
- **2026-11-28 (session 5)**: v0.5 polish. Eased movement, distance-driven walk animation with
  N-column sheets (`SpriteAnimator.stepped`), click-to-walk (`Pathfinder`, `ClickMarker`,
  `click` action; `attack` is Space only now), torch good + T to hold (`torch` action, light,
  mob sight), `Vignette` CanvasLayer (UI moved to layer 10), `--torch` / `--walk=dir` debug
  flags, `TownNode.BUILDINGS`/`footprints`. Codex art round 5 (8-frame player walk, held torch,
  torch icon) done and live; Codex hit its usage limit just after writing the files, so the
  result file is empty but ART_LOG.md has its notes.
- **2026-11-28 (session 6)**: v0.6. Pixel font (Ark Pixel, after auditioning seven; see
  DECISIONS.md) and pixel theme (`UiKit.install_theme`), `world_label` strips, town tags moved
  to the Hud. `InventoryWindow` (Pack), `PauseMenu` (settings, controls, save/load/new/quit),
  `Settings` (user://settings.cfg), Sfx volume controls, goods `desc`, `Visuals.item()`,
  `inventory` action (I), `--open=pack|menu|settings|controls`, `tools/font_preview.gd`.
  Codex round 6 (16 item sprites at 32x32) on gpt-6.2-sol.
- **2026-11-28 (session 7)**: Soft biome edges: `TerrainBlend` (47 shapes x 4 parities generated
  from the ground textures, atlas source 1), blend TileMapLayers in `ChunkManager`,
  `WorldModel.ground_at`, `TilePalette.strip`, `"blend"` priorities in tiles.json, config
  "blend", `test_terrain_blend` (12 checks). ~2 ms per chunk.
