# Country life

Press **H** on the road for letters, keepsakes, fishing records and birthdays. In a town, buy a plot for 1,200 gold. Each save has one estate, separate from rooms at inns. Return through the gate outside town or press H in the owning town. From your garden, press H again for the book. Esc returns to the road.

## Fishing

Press **F** within two tiles of water, or click a garden pond outside editing mode. Press F again or click the water to cast. When the float dips and REEL appears, click or press F within 1.35 seconds. Casting advances the clock by one hour. A full pack releases the fish and keeps the record.

The coast, rivers and ponds each have three species. A moon eel can bite at night. Your book keeps the longest specimen of each species. Catches share the existing perishable fish cargo, so you can sell them, smoke them or bring one to dinner.

## Estate

Choose Garden & animals, select an item and click open grass. Select Done to resume walking. The middle path stays open. The garden supports six animals and eight productive beds. Gather herbs every three days, fruit and wool every two, and other animal income daily. Sheep give wool, herb beds give herbs and apples share the berry cargo slot. Eggs, milk and horse hire pay gold directly. Removing a plot item clears it without a refund.

Build a 600 gold cottage to unlock five wings. Click a wing or select it in the garden menu. Each has its own furnishing inventory. Pack a furnishing to reuse it. Rotate and Dye apply to the next item clicked, and Walk restores click movement. Movement keys also work.

| Room | Use |
| --- | --- |
| Cottage | Eat bread left by guests |
| Kitchen | Smoke one fish |
| Bedroom | Sleep until 07:00 and heal |
| Library | Refresh local market news |
| Workshop | Turn one timber and one iron ore into tools |
| Conservatory | Collect herbs |

## Neighbours and woodland

Talk to a villager and choose Friendship. Favourite gifts count triple on birthdays. An invitation costs a fish and brings a guest tomorrow. With two friendship points, teach a neighbour for 75 gold. Four days later they will buy one fish per day through the same dialogue. Check letters while travelling. Seasonal fairs bring a crowd to the square.

Blue mushrooms grow in small clusters by woodland encounters. Standing stones give a bearing and coordinates for the nearest manor. Look for the nursery, clock tower or winter garden. Press E at the stones to lift the seal and record the clue. Press H to read it again. Use E to approach the white fox or moon trader, then choose whether to offer a berry or buy a keepsake. Approach the abandoned manor and press E to investigate. The moon trader appears in town squares at night every eighth day. Choose a keepsake in your field book while at home to change the mantel display.

## Verification

Run each scene with Godot 4 using an isolated test profile.

- `tests/country.tscn` covers the estate, fishing, relationships, folklore and JSON save round trip. Add `-- --capture` in a graphical session to generate previews under screenshots.
- `tests/country_controls.tscn` sends key events through the main game scene.
- `tests/interiors.tscn`, `tests/village.tscn` and the test runner's test_home and test_living_world cover existing systems.

Regenerate the garden, buildings, creatures and shore art with `python tools/country_art.py`, then import with Godot.
