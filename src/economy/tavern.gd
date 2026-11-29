class_name Tavern
extends RefCounted
## The tavern: buy a drink to get your breath back (full stamina, a little health) and hear a
## rumour. Rumours are useful: news of a market event you haven't heard yet, or the going
## prices in a town within earshot (recorded as if you'd been there, so they show on the map
## and in "Best known elsewhere"). A few rumours a day per player; after that the drinkers
## have nothing new. Tuning in config.json "tavern".

const FLAVOUR := [
	"An old drover says the wolves are bolder this year. Nobody argues.",
	"Someone swears they saw lights moving in the hills after dark. Someone else laughs too loudly.",
	"A carter complains the roads are worse every spring and the tolls never go down.",
	"The barkeep says a fire and a full belly will see you through most nights out there.",
	"Two miners argue over whether a good pick is worth more than a good mule.",
]


## Buys a drink in `town_id`. Returns what to show the player.
static func drink(town_id: String) -> String:
	var cost := Content.cfg_i("tavern.drink_cost", 3)
	if GameState.gold() < cost:
		return "You can't afford a drink."
	GameState.add_gold(-cost)
	GameState.heal(Content.cfg_f("tavern.heal", 10.0))
	Events.tavern_drink.emit(town_id)
	var day := GameClock.day()
	var d: Dictionary = GameState.player.get("drinks", {})
	if int(d.get("day", -1)) != day:
		d = {"day": day, "n": 0}
	d.n = int(d.n) + 1
	GameState.player["drinks"] = d
	if int(d.n) > Content.cfg_i("tavern.rumours_per_day", 3):
		return "You nurse your drink. Nobody has anything new to tell you today."
	return rumour(town_id)


static func rumours_left() -> int:
	var d: Dictionary = GameState.player.get("drinks", {})
	var used := int(d.get("n", 0)) if int(d.get("day", -1)) == GameClock.day() else 0
	return maxi(0, Content.cfg_i("tavern.rumours_per_day", 3) - used)


## One rumour: unheard news if there is any (most of the time), else a nearby town's prices.
static func rumour(town_id: String) -> String:
	var me := GameState.events_unheard()
	if not me.is_empty() and randf() < 0.6:
		var ev: Dictionary = me[randi() % me.size()]
		GameState.market_events.heard[str(ev.uid)] = true
		Events.news_heard.emit([ev])
		return "Over the noise you catch: \"%s\"" % GameState.market_events.headline(ev)
	var other := _town_to_overhear(town_id)
	if other != "":
		GameState.record_prices(other)
		return _price_line(other)
	return FLAVOUR[randi() % FLAVOUR.size()]


## A town within earshot whose prices you know least well (never seen beats seen long ago).
static func _town_to_overhear(town_id: String) -> String:
	var w := GameState.world
	var reach := Content.cfg_f("tavern.rumour_radius_tiles", 900.0)
	var best := ""
	var best_age := -1.0
	for t in w.towns:
		if t.id == town_id or w.town_distance_tiles(town_id, t.id) > reach:
			continue
		var kp: Dictionary = GameState.known_prices.get(t.id, {})
		var age := 1e9 if kp.is_empty() else (GameClock.day() - int(kp.day)) * 24.0 + randf()
		if age > best_age:
			best_age = age
			best = t.id
	return best


static func _price_line(tid: String) -> String:
	var m: Market = GameState.markets[tid]
	var cheap := ""
	var dear := ""
	var lo := INF
	var hi := 0.0
	for g in m.goods():
		var good := Content.get_entry("goods", g)
		if not good.get("tradeable", true):
			continue
		var base := maxf(1.0, float(good.get("base_price", 1)))
		var buy := m.buy_price(g) / base
		var sell := m.sell_price(g) / base
		if buy < lo:
			lo = buy
			cheap = g
		if sell > hi:
			hi = sell
			dear = g
	var n := func(g: String) -> String: return str(Content.get_entry("goods", g).get("name", g)).to_lower()
	return "A trader just in from %s says %s is going for %d there, and they'll pay %d for %s. (Their prices are noted on your map.)" % [
		GameState.town_name(tid), n.call(cheap), m.buy_price(cheap), m.sell_price(dear), n.call(dear)]
