# Merchant's Mile

A top-down pixel-art trading RPG set on a procedurally generated continent and its offshore islands. Start on foot with a pack and a little gold. By the time you retire, you might own a fleet, run a village, or see rival merchants following routes you put on the map.

A fishing port has just landed a bumper catch. Do you take the fish inland before it spoils, buy salt and smoke it for a longer voyage, or bring grain back to the hungry port? Each choice changes what you carry, where you travel and how much time you can afford to lose.

**[Download Merchant's Mile v1.5.0 for Windows and Linux](https://github.com/oxydev-graeme/merchants-mile/releases/tag/v1.5.0)**

Extract the archive. Run `MerchantsMile.exe` on Windows or `./MerchantsMile.x86_64` on Linux. Back up older saves before upgrading. Version 1.5.0 uses save format 25 and loads saves from v1.0 onwards. Earlier versions cannot be relied on to load a game saved in v1.5.0.

## One-click updates

Extract the game to a writable folder and keep the original executable name. Version 1.5.0 checks public releases directly without a GitHub account or GitHub CLI. If you are using v1.3.0 without GitHub CLI or any earlier version, download v1.5.0 manually once. You can play offline.

Windows and Linux builds check for stable releases when the title screen opens and every 30 minutes while it stays open. Click **Update to v...** at the bottom right to download, verify and restart. The updater checks the archive against GitHub's SHA-256 digest before replacing the executable. Saves remain in the game data directory. The previous executable stays beside the new one with a `.previous` suffix. To recover manually, close the game, move the new executable aside and remove the suffix from the backup.

## Country Life

Press **H** for your field book, letters and estate. Buy a plot in town for 1,200 gold and build a cottage for 600 more. Press **F** near water to start fishing, then cast and reel with **F** or a click. See the [Country Life guide](docs/COUNTRY_LIFE.md) for decorating, gardening and friendships.

## Your first day

Copper Finch, a travelling merchant in a plumed hat, meets you in the square. Of the 200 gold in your purse, 120 is theirs. They want 150 back by the end of day 10.

1. **Hear the tip.** Finch names a good, a price and a town that pays more. The line under your health bars tells you what to do next and a gold ring marks the town on the map (**M**).
2. **Load up.** Press **E** at the market stall and buy what Finch suggests. Keep a little gold for tolls.
3. **Take the road.** You may pass a stranded cart. Give the carter one unit of your load, sell it or walk on. They will remember.
4. **Sell and count your profit.** Close the market to see what the trip made. Finch has a load for the way home.
5. **Meet the locals.** After the return trip, any resident can introduce you to the fish seller who starts *The Salt Road*.

Pay Finch any amount, in person or from **J > Legacies**. A late loan grows by 5 gold a day until the total reaches 180, and Finch takes one local job a week until you settle it. It never ends the game.

Played before? Tick **I know the road** on the new world screen to start with 200 gold, no loan and no guide.

A few habits help on any trip. Ask around at the tavern, check local danger on the map and remember that a town across a river may be a long walk from the nearest bridge. Open **J** to compare towns and review transactions in Accounts.

## Beyond the first day

- Finish a resident's errand, then choose **Promise** in conversation. Check **J > Community** for deadlines, relationships and story progress. If you miss a deadline, return with one extra unit to make amends.
- Keep or repair a promise to unlock **The Night Bell** and **The Seed Tin** under **Personal**. Each story needs a different friend. Your decisions affect road safety or the local grain market.

- Press **M**, then **A** for the Atlas. Select a discovery to centre the map. Taverns give out tower charts.
- Search a ruined tower and press **E** again. Click the floor or walk with WASD or arrows. Open the chest with **E** and look for a blue arch to another tower. Esc returns to your entrance.
- Search a wreck on an island shore and press **E** again to take a skiff to a nearby islet. Light both beacons in one visit to unlock the chest.

- Open **Traders > Company** to name your firm for free. Preview costs before committing to a permanent workshop. Breweries pay 2 gold per batch and weaveries pay 6. Hire a worker and keep enough gold for materials and wages. Copper Finch competes for the same supplies, even while your worker is paused.
- Check the company ledger for results across towns. After five profitable shifts a worker can complete two batches per day.

- Ask at a tavern for a free treasure chart. Follow the golden X on M and search the tower with E. Open I > Relics to equip a kit and a charm. Unload cargo before removing a relic that you need for carrying capacity.
- Check I > Calendar for changes to supply, demand and fairs. A year takes 40 game days. Fairs run on the last day of each ten-day season.
- Press E at a service building to step inside. Click the floor or walk with WASD or the arrow keys, including diagonally. Click the counter or press E to use it. Choose **Back to room** to keep exploring, or press Esc to leave. Market stalls and notice boards open directly.
- Buy a room at the inn for 90 gold, then choose **Enter your home**. Return to the same inn for free rest and a private garden. Your room, furniture, goods and crops stay in that town.

Inside, customers browse the displays while the game clock pauses. Decorations change with the season. A few shop cats nap by the fire, and Pip curls up at night if you leave him at home. Adjust the room sounds with the ambience slider.

### The Living Village

Residents visit the market in the morning, go to work, break for lunch and head to the inn or tavern in the evening. In wet weather they hurry inside. Click a neighbour or choose their name in the room to talk, offer help or turn in an errand. Ring the bell if the counter is closed.

- **At the tavern**, click a table or choose **Take a seat**. Listen to the carters for a nearby price difference, refreshed once per town each day. The destination's prices go into your map. Prices can change while you travel. A meal uses local grain and restores up to 25 health.
- **In shops**, click a displayed item to inspect it. Goods for sale use local prices, stock and pack space. A visiting trader offers a different market sample each day. Forging an upgrade at the smithy shows the new tool on the anvil.
- **Explore** for a glint in a floorboard, or click a cat by the fire. Each town has one lost purse.

### Your home

Click the floor or walk with WASD or the arrow keys, including diagonally. Press E near the bed, chest, stove, trophy shelf or exit. You can also click a station or use the tabs. Esc returns to the inn. Time pauses indoors until you rest.

| Property | Purchase or upgrade | Storage | Plots |
| --- | ---: | ---: | ---: |
| Inn room | 90 gold | 20 units | 1 |
| Townhouse | 240 gold | 60 units | 2 |
| Country estate | 550 gold | 150 units | 4 |

- **Furnish** lets you choose a piece and click an open tile. Use Pack away to move it without paying again. Keep a path to the door and each station. Rugs are walkable.
- **Chest** stores ordinary durable goods. Hold Shift to transfer up to ten at once. **Gallery** displays a relic without changing equipment.
- **Kitchen** uses ingredients from your pack. Cook broth or stew to heal, or preserve fish with salt.
- **Grounds** plants all plots with one grain or herbs. Harvest after four or three growing days respectively. Winter pauses growth. From the townhouse onward a caretaker can harvest into storage and replant one seed for four gold per successful harvest. If storage or gold runs short, the crop waits.
- **Orchards** cost 60 gold on an estate. Two apples ripen daily in autumn, up to 30 stored. Eat preserves made with three apples to recover 35 health.
- **Pip** costs 30 gold to adopt. Choose whether your dog follows you or stays indoors.

The world includes daily routines, working forges and saw benches, rabbits, visible freight, coastal lighting and storm fires. Watch for the public cart and coaster from 06:00 on successful trading days. A scythed strip stops brush fires. Fires burn out without damaging buildings or goods.

## Markets and the map

Towns produce and consume different goods. Buying up local stock can push prices higher, and selling a large load can reduce what the next unit earns. Use the market's search and sorting tools to compare offers. When cargo space is tight, compare the profit per unit of weight as well as the price per item.

![Highbarrow's map report shows a bumper fish harvest, a grain shortage and prices for six goods](docs/market-atlas.png)

In Highbarrow, fish cost **3 gold** and the market pays **11 gold** for grain. That gives you two leads for a round trip. Check the town ledger for an inland buyer that also sells cheap grain.

| Map report | How to read it |
| --- | --- |
| Cheap to buy | Goods in stock at less than 80% of their base price when you checked |
| Pays well for | Goods the town would buy for more than 130% of their base price |
| Typical produce | A clue to what an unchecked town usually makes |
| Dated prices | Older quotes become ranges. A trader visiting the town can refresh them. |
| Local news | Affected goods, estimated time remaining and any urgent supply notice |

A mine collapse can cut the supply of iron ore and stone. A festival can drive up demand, while a bumper harvest can leave producers with stock to spare. News and prices travel separately, so check the date on a quote before setting out.

## Travel, danger and supplies

**Explore on foot or buy transport at a stable.** A pack mule handles rough ground well. A hand cart carries more but slows down off-road. An ox wagon suits heavy loads on established roads. Look for camels at oasis bazaars. A toll bridge can save time, while a ford may spare you a fee.

**Plan for nightfall.** Carry a torch, stop at an inn or build a campfire. If creatures close in, you can attack, dodge or sprint away. Sprinting costs stamina. Death empties your carried cargo, so store valuable reserves in a chest before a risky trip.

**Gather along the way.** Pick berries, collect herbs and take a pickaxe to mining sites. Berries spoil within three days and fish within four. A long detour can turn a promising sale into a loss.

## Camps and workshops

Press **B** outside town to build a camp. A tent, a lit fire and a storage chest give you a base between markets. Add workshops and load them with materials. Production continues while you travel until the inputs run out or the output fills up.

| Workshop | One batch uses | Produces | Game hours |
| --- | --- | --- | ---: |
| Loom | 3 wool | 1 cloth | 6 |
| Smokehouse | 2 fish and 1 salt | 2 smoked fish | 6 |
| Forge | 2 iron ore and 1 timber | 1 set of tools | 8 |
| Brewery | 3 grain | 2 ale | 10 |
| Apothecary | 3 herbs | 1 medicine | 12 |

For a coastal trade route, try a smokehouse near the port. Buy fish when the boats come in, leave a batch running and collect it on your return. Smoked fish keeps for longer and can also feed the families founding your settlement.

## Reputation, errands and smuggling

Each town remembers your business separately. Trade regularly, complete errands and supply shortages to build standing. Missed jobs and overdue debts can cost you that trust.

| Standing | What changes |
| --- | --- |
| Stranger | Start trading and taking local jobs |
| Known | Get slightly better market prices |
| Trusted | Access market credit, priority during shortages and trader hiring |
| Honoured | Earn better quest rewards and qualify for a town workshop plot |

After dusk, a smuggler may visit a lit campfire with brandy, silk or tobacco. Ordinary markets refuse contraband. Tavern keepers buy limited quantities under the counter, and a search at a crossing or customs house can cost you the goods.

## Trading houses and shipping

**Hire road traders** in towns where you are Trusted. Give each trader working capital and a route of two to four towns. Choose what to buy at each stop and set a maximum price. Traders report prices and send surplus gold home. Their purchases affect the same markets you visit. Weigh the cost of a guard against the risk of losing cargo at night.

**Book passage** at a quay to reach other ports and islands. Check sailing times, fares and freight charges. Harbour masters sell charts, and sailed or charted routes appear as dashed lines on the map. Storms, pirates and delays can change the cost of a voyage.

**Run a fleet** from the shipyard. Fishing smacks and coasters stick to coastal lanes. Cogs and carracks can cross open water. Rent warehouse space to transfer goods between ships and caravans. At larger ports, factor import duties, insurance and bonded storage into your plans.

## People, settlements and retirement

Residents remember delivered letters and past favours. Visit friends again for news, personal requests or emergency help. You can sponsor a business, help an experienced trader become independent or dedicate a harbour granary. *The Brass Key* and *The Last Bolt* give you lasting choices about residents' futures. The [Community guide](https://github.com/oxydev-graeme/merchants-mile/blob/v1.5.0/docs/COMMUNITY.md) explains the consequences.

Open **J > Legacies** to track an optional story. Press **L** on the map to find the current objective.

- **The Free Coast** begins with *The Salt Road*. Connect a farming village, a fishing port, a mainland harbour and an island.
- **The Last Atlas** takes you to three landmarks. Publishing your discoveries can attract competitors to your routes.
- **A Town of Our Own** turns a camp into Market Square. Invite weavers or brewers, supply the first market days and build cottages. As the settlement grows, families source materials and export surplus through a neighbouring town.

Manage households and name your settlement under **J > Community > Manage**. See [Living settlements](https://github.com/oxydev-graeme/merchants-mile/blob/v1.5.0/docs/SETTLEMENTS.md) for the founding requirements and delivery schedule. When you retire, your chronicle records the choices you made along the way.

## Default controls

| Keys | Action |
| --- | --- |
| WASD, arrows or left click | Move |
| Shift / Q | Sprint / dodge |
| Space or click a creature | Attack |
| E / T | Interact / toggle torch |
| I / B / X | Pack / build / dismantle |
| R | Carry a market scythe to permanently clear the 3x3 area at your feet, including in build mode. Loose goods go into your pack until full. Cut plants do not yield crops. |
| M / J | Map / journal |
| F5 / F9 | Save / load |
| F8 / Esc | Toggle sound / close a window or open the menu |

**On the map**, use Left and Right to cycle towns. Zoom with the wheel or + and -, then drag to pan. At 2x zoom, finer terrain and river courses appear. Press **C** to centre on yourself, **L** to focus the tracked Legacy or **0** to see the whole map.

## Run from source

Use the [v1.5.0 source tree](https://github.com/oxydev-graeme/merchants-mile/tree/v1.5.0) for the released game. The release builds use Godot 4.7.2 and GDScript. Run these commands from the project root with Godot on your PATH.

```bash
godot --headless --path . --import
godot --path .
```

Run the unit, gameplay smoke and Merchant Legacy suites with `bash tools/test.sh`. To capture an illustrated map report in a seeded preview world, run

```bash
bash tools/shot.sh atlas --new --seed=777 --open=map --cmd=reveal --mapzoom=4 --event=shortage
```

The preview reveals the world and records prices for every town. In normal play, exploration and market visits uncover that information.

[Development history](docs/STATUS.md) | [Architecture](docs/ARCHITECTURE.md) | [Adding content](docs/ADDING_CONTENT.md)

Pixel art by Codex.
