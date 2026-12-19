# Merchant's Mile economy review

## What the player should feel

Starting cash of 200g covers equipment and an inn room. A mule at 260g or a hand cart at 480g expands earning power. The 800g fishing smack, 1,200g coaster and 1,200g deed compete for midgame savings. The 600g cottage unlocks five optional wings. A complete house and land cost 4,010g before furnishings and gardens. Existing property is retained without a second payment. The earlier inn-room upgrades remain a separate purchase.

## Opening markets

Godot sampled 120 towns on seeds 777, 4242 and 12345. Amounts are gold. Four-unit sales move stock one unit at a time. The nearby cargo figure uses one good, the nearest three towns by straight-line distance, a fresh pack and 200g budget. It ignores connectivity, travel time, spoilage and tolls. Supply payments are gross and include the cost of the goods supplied.

| Measure | Old median | New median | New 90th percentile | New maximum |
| --- | ---: | ---: | ---: | ---: |
| Four gems | 245 | 156 | 208 | 395 |
| Four herbs | 66 | 45 | 45 | 107 |
| Four glowcaps | 110 | 90 | 117 | 200 |
| Four fish | 23 | 23 | 23 | 50 |
| Best nearby cargo margin | 196 | 134 | 343 | 480 |
| Supply payment | 389 | 302 | 324 | 528 |
| Courier payment | 169 | 169 | 235 | 244 |
| Bounty payment | 86 | 86 | 100 | 240 |

One crystal outcrop now yields a gem, a 20% chance of a second gem and one stone. Previously it averaged 1.8 gems. At equilibrium, four average outcrops gross roughly 226g before additional stock pressure, wear and travel. Even the highest possible direct market price for eight gems and four stone, plus 200g, is below the deed price. Quest bonuses can add more.

The price range changed from 35–300% to 45–240% of base. A bid is capped against the ask at the previous stock level. Three profitable immediate reversals in opening markets fell to zero. Ten further stock levels per good and town include fractional stock. Local purchases offset same-day supply bonuses, including direct hand-ins. Selling back stock still earns the ordinary bid. At dawn the balance clears. New contracts scale quantities with carrying capacity, up to twice the starter order budget. Existing posted rewards are preserved.

## Earnings over time

On seed 777 the ten-day road simulation earned 55.5g/day using remembered prices, 67.3g/day repeating a fixed loop, and 1,785.5g/day with live knowledge of every town. It buys upgrades and values the final vehicle at resale. It omits combat, death, side jobs and businesses. The last result is an extreme information advantage. The 134g opening margin will rarely repeat on one route.

Thirty days of fleet simulation on the same seed gave a fishing smack 104.4g/day and a coaster 112.1g/day on the simulator's chosen captain routes. A cog earned 29.8g/day. Poor routes lost money. The test values unsold cargo at cost and includes wages. The hull payback estimate excludes the capital needed to stock the ship. This seed lacked a qualifying carrack yard. Retain ship prices pending a wider port sample, especially for the cog and carrack.

Garden income requires returning to collect. Six horses yield 42g/day on 1,050g of livestock. Eight herb beds cost 720g and grossed a median 757g across 30 days of local sales with daily market recovery, excluding seasons and events. This excludes the land cost. The plots pay back over roughly three seasons. Pre-existing excess plots remain usable. New placements enforce the limits. The workshop consumes timber and ore, and produces at most one tool per day. The kitchen preserves a daily fish. Fishing takes one game hour per attempt.

Inn expenses, weapons, vehicles, crew costs, traders, basic workshops, story rewards and bounties retain their prices. Production businesses, pedlars and captains use the changed market quotes. The simulation does not establish optimal play across all seeds, combat skill levels or combined passive businesses.

## Reproduce

Run these from the project root with Godot 4 in an isolated profile.

```
godot --headless --path . res://tests/economy_balance.tscn
godot --headless --path . res://tests/country.tscn
godot --headless --path . res://tools/route_sim.tscn -- --seeds=777 --days=10 --strategies=known,loop,oracle,sea
godot --headless --path . res://tools/route_sim.tscn -- --seeds=777 --days=30 --fleet
```
