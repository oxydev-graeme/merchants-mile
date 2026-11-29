extends Node
## The live game: world model, markets, player data, price knowledge and quests.
## Everything that must survive a save lives here (or in GameClock), never on scene nodes.
## Scene nodes read from and write to GameState; GameState never holds node references.

var world: WorldModel
var markets: Dictionary = {}       ## town_id -> Market
var quests: QuestSystem
var market_events: MarketEvents   ## shortages, gluts, festivals; see src/economy/market_events.gd
var player: Dictionary = {}        ## gold, cargo {good: qty}, health, last_town, transport, pos (only in saves)
var known_prices: Dictionary = {}  ## town_id -> {"day", "hour", "buy": {g: int}, "sell": {g: int}, "stock": {g: int}}
var visited: Dictionary = {}       ## town_id -> true
var current_town_id: String = ""   ## town the player is standing in, or ""
var stats: Dictionary = {}         ## counters for fun and future achievements
var structures: Dictionary = {}    ## tile Vector2i -> {"id", "x", "y", ["lit_until"], ["storage": {g: qty}]}
var _fires: Array[Vector2i] = []   ## tiles of campfires (cache for the per-frame safe-zone checks)


func _ready() -> void:
	Events.hour_changed.connect(_on_hour)
	Events.day_started.connect(_on_day)
	Events.player_entered_town.connect(hear_news, CONNECT_DEFERRED)  # after "You enter"
	Events.market_event_started.connect(_on_market_event_started)
	# Forward game events to quest templates (QuestSystem is recreated per game, GameState isn't).
	Events.mob_killed.connect(func(id, pos): _to_quests("mob_killed", {"mob_id": id, "position": pos}))
	Events.player_entered_town.connect(func(tid): _to_quests("entered_town", {"town_id": tid}))
	Events.trade_done.connect(func(tid, g, n, total, is_buy): _to_quests("trade", {"town_id": tid, "good": g, "qty": n, "total": total, "is_buy": is_buy}))


func _to_quests(event: String, args: Dictionary) -> void:
	if quests:
		quests.broadcast(event, args)


# --- Lifecycle -----------------------------------------------------------------

func has_game() -> bool:
	return world != null


func new_game(seed_value: int = -1) -> void:
	if seed_value < 0:
		seed_value = Content.cfg_i("world.seed", 0)
	if seed_value <= 0:
		seed_value = randi() % 1000000 + 1
	world = WorldGen.generate(seed_value)
	Mining.reset()
	Pedlars.reset()
	_build_markets()
	var start: Dictionary = world.towns[0]
	player = {
		"gold": Content.cfg_i("player.start_gold", 200),
		"cargo": {},
		"health": Content.cfg_f("player.health_max", 100.0),
		"last_town": start.id,
		"transport": "",
	}
	known_prices = {}
	visited = {}
	current_town_id = ""
	stats = {"trades": 0, "profit": 0, "deaths": 0, "kills": 0, "quests_done": 0}
	structures = {}
	_fires = []
	quests = QuestSystem.new()
	GameClock.set_time(Content.cfg_f("time.start_hour", 8.0))
	market_events = MarketEvents.new()
	market_events.on_day(GameClock.day(), world.tile_center(start.tile), Content.cfg_i("market_events.start_events", 3))


func _build_markets() -> void:
	markets = {}
	for t in world.towns:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([world.world_seed, t.id])
		markets[t.id] = Market.create(t, rng)


func _on_hour(_day: int, _hour: int) -> void:
	if world == null:
		return
	for m in markets.values():
		m.tick_hours(1.0)
	quests.on_hour()


func _on_day(day: int) -> void:
	if world == null:
		return
	var near := world.town_position(str(player.get("last_town", world.towns[0].id)))
	market_events.on_day(day, near)


## Hear the news in a town (on entering it, or when something starts while you're there).
func hear_news(town_id: String) -> void:
	if world == null or market_events == null:
		return
	var fresh := market_events.hear_news_at(town_id)
	if fresh.is_empty():
		return
	if fresh.size() <= 2:
		for e in fresh:
			Events.message.emit("News: " + market_events.headline(e))
	else:
		Events.message.emit("You hear %d pieces of news. The notice board has them." % fresh.size())
	Events.news_heard.emit(fresh)


## Running market events the player hasn't heard about yet.
func events_unheard() -> Array:
	return market_events.active.filter(func(e): return not market_events.heard.has(str(e.uid)))


func _on_market_event_started(_ev: Dictionary) -> void:
	if current_town_id != "":
		hear_news(current_town_id)


# --- Player ----------------------------------------------------------------------

func gold() -> int:
	return int(player.get("gold", 0))


func add_gold(amount: int) -> void:
	player.gold = gold() + amount
	Events.inventory_changed.emit()


func health() -> float:
	return float(player.get("health", 0.0))


func health_max() -> float:
	return Content.cfg_f("player.health_max", 100.0)


func heal(amount: float) -> void:
	player.health = minf(health_max(), health() + amount)


## Returns true if this damage killed the player.
func damage_player(amount: float) -> bool:
	player.health = maxf(0.0, health() - amount)
	Events.player_damaged.emit(amount)
	return health() <= 0.0


## Called by main after the player dies: cargo lost, health restored at the last town.
func handle_death() -> void:
	player.cargo = {}
	player.health = health_max()
	stats.deaths = int(stats.get("deaths", 0)) + 1
	Events.inventory_changed.emit()
	Events.player_died.emit()
	quests.broadcast("player_died", {})


# --- Cargo -----------------------------------------------------------------------

func cargo() -> Dictionary:
	return player.get("cargo", {})


func cargo_qty(g: String) -> int:
	return int(cargo().get(g, 0))


func base_capacity() -> float:
	return Content.cfg_f("player.cargo_capacity", 60.0)


func capacity() -> float:
	return base_capacity() + float(transport().get("capacity", 0.0))


func cargo_weight() -> float:
	var w := 0.0
	for g in cargo():
		w += float(Content.get_entry("goods", g).get("weight", 1.0)) * int(cargo()[g])
	return w


func free_capacity() -> float:
	return capacity() - cargo_weight()


## Adds up to qty units that fit; returns how many were added.
func add_cargo(g: String, qty: int) -> int:
	var wt := float(Content.get_entry("goods", g).get("weight", 1.0))
	var fit := qty if wt <= 0.0 else mini(qty, floori((free_capacity() + 0.0001) / wt))
	if fit <= 0:
		return 0
	player.cargo[g] = cargo_qty(g) + fit
	Events.inventory_changed.emit()
	return fit


func remove_cargo(g: String, qty: int) -> int:
	var n := mini(qty, cargo_qty(g))
	if n <= 0:
		return 0
	var left := cargo_qty(g) - n
	if left <= 0:
		player.cargo.erase(g)
	else:
		player.cargo[g] = left
	Events.inventory_changed.emit()
	return n


# --- Transport (pack animals and carts, data/transports.json) --------------------

func transport_id() -> String:
	return str(player.get("transport", ""))


## The owned transport's data entry, or {} when on foot.
func transport() -> Dictionary:
	return Content.get_entry("transports", transport_id())


## Walking speed multiplier from the transport; carts crawl off the road.
func speed_mult(on_paved: bool) -> float:
	var t := transport()
	if t.is_empty():
		return 1.0
	return float(t.get("road_speed", 1.0)) if on_paved else float(t.get("offroad_speed", 1.0))


func transports_sold_in(town_id: String) -> Array:
	var tt := str(world.town_by_id.get(town_id, {}).get("type", ""))
	return Content.all("transports").filter(func(t): return t.get("sold_by", []).has(tt))


## What the stable pays for a transport you own.
func resale_value(id: String) -> int:
	return floori(int(Content.get_entry("transports", id).get("price", 0)) * Content.cfg_f("transport.resale_fraction", 0.5))


## Net cost of switching to transport `id` here (the old one is traded in).
func transport_cost(id: String) -> int:
	var cost := int(Content.get_entry("transports", id).get("price", 0))
	return cost - (resale_value(transport_id()) if transport_id() != "" else 0)


## Buy a transport, trading in the current one. Returns "" on success or the reason it failed.
func buy_transport(town_id: String, id: String) -> String:
	var t := Content.get_entry("transports", id)
	if t.is_empty() or not transports_sold_in(town_id).has(t):
		return "That isn't sold here."
	if id == transport_id():
		return "You already own one."
	var cost := transport_cost(id)
	if gold() < cost:
		return "You can't afford it."
	if base_capacity() + float(t.capacity) + 0.0001 < cargo_weight():
		return "Your cargo wouldn't fit. Sell some first."
	player.gold = gold() - cost
	player.transport = id
	stats.transport_spent = int(stats.get("transport_spent", 0)) + cost
	Events.transport_changed.emit(id)
	Events.inventory_changed.emit()
	return ""


## Sell the current transport back to a stable. Returns "" or the reason it failed.
func sell_transport() -> String:
	if transport_id() == "":
		return "You have nothing to sell."
	if base_capacity() + 0.0001 < cargo_weight():
		return "You couldn't carry your cargo on foot. Sell some first."
	add_gold(resale_value(transport_id()))
	player.transport = ""
	Events.transport_changed.emit("")
	Events.inventory_changed.emit()
	return ""


# --- Structures (base building, data/structures.json) ------------------------------
# One structure per tile. Built from goods in your cargo; dismantling refunds half.
# Campfires burn fuel (lit_until is in GameClock.total_hours) and make a safe zone while lit.

func structure_at(t: Vector2i) -> Dictionary:
	return structures.get(t, {})


func structure_def(t: Vector2i) -> Dictionary:
	return Content.get_entry("structures", str(structure_at(t).get("id", "")))


func can_afford_structure(id: String) -> bool:
	var cost: Dictionary = Content.get_entry("structures", id).get("cost", {})
	for g in cost:
		if cargo_qty(g) < int(cost[g]):
			return false
	return true


## Why `id` can't be built on tile `t`, or "" if it can (ignores the player's own position).
func build_blocker(id: String, t: Vector2i) -> String:
	var def := Content.get_entry("structures", id)
	if def.is_empty():
		return "Unknown structure."
	if not structure_at(t).is_empty():
		return "Something is already built there."
	if not world.is_walkable(t):
		return "You can't build there."
	if world.is_override(t) and not (def.get("allow_on_road", false) and world.is_paved(t)):
		return "Don't block the road." if world.is_paved(t) else "You can't build there."
	var near := world.nearest_town(world.tile_center(t))
	if not near.is_empty() and near.distance < world.town_radius_px(near.town) + 2.0 * world.tile_size:
		return "The townsfolk won't let you build this close to town."
	if not can_afford_structure(id):
		return "You need %s." % cost_text(def.get("cost", {}))
	return ""


## Build `id` on tile `t`, paying from cargo. Returns "" or the reason it failed.
func build(id: String, t: Vector2i) -> String:
	var why := build_blocker(id, t)
	if why != "":
		return why
	var def := Content.get_entry("structures", id)
	var cost: Dictionary = def.get("cost", {})
	for g in cost:
		remove_cargo_silent(g, int(cost[g]))
	var s := {"id": id, "x": t.x, "y": t.y}
	if def.has("fuel_good"):
		s.lit_until = GameClock.total_hours + float(def.get("start_fuel_hours", 0.0))
	if def.has("storage"):
		s.storage = {}
	structures[t] = s
	_index_structures()
	stats.built = int(stats.get("built", 0)) + 1
	Events.inventory_changed.emit()
	Events.structure_built.emit(t)
	return ""


## Take a structure down, refunding half its cost (what fits in your cargo). Returns "" or why not.
func dismantle(t: Vector2i) -> String:
	var s := structure_at(t)
	if s.is_empty():
		return "There's nothing to take down."
	if not storage_of(t).is_empty():
		return "Empty the chest first."
	var def := structure_def(t)
	var cost: Dictionary = def.get("cost", {})
	var lost := 0
	for g in cost:
		var back := floori(int(cost[g]) / 2.0)
		lost += back - add_cargo(g, back)
	structures.erase(t)
	_index_structures()
	Events.inventory_changed.emit()
	Events.structure_removed.emit(t)
	return "" if lost == 0 else "You had no room for some of the salvage."


func cost_text(cost: Dictionary) -> String:
	var parts: Array = []
	for g in cost:
		parts.append("%d %s" % [int(cost[g]), str(Content.get_entry("goods", g).get("name", g)).to_lower()])
	return ", ".join(parts)


# Fire ---------------------------------------------------------------------------

func is_lit(t: Vector2i) -> bool:
	return float(structure_at(t).get("lit_until", -1.0)) > GameClock.total_hours


func fuel_hours_left(t: Vector2i) -> float:
	return maxf(0.0, float(structure_at(t).get("lit_until", 0.0)) - GameClock.total_hours)


## Put one unit of the fire's fuel good on it. Returns "" or why not.
func feed_fire(t: Vector2i) -> String:
	var def := structure_def(t)
	if not def.has("fuel_good"):
		return "That doesn't burn."
	var fuel := str(def.fuel_good)
	var per := float(def.get("hours_per_fuel", 6.0))
	if fuel_hours_left(t) + per > float(def.get("max_fuel_hours", 24.0)) + 0.01:
		return "The fire is already well stocked."
	if cargo_qty(fuel) < 1:
		return "You have no %s to burn." % str(Content.get_entry("goods", fuel).get("name", fuel)).to_lower()
	remove_cargo(fuel, 1)
	structures[t].lit_until = maxf(GameClock.total_hours, float(structures[t].get("lit_until", 0.0))) + per
	Events.fire_fed.emit(t)
	return ""


## The lit fire whose safe zone covers `pos` (radius scaled by `margin`):
## {"tile", "center", "radius"} or {}. Creatures stay out, spawns don't happen.
func camp_at(pos: Vector2, margin: float = 1.0) -> Dictionary:
	for t in _fires:
		if not is_lit(t):
			continue
		var r := float(Content.get_entry("structures", str(structures[t].id)).get("safe_radius", 0.0)) * world.tile_size * margin
		var c := world.tile_center(t)
		if pos.distance_to(c) < r:
			return {"tile": t, "center": c, "radius": r}
	return {}


func _index_structures() -> void:
	_fires.clear()
	for t in structures:
		if Content.get_entry("structures", str(structures[t].id)).has("safe_radius"):
			_fires.append(t)


# Rest ---------------------------------------------------------------------------

## Game hours from now until the next wake-up time.
func hours_until_wake() -> float:
	var diff := fposmod(Content.cfg_f("time.wake_hour", 7.0) - GameClock.hour_f(), 24.0)
	return 24.0 if diff < 0.01 else diff


## Sleep in a tent until morning. Needs a lit fire covering the tent that lasts the night.
## `threatened` = a creature is chasing you. Returns "" or why not.
func rest_in_tent(t: Vector2i, threatened: bool) -> String:
	if not structure_def(t).get("rest", false):
		return "You can't sleep there."
	if threatened:
		return "You can't sleep with something hunting you."
	var camp := camp_at(world.tile_center(t))
	if camp.is_empty():
		return "It's too dangerous to sleep without a fire nearby."
	var need := hours_until_wake()
	if fuel_hours_left(camp.tile) < need:
		return "The fire won't last until morning. It needs %d more hours of fuel." % ceili(need - fuel_hours_left(camp.tile))
	GameClock.skip_to_hour(Content.cfg_f("time.wake_hour", 7.0))
	heal(9999)
	stats.nights_camped = int(stats.get("nights_camped", 0)) + 1
	return ""


# Storage ------------------------------------------------------------------------

func storage_of(t: Vector2i) -> Dictionary:
	return structure_at(t).get("storage", {})


func storage_capacity(t: Vector2i) -> float:
	return float(structure_def(t).get("storage", 0.0))


func storage_weight(t: Vector2i) -> float:
	var w := 0.0
	var st := storage_of(t)
	for g in st:
		w += float(Content.get_entry("goods", g).get("weight", 1.0)) * int(st[g])
	return w


## Move up to qty units of a good from cargo into a chest. Returns how many moved.
func store(t: Vector2i, g: String, qty: int) -> int:
	if not structure_at(t).has("storage"):
		return 0
	var wt := float(Content.get_entry("goods", g).get("weight", 1.0))
	var room := storage_capacity(t) - storage_weight(t)
	var n := mini(qty, cargo_qty(g))
	if wt > 0.0:
		n = mini(n, floori((room + 0.0001) / wt))
	if n <= 0:
		return 0
	remove_cargo_silent(g, n)
	var st: Dictionary = structures[t].storage
	st[g] = int(st.get(g, 0)) + n
	Events.inventory_changed.emit()
	Events.storage_changed.emit(t)
	return n


## Move up to qty units of a good from a chest into cargo. Returns how many moved.
func take(t: Vector2i, g: String, qty: int) -> int:
	var st := storage_of(t)
	var n := add_cargo(g, mini(qty, int(st.get(g, 0))))
	if n <= 0:
		return 0
	var left := int(st[g]) - n
	if left <= 0:
		st.erase(g)
	else:
		st[g] = left
	Events.storage_changed.emit(t)
	return n


# --- Trading ---------------------------------------------------------------------

## Buy up to qty units one at a time (price rises as stock falls). Returns units bought.
func buy(town_id: String, g: String, qty: int) -> int:
	var m: Market = markets[town_id]
	var wt := float(Content.get_entry("goods", g).get("weight", 1.0))
	var n := 0
	var spent := 0
	while n < qty:
		var p := m.buy_price(g)
		if m.available(g) < 1 or gold() < p or free_capacity() + 0.0001 < wt:
			break
		player.gold = gold() - p
		m.apply_buy(g, 1)
		player.cargo[g] = cargo_qty(g) + 1
		spent += p
		n += 1
	if n > 0:
		stats.trades = int(stats.get("trades", 0)) + 1
		stats.profit = int(stats.get("profit", 0)) - spent
		Events.trade_done.emit(town_id, g, n, spent, true)
		Events.inventory_changed.emit()
		record_prices(town_id)
	return n


## Sell up to qty units one at a time (price falls as stock rises). Returns units sold.
func sell(town_id: String, g: String, qty: int) -> int:
	var m: Market = markets[town_id]
	var n := 0
	var earned := 0
	while n < qty and cargo_qty(g) > 0:
		var p := m.sell_price(g)
		player.gold = gold() + p
		m.apply_sell(g, 1)
		remove_cargo_silent(g, 1)
		earned += p
		n += 1
	if n > 0:
		stats.trades = int(stats.get("trades", 0)) + 1
		stats.profit = int(stats.get("profit", 0)) + earned
		Events.trade_done.emit(town_id, g, n, earned, false)
		Events.inventory_changed.emit()
		record_prices(town_id)
	return n


func remove_cargo_silent(g: String, qty: int) -> void:
	var left := cargo_qty(g) - qty
	if left <= 0:
		player.cargo.erase(g)
	else:
		player.cargo[g] = left


## Remember this town's current prices (the player only knows prices they have seen).
func record_prices(town_id: String) -> void:
	var m: Market = markets[town_id]
	var rec := {"day": GameClock.day(), "hour": int(GameClock.hour_f()), "buy": {}, "sell": {}, "stock": {}}
	for g in m.goods():
		rec.buy[g] = m.buy_price(g)
		rec.sell[g] = m.sell_price(g)
		rec.stock[g] = m.available(g)
	known_prices[town_id] = rec


## Best known place to sell a good, excluding one town: {"town_id", "price", "day"} or {}.
func best_known_sell(g: String, exclude_town: String = "") -> Dictionary:
	var best := {}
	for tid in known_prices:
		if tid == exclude_town:
			continue
		var p := int(known_prices[tid].sell.get(g, 0))
		if p > int(best.get("price", 0)):
			best = {"town_id": tid, "price": p, "day": int(known_prices[tid].day)}
	return best


func town_name(town_id: String) -> String:
	return str(world.town_by_id.get(town_id, {}).get("name", "?"))


func town_type_name(town_id: String) -> String:
	var t: Dictionary = world.town_by_id.get(town_id, {})
	return str(Content.get_entry("town_types", str(t.get("type", ""))).get("name", ""))


# --- Save / load -----------------------------------------------------------------

func to_save() -> Dictionary:
	var mk := {}
	for tid in markets:
		mk[tid] = markets[tid].to_save()
	return {
		"seed": world.world_seed,
		"player": player.duplicate(true),
		"markets": mk,
		"known_prices": known_prices.duplicate(true),
		"visited": visited.duplicate(),
		"quests": quests.to_save(),
		"stats": stats.duplicate(),
		"structures": structures.values().map(func(x): return x.duplicate(true)),
		"market_events": market_events.to_save(),
		"mined": world.removed.keys().map(func(t): return [t.x, t.y]),
	}


func from_save(d: Dictionary) -> void:
	world = WorldGen.generate(int(d.seed))
	for m in d.get("mined", []):
		world.removed[Vector2i(int(m[0]), int(m[1]))] = true
	world.clear_prop_cache()
	Mining.reset()
	Pedlars.reset()
	_build_markets()
	var mk: Dictionary = d.get("markets", {})
	for tid in mk:
		if markets.has(tid):
			markets[tid].from_save(mk[tid])
	player = d.get("player", {})
	var cg := {}
	for g in player.get("cargo", {}):  # JSON numbers come back as floats
		if Content.has("goods", g):
			cg[g] = int(player.cargo[g])
	player.cargo = cg
	player.gold = int(player.get("gold", 0))
	if not Content.has("transports", str(player.get("transport", ""))):
		player.transport = ""
	known_prices = d.get("known_prices", {})
	visited = d.get("visited", {})
	stats = d.get("stats", {})
	current_town_id = ""
	structures = {}
	for e in d.get("structures", []):
		if typeof(e) != TYPE_DICTIONARY or not Content.has("structures", str(e.get("id", ""))):
			continue
		var t := Vector2i(int(e.get("x", 0)), int(e.get("y", 0)))
		var s := {"id": str(e.id), "x": t.x, "y": t.y}
		if e.has("lit_until"):
			s.lit_until = float(e.lit_until)
		if e.has("storage"):
			var st := {}
			for g in e.storage:  # JSON numbers come back as floats
				if Content.has("goods", g):
					st[g] = int(e.storage[g])
			s.storage = st
		structures[t] = s
	_index_structures()
	quests = QuestSystem.new()
	quests.from_save(d.get("quests", {}))
	market_events = MarketEvents.new()
	market_events.from_save(d.get("market_events", {}))
