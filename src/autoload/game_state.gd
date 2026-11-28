extends Node
## The live game: world model, markets, player data, price knowledge and quests.
## Everything that must survive a save lives here (or in GameClock), never on scene nodes.
## Scene nodes read from and write to GameState; GameState never holds node references.

var world: WorldModel
var markets: Dictionary = {}       ## town_id -> Market
var quests: QuestSystem
var player: Dictionary = {}        ## gold, cargo {good: qty}, health, last_town, transport, pos (only in saves)
var known_prices: Dictionary = {}  ## town_id -> {"day", "hour", "buy": {g: int}, "sell": {g: int}, "stock": {g: int}}
var visited: Dictionary = {}       ## town_id -> true
var current_town_id: String = ""   ## town the player is standing in, or ""
var stats: Dictionary = {}         ## counters for fun and future achievements


func _ready() -> void:
	Events.hour_changed.connect(_on_hour)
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
	quests = QuestSystem.new()
	GameClock.set_time(Content.cfg_f("time.start_hour", 8.0))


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
	}


func from_save(d: Dictionary) -> void:
	world = WorldGen.generate(int(d.seed))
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
	quests = QuestSystem.new()
	quests.from_save(d.get("quests", {}))
