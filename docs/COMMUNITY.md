# Community and the Free Coast

Open **J** and choose **Community**. You can make these decisions in any order and carry on playing after retirement. Permanent transfers ask for a second click. Closing the journal or changing pages cancels a pending transfer.

## People and Promises

A friend can ask for one unpaid delivery. Choose **Promise** to see what they need. Only **I promise** starts the deadline. You can still deliver a promise while an ordinary errand is active. Choose **Other news** if the carter greets you with news from the Salt Road.

Bring the full amount to that resident by the end of the second day after accepting. For example, a promise made on day 3 is due by the end of day 5. Check **J > Community** for all promises. The Legacies page shows the earliest open one.

- Deliver on time to become a confidant. If this friend later sends emergency gold, they send 10 extra.
- Miss the deadline and this friend stops offering emergency aid. Choose **Make amends** and bring one extra unit of the same good to restore trust. They remember the delay. The extra 10 gold is only for on-time deliveries.
- Both outcomes unlock the two stories below for residents without an assigned story. Neither resets a previous rescue.

### The Night Bell

Bring three timber and return two days later. Give the brother three days to mend the bell or pay a smith 21 gold to finish tomorrow. Sell the bell for 85 gold or hang it at the gate to halve the chance of night robbery on road trader legs to or from this town. This stacks with waystation protection.

### The Seed Tin

Bring four grain and return two days later. Pay 16 gold for a water cart or carry buckets for three days. Sell the seed for 70 gold or share it with local families. Shared seed supplies up to two grain each dawn until the market reaches its target stock.

## Personal stories

Finish an errand or deliver a letter, then speak to a friend with **E** and choose **Personal**. Resolve any active errand first. If the carter wants to discuss the Salt Road, choose **Other news**. Selecting a title assigns that story to this person, even if you leave to fetch the goods. Each story runs once per world and each person can tell one. If your only established weaver is available, save them for The Last Bolt.

**J > Community** lists the person, town, next step and earliest return day. There is no deadline. The final decision shows its consequences before you confirm. You can back out and return later. Visit again the following day to hear what happened.

### The Brass Key

Bring two herbs to a friend. Return two days later to help with their mother's treatment. Hire a nurse for 18 gold and return tomorrow, or give the family two days to work things out. Your choice changes the next conversation.

- **Stay with her** lets you visit for a full heal once per day starting the next day. A visit at full health leaves the tea available.
- **Open the doors** reopens the public dispensary. At dawn it consumes two herbs from the local market to make one medicine when medicine stock is below the market target. You give up private healing.

### The Last Bolt

Fund a stall and wait for three batches of cloth. Bring the merchant two cloth and return after three days. Pay a rider 24 gold to catch the cart and return tomorrow, or trust the helpers with the journey and return in three days.

- **Sign the contract** pays you 120 gold once. The guild takes the pattern and the stall continues at its usual pace.
- **Teach the pattern** keeps the pattern with the helpers. They can weave a second batch each dawn, leaving at least one wool on the market. You give up the contract payment.

## People

- Complete two favours for the same person. Letters count for both sender and recipient. Visit that person's town with 40 gold to sponsor a cloth stall. The owner keeps the proceeds. Each dawn with at least two wool on the local market, the stall converts one wool to one cloth. After three batches, speak to the owner again.
- A resident you helped on an earlier day can offer one rescue. Below 25 gold they can send 25 gold. An established cloth merchant sends 40 gold after three batches. At 40% health or less they offer full healing first. Accepting either uses their offer. Returning for more errands preserves the business and rescue history.
- After choosing a smokehouse or depot, ask the carter about the choice. The answer changes again when the Free Coast opens.
- After four completed road legs, a hired trader can take over the route. The trader keeps the cargo, capital, route and next departure. They gain no access to your warehouses or purse. They continue to buy and sell on the same markets, face road risks and pay their own guard. You receive no further payments or automatic price reports from them. A bankrupt owner can travel empty. Ships remain in the fleet.

## Public works

- Rent a regular harbour warehouse, empty it and settle any arrears. Donate it in that port to create a public granary. The town takes one grain into reserve each dawn when local stock exceeds 12, up to 12 stored. Below 12, it releases one if available. The bonded warehouse remains separate.
- Establish Market Square through **A Town of Our Own**. After four successful markets, empty its chest and stand within four tiles. Confirm the waystation to give up storage and protect the chest, nearest tent and nearest fire within six tiles from dismantling. Road traders face half the usual robbery risk on legs to or from that settlement's neighbouring town.
- Publishing **The Last Atlas** reveals the towns. Every dawn, a rival checks one road, choosing the most profitable good in either direction. If there is a positive margin and spare stock, one unit moves between the markets. Community records the most recent shipment. Keeping the shrine secret still provides daily healing. Previously published atlases also enable competition.

## Goals and endings

The Legacies page shows the earliest accepted deadline, tracked next action and the Free Coast chapter goal. M then L centres the map on a tracked destination. Select Nothing to turn off tracking. Finish the crossing to receive a founder's chronicle and the choice to retire or travel on. The atlas and settlement can be pursued independently.

## Implementation

Save v16 adds GameState.community and optional fields on existing contacts. New daily effects are guarded by the last processed day. GameState stores independent traders separately and TradingHouse advances them on the normal hourly clock. Community tuning lives in data/legacies.json. Test with Godot 4.7 using:

    godot --headless --path . res://tests/test_runner.tscn -- test_promises test_personal_stories test_community test_traders test_errands test_sea test_save_roundtrip
    godot --headless --path . res://tests/legacy_test.tscn
