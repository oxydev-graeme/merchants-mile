# Living settlements

## Start a settlement

Open J and follow A Town of Our Own. Build a chest outside town with a tent and campfire within six tiles. Stand near the chest, found Market Square in the Journal, then visit the marked town to invite weavers or brewers.

For the first three markets put two wool (weavers) or two grain (brewers) and one smoked fish in the chest per dawn. For the fourth market the family needs affordable materials in the neighbouring town. The Journal explains stalled deliveries. A settlement from an earlier save keeps its progress.

## Build homes

After four successful markets, open B and choose Family cottage. Each cottage costs six timber, three stone and one tools item from the pack. Place it 3 to 12 tiles from the founding chest. Keep at least three tiles between houses. The front door faces down. Leave a walkable route to the chest. Failed road planning costs nothing.

The first cottage houses the founders. Select the next profession under J, Community, Manage. The next available profession is selected by default. A successful placement permanently commits the family, house, connecting street and founding chest. Build mode closes after each cottage.

## Run the market

Use E beside a cottage or open Manage from the Journal. Rename the settlement, plan the next house and inspect household reports from anywhere. To trade, be within four tiles of the chest or three tiles of a cottage. The number in brackets is local stock. Prices respond to available stock and transactions appear in Accounts.

| Family | Daily materials | Product |
| --- | --- | --- |
| Weavers | 1 wool | 1 cloth |
| Brewers | 1 grain | 1 ale |
| Smiths | 2 iron ore | 1 tools |
| Herbalists | 2 herbs | 1 medicine |

Households use local supplies first. They buy missing inputs from the neighbouring town if there is stock to spare and production is affordable. Sell them raw materials to restart stalled production. When six products are on hand, one goes to the neighbouring market at dawn. The families keep the proceeds.

One cottage makes a hamlet. Two make a village. Each family starts with two people and gains a third after three productive dawns. Ten residents make a prosperous town. The current maximum is four households and twelve people. One member of each household walks the route between home and the market during the day. The public waystation remains compatible.

## Implementation

Save v17 stores households, streets and stock with the player village. Roads are rebuilt from saved paths when loading. Tuning lives in data/legacies.json and data/structures.json. Run the settlement checks with:

    godot --headless --path . res://tests/test_runner.tscn -- test_settlement test_community test_building test_storage
