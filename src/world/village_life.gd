extends RefCounted
## Times use the existing game clock. A bell keeps counters accessible after hours.
const HOURS := {
	"Inn": [0, 24], "Tavern": [10, 24], "Smithy": [7, 18], "Stable": [5, 20],
	"Workshop": [7, 19], "Traders": [8, 19], "Harbour": [5, 21],
	"Warehouse": [6, 20], "Customs": [8, 18], "Shipyard": [6, 18],
}


static func staffed(tab: String, hour: float) -> bool:
	if not HOURS.has(tab):
		return true
	return hour >= HOURS[tab][0] and hour < HOURS[tab][1]


static func destination(i: int, hour: float, shelter: bool, jobs: Array) -> String:
	var shift := (i % 4) * 0.18
	if shelter:
		return "Inn" if i % 2 == 0 or hour < 10 else "Tavern"
	if hour < 6 + shift or hour >= 22 + shift:
		return "Inn" if i != 0 else ""
	if hour >= 17 + shift:
		return "Tavern" if i % 3 != 0 else "Inn"
	if hour < 8 + shift or (hour >= 12 + shift and hour < 13.5 + shift):
		return "Market" if i % 2 == 0 or hour < 10 else "Tavern"
	if i == 0:
		return "Freight"
	if (floori(hour) + i) % 4 == 0:
		return "Market"
	if jobs.is_empty():
		return ""
	var job: String = jobs[(i - 1) % jobs.size()]
	return job if staffed(job, hour) else "Market"


## One fresh lead per town per day. Record the same prices as a tavern rumour.
static func overhear(tid: String) -> String:
	var notes: Dictionary = GameState.player.get("table_news", {})
	var old: Dictionary = notes.get(tid, {})
	if old.get("day", -1) == GameClock.day():
		return old.line
	var local: Market = GameState.markets[tid]
	var reach := Content.cfg_f("tavern.rumour_radius_tiles", 900)
	var best := 0
	var line := ""
	var destination_id := ""
	for town in GameState.world.towns:
		if town.id == tid or GameState.world.town_distance_tiles(tid, town.id) > reach:
			continue
		var other: Market = GameState.markets[town.id]
		for g in local.goods():
			if not other.stock.has(g) or local.available(g) < 1:
				continue
			var good := Content.get_entry("goods", g)
			if not good.get("tradeable", true) or good.get("contraband", false):
				continue
			var cost := local.buy_price(g)
			var offer := other.sell_price(g)
			if offer - cost <= best:
				continue
			best = offer - cost
			destination_id = town.id
			line = "“They were paying %d gold for %s in %s. I saw it here for %d.”" % [offer, str(good.name).to_lower(), GameState.town_name(town.id), cost]
	if destination_id == "":
		return "The carters compare their ledgers. Nobody has spotted a better price nearby today."
	GameState.record_prices(destination_id)
	line += "   •   Prices recorded on your map."
	notes[tid] = {"day": GameClock.day(), "line": line}
	GameState.player.table_news = notes
	return line


static func supper(tid: String) -> String:
	var market: Market = GameState.markets[tid]
	if GameState.health() >= GameState.health_max():
		return "You're already at full health."
	if market.available("grain") < 1:
		return "The kitchen has run out of grain."
	var cost := market.buy_price("grain") + 2
	if GameState.gold() < cost:
		return "You need %d gold for supper." % cost
	market.apply_buy("grain", 1)
	GameState.add_gold(-cost, "Tavern supper", tid)
	var before := GameState.health()
	GameState.heal(25)
	GameState.record_prices(tid)
	return "Warm bread and stew. You recover %d health for %d gold." % [roundi(GameState.health() - before), cost]
