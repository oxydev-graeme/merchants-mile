extends Node
## Global signal bus. Systems talk through these signals so they never need direct references
## to each other. Add a signal here when a new system needs to announce something.

## A line for the on-screen message log.
signal message(text: String)

# Time
signal hour_changed(day: int, hour: int)
signal day_started(day: int)
signal phase_changed(phase: String)  # "dawn", "day", "dusk", "night"

# Player
signal player_entered_town(town_id: String)
signal player_left_town(town_id: String)
signal player_damaged(amount: float)
signal player_died()
signal inventory_changed()
signal transport_changed(transport_id: String)  # "" = on foot
signal tavern_drink(town_id: String)  # bought a drink: the player gets their breath back

# Economy
signal trade_done(town_id: String, good_id: String, qty: int, total_price: int, is_buy: bool)
signal standing_changed(town_id: String, rank: int)  # reached a new rank (see Standing)
signal town_changed(town_id: String)  # grew or shrank a size band: its layout was redone (see Prosperity)
signal workshop_changed()  # a workshop finished a batch, was loaded or emptied (see Workshops)
signal traders_changed()  # a hired trader was hired, arrived somewhere or left (see TradingHouse)

# Market events (ev is the event Dictionary, see src/economy/market_events.gd)
signal market_event_started(ev: Dictionary)
signal market_event_ended(ev: Dictionary)
signal news_heard(events: Array)

# Combat
signal mob_killed(mob_id: String, position: Vector2)
signal mob_alerted(mob_id: String)  # a mob noticed the player and gives chase
signal mob_hit(mob_id: String)

# Building (tile is the structure's tile; see GameState "Structures")
signal structure_built(tile: Vector2i)
signal structure_removed(tile: Vector2i)
signal fire_fed(tile: Vector2i)
signal storage_changed(tile: Vector2i)

# World (tile = the mined rock's tile, or a prop's anchor tile)
signal rock_struck(tile: Vector2i, broke: bool, material: String)  ## material: "stone" or "wood" (picks the sound)
signal world_changed(tile: Vector2i)  # the world model changed here: chunk views re-read it
signal tree_felled(tile: Vector2i, dir: float)  # before world_changed: the view lets it fall (dir -1 left, 1 right)
signal ground_item_added(id: int, from: Vector2, delay: float)  # GameState.ground; from/delay are view hints
signal ground_item_removed(id: int)
signal item_picked_up(good_id: String, qty: int)

# Quests (quest is the quest Dictionary, see src/quests/quest_system.gd)
signal quest_added(quest: Dictionary)
signal quest_completed(quest: Dictionary)
signal quest_failed(quest: Dictionary, reason: String)

# Tolls and smuggling (Tolls, Smugglers)
signal toll_paid(amount: int)
signal contraband_seized(units: int)
signal gear_broke(good: String)          ## a tool or weapon wore out (Gear)
signal villager_talked(town_id: String, index: int)

# The sea (Ports, Fleet)
signal voyage_booked(plan: Dictionary)   ## a passage or a sailing on your own ship: the voyage card shows it
signal player_sailed(town_id: String)    ## the voyage is over: put the player on that port's quay
signal site_added(site: Dictionary)      ## a place appeared at runtime (a ship sank and washed up)
signal fleet_changed()                   ## a ship was bought, sold, repaired, routed or sank
