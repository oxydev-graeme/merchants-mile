# Merchant's Mile

A top-down pixel-art trading RPG set on a procedurally generated continent and its offshore islands. Start on foot with a pack and a little gold. By the time you retire, you might own a fleet, run a village, or see rival merchants following routes you put on the map.

A fishing port has just landed a bumper catch. Do you take the fish inland before it spoils, buy salt and smoke it for a longer voyage, or bring grain back to the hungry port? Each choice changes what you carry, where you travel and how much time you can afford to lose.

**[Download v0.18.0 Ã‚Â· Market Atlas](https://github.com/oxydev-graeme/merchants-mile/releases/tag/v0.18.0)**

Extract the entire archive. On Windows, run `MerchantsMile.exe`. On Linux, run `./MerchantsMile.x86_64` from the extracted directory. Keep the game data alongside the executable.

## Your first day

1. **Visit a market stall.** Press **E** to inspect stock and prices. Check how much weight you can carry in your pack with **I**. Leave some gold for the return trip.
2. **Find a destination.** Ask around at the tavern, read the noticeboard or take a delivery job. A paid errand can cover the cost of exploring a new route.
3. **Check the road.** Press **M** to see known towns, crossings and local danger. A nearby town across a river may be a long walk from the nearest bridge.
4. **Keep a record.** Visit the next market to record its prices. Open **J** to compare towns, check deadlines and review transactions in Accounts. For a guided start, choose **Legacies > The Salt Road**.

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

Residents remember delivered letters and past favours. Visit friends again for news, personal requests or emergency help. You can sponsor a business, help an experienced trader become independent or dedicate a harbour granary. *The Brass Key* and *The Last Bolt* give you lasting choices about residents' futures. The [Community guide](https://github.com/oxydev-graeme/merchants-mile/blob/v0.18.0/docs/COMMUNITY.md) explains the consequences.

Open **J > Legacies** to track an optional story. Press **L** on the map to find the current objective.

- **The Free Coast** begins with *The Salt Road*. Connect a farming village, a fishing port, a mainland harbour and an island.
- **The Last Atlas** takes you to three landmarks. Publishing your discoveries can attract competitors to your routes.
- **A Town of Our Own** turns a camp into Market Square. Invite weavers or brewers, supply the first market days and build cottages. As the settlement grows, families source materials and export surplus through a neighbouring town.

Manage households and name your settlement under **J > Community > Manage**. See [Living settlements](https://github.com/oxydev-graeme/merchants-mile/blob/v0.18.0/docs/SETTLEMENTS.md) for the founding requirements and delivery schedule. When you retire, your chronicle records the choices you made along the way.

## Default controls

| Keys | Action |
| --- | --- |
| WASD, arrows or left click | Move |
| Shift / Q | Sprint / dodge |
| Space or click a creature | Attack |
| E / T | Interact / toggle torch |
| I / B / X | Pack / build / dismantle |
| M / J | Map / journal |
| F5 / F9 | Save / load |
| F8 / Esc | Toggle sound / close a window or open the menu |

**On the map**, use Left and Right to cycle towns. Zoom with the wheel or + and -, then drag to pan. At 2x zoom, finer terrain and river courses appear. Press **C** to centre on yourself, **L** to focus the tracked Legacy or **0** to see the whole map.

## Run from source

Use the [v0.18.0 source tree](https://github.com/oxydev-graeme/merchants-mile/tree/v0.18.0) for the released game. The release builds use Godot 4.7.2 and GDScript. Run these commands from the project root with Godot on your PATH.

```bash
godot --headless --path . --import
godot --path .
```

Run the unit, gameplay smoke and Merchant Legacy suites with `bash tools/test.sh`. To capture an illustrated map report in a seeded preview world, run

```bash
bash tools/shot.sh atlas --new --seed=777 --open=map --cmd=reveal --mapzoom=4 --event=shortage
```

The preview reveals the world and records prices for every town. In normal play, exploration and market visits uncover that information.

[Development history](https://github.com/oxydev-graeme/merchants-mile/blob/v0.18.0/docs/STATUS.md) Ã‚Â· [Architecture](https://github.com/oxydev-graeme/merchants-mile/blob/v0.18.0/docs/ARCHITECTURE.md) Ã‚Â· [Adding content](https://github.com/oxydev-graeme/merchants-mile/blob/v0.18.0/docs/ADDING_CONTENT.md)

Pixel art by Codex.
