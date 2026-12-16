# Merchant's Mile

A top-down pixel-art trading RPG built with Godot. Start with a pack and a little gold on a procedurally generated continent. Learn where goods are made, decide which rumours are worth a detour and get your cargo to market before prices change.

**[Download v0.18.0 · Market Atlas](https://github.com/oxydev-graeme/merchants-mile/releases/tag/v0.18.0)**

Extract the entire archive. On Windows, run `MerchantsMile.exe`. On Linux, run `./MerchantsMile.x86_64` from the extracted directory. Keep the game data alongside the executable.

![Highbarrow's map report shows a bumper fish harvest, a grain shortage and prices for six goods](docs/market-atlas.png)

## Your first trade

1. Approach a market stall and press **E**. Check stock and prices. Visiting the market records a snapshot for later.
2. Press **M** and hover over a town. **Cheap to buy** lists bargains in stock. **Pays well for** lists goods the town buys at a premium. Unchecked markets show typical produce. Older quotes become estimates, so check the date before committing to a long trip.
3. Read the local news. In Highbarrow above, a bumper harvest makes fish cheap and a shortage creates demand for grain. An urgent notice can offer another reason to make the trip.
4. Open **J** to compare recorded prices in the town ledger, review transactions in Accounts or start **The Salt Road** under Legacies.

## Beyond the first route

- **Build a trading house.** Hire road traders, run workshops and move cargo through port warehouses. Visit a quay for passage, charts and shipping services.
- **Get to know residents.** Deliver letters and do favours. Friends remember your help and may offer emergency aid. Personal stories such as *The Brass Key* and *The Last Bolt* leave permanent changes in town. See [Community](docs/COMMUNITY.md).
- **Found a settlement.** Follow *A Town of Our Own* to turn a roadside camp into Market Square. Invite families, supply their first markets and build cottages. See [Living settlements](docs/SETTLEMENTS.md).
- **Choose a legacy.** Track a chapter in the journal, publish your atlas or help establish the Free Coast. Your decisions shape the chronicle when you retire.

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

[Development history](docs/STATUS.md) · [Architecture](docs/ARCHITECTURE.md) · [Adding content](docs/ADDING_CONTENT.md)

Pixel art by Codex.
