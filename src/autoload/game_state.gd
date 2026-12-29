extends Node
## The live game: world model, markets, player data, price knowledge and quests.
## Everything that must survive a save lives here (or in GameClock), never on scene nodes.
## Scene nodes read from and write to GameState; GameState never holds node references.

var world: WorldModel
var markets: Dictionary = {}       ## town_id -> Market
var quests: QuestSystem
var market_events: MarketEvents   ## shortages, gluts, festivals; see src/economy/market_events.gd
const Company := preload("res://src/economy/company.gd")
const Home := preload("res://src/world/home.gd")
const Almanac := preload("res://src/world/almanac.gd")
var player: Dictionary = {}        ## gold, cargo {good: qty}, health, last_town, transport, pos (only in saves)
var known_prices: Dictionary = {}  ## town_id -> {"t" (GameClock hour seen), "day", "hour", "buy": {g: int}, "sell": {g: int}, "stock": {g: int}}
var visited: Dictionary = {}       ## town_id -> true
var current_town_id: String = ""   ## town the player is standing in, or ""
const Settlement = preload("res://src/quests/settlement.gd")
const Community = preload("res://src/quests/community.gd")
var community: Dictionary = {}
var contacts: Dictionary = {}  # Last favour and count per resident.
var accounts: Array = []  # Immutable entries, oldest first. See record_gold.
var stats: Dictionary = {}         ## counters for fun and future achievements
var structures: Dictionary = {}    ## tile Vector2i -> {"id", "x", "y", ["lit_until"], ["storage": {g: qty}]}
var _fires: Array[Vector2i] = []   ## tiles of campfires (cache for the per-frame safe-zone checks)
var ground: Dictionary = {}        ## id -> {"good", "qty", "x", "y", "t" (GameClock hour dropped)}: pickups lying about
var legacy: Dictionary = {}
var growth: Dictionary = {}        ## town_id -> {"p", "band", "supplied", ["pending"]}: towns that grow (Prosperity)
var plots: Dictionary = {}         ## town_id -> {"id" (workshop structure or ""), ["workshop"]}: plots bought in town (Workshops)
var traders: Array = []            ## hired traders (TradingHouse)
var sites: Dictionary = {}         ## site id -> {"seen", "looted", "prayed"}: ruins, shrines, wrecks (Sites)
var explored := PackedByteArray()  ## 1 per chunk the player has seen or bought a map of (Fog)
var sea: Dictionary = {}           ## charts, sailed lanes, stabled animals, warehouses, lighthouses, havens, wrecks (Ports)
var player_px := Vector2.INF      ## the player's position this frame (set by main; not saved)
var _next_ground_id := 1


func _ready() -> void:
	Events.hour_changed.connect(_on_hour)
	Events.day_started.connect(_on_day)
	Events.player_entered_town.connect(hear_news, CONNECT_DEFERRED)  # after "You enter"
	Events.market_event_started.connect(_on_market_event_started)
	# Forward game events to quest templates (QuestSystem is recreated per game, GameState isn't).
	Events.mob_killed.connect(func(id, pos): _to_quests("mob_killed", {"mob_id": id, "position": pos}))
	Events.player_entered_town.connect(func(tid): _to_quests("entered_town", {"town_id": tid}))
	Events.trade_done.connect(func(tid, g, n, total, is_buy): _to_quests("trade", {"town_id": tid, "good": g, "qty": n, "total": total, "is_buy": is_buy}))
	Events.trade_done.connect(func(tid, g, _n, total, is_buy): Standing.on_trade(tid, g, total, is_buy))
	Events.trade_done.connect(_on_trade_for_growth)
	Events.quest_completed.connect(func(q): Prosperity.note_quest(str(q.town_id)))
	Events.trade_done.connect(FirstMile.on_trade)
	Events.quest_completed.connect(FirstMile.on_quest_completed)
	Events.player_entered_town.connect(func(_tid): FirstMile.refresh(), CONNECT_DEFERRED)
	Events.player_left_town.connect(func(_tid): FirstMile.settle())
	Events.player_left_town.connect(func(tid): Prosperity.on_left_town(tid))


func _on_trade_for_growth(tid: String, g: String, n: int, _total: int, is_buy: bool) -> void:
	if not is_buy:
		Prosperity.note_supply(tid, g, n)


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
	legacy = {}
	growth = {}
	Mining.reset()
	Pedlars.reset()
	TradingHouse.reset()
	SeaLanes.reset()
	sea = {}
	_build_markets()
	var start: Dictionary = world.towns[0]
	player = {
		"gold": Content.cfg_i("player.start_gold", 200),
		"cargo": {},
		"relics": {}, "worn_relics": {}, "rooms": {}, "company": {}, "dog": "",
		"health": Content.cfg_f("player.health_max", 100.0),
		"last_town": start.id,
		"transport": "",
		"fresh": {},
		"maps": {},
		"paid": {},
	}
	known_prices = {}
	visited = {}
	current_town_id = ""
	community = Community.empty()
	contacts = {}
	accounts = []
	stats = {"trades": 0, "profit": 0, "deaths": 0, "kills": 0, "quests_done": 0}
	structures = {}
	_fires = []
	ground = {}
	_next_ground_id = 1
	plots = {}
	traders = []
	sites = {}
	Smugglers.reset()
	quests = QuestSystem.new()
	GameClock.set_time(Content.cfg_f("time.start_hour", 8.0))
	market_events = MarketEvents.new()
	market_events.on_day(GameClock.day(), world.tile_center(start.tile), Content.cfg_i("market_events.start_events", 3))
	Fog.reset()
	Fog.reveal(world.tile_center(start.tile), Content.cfg_f("fog.start_radius_tiles", 60.0))


func _build_markets() -> void:
	markets = {}
	for t in world.towns:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([world.world_seed, t.id])
		markets[t.id] = Market.create(t, rng)
		markets[t.id].scale = Prosperity.market_scale(t.id)


func _on_hour(_day: int, _hour: int) -> void:
	if world == null:
		return
	var season := Almanac.season(_day)
	var festival := Almanac.fair(_day)
	for m in markets.values():
		m.tick_hours(1.0, season, festival)
	quests.on_hour()
	Standing.check_debts()
	Workshops.tick()
	TradingHouse.tick()
	Perish.tick()
	_regrow()
	_expire_ground()
	FirstMile.hold()
	FirstMile.refresh()


func _on_day(day: int) -> void:
	if world == null:
		return
	preload("res://src/world/country.gd").dawn(day)
	var near := world.town_position(str(player.get("last_town", world.towns[0].id)))
	if Almanac.date(day) == 1:
		Events.message.emit("%s begins. Check the Pack calendar for trade changes." % Almanac.season(day).name)
	if Almanac.fair(day):
		Events.message.emit("%s today. Check the Pack calendar for festival goods." % Almanac.season(day).fair)
	market_events.on_day(day, near)
	Prosperity.on_day()
	TradingHouse.on_day()
	Fleet.on_day()
	Ports.on_day()
	Legacies.dawn(day)
	Community.dawn(day)
	Almanac.grow(day)
	Home.dawn(day)
	Company.dawn(day)
	FirstMile.dawn(day)
	FirstMile.hold()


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


## Keep cash received separate from the estimated margin on an actual market sale.
## Never change a posted row: snapshots can share those rows with the save worker.
func record_gold(amount: int, source: String, tid: String = "", good: String = "", qty: int = 0, margin: Variant = null) -> void:
	if amount == 0:
		return
	var place := tid if tid != "" else current_town_id
	if place == "":
		place = "Wilderness"
		if world != null and player_px.is_finite() and player_px != Vector2.ZERO:
			place = "Near " + str(world.nearest_town(player_px).get("town", {}).get("name", "camp"))
	accounts.append({"time": floori(GameClock.total_hours * 60), "place": place, "source": source,
		"good": good, "qty": qty, "amount": amount, "margin": margin})


func add_gold(amount: int, source: String = "Other", tid: String = "", good: String = "", qty: int = 0) -> void:
	player.gold = gold() + amount
	record_gold(amount, source, tid, good, qty)
	Events.inventory_changed.emit()


func health() -> float:
	return float(player.get("health", 0.0))


func health_max() -> float:
	return Content.cfg_f("player.health_max", 100.0) + Almanac.bonus("health")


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
	player["wear"] = {}
	player.fresh = {}
	player["paid"] = {}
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
	return base_capacity() + Almanac.bonus("capacity") + float(transport().get("capacity", 0.0))


func cargo_weight() -> float:
	var w := 0.0
	for g in cargo():
		w += float(Content.get_entry("goods", g).get("weight", 1.0)) * int(cargo()[g])
	return w


func free_capacity() -> float:
	return capacity() - cargo_weight()


## Adds up to qty units that fit; returns how many were added. `made` is the hour perishable
## goods were made (bought, caught, picked; -1 = now), so they keep ageing (Perish).
func add_cargo(g: String, qty: int, made: float = -1.0) -> int:
	var wt := float(Content.get_entry("goods", g).get("weight", 1.0))
	var fit := qty if wt <= 0.0 else mini(qty, floori((free_capacity() + 0.0001) / wt))
	if fit <= 0:
		return 0
	Perish.merge(Perish.pack(), g, cargo_qty(g), fit, made)
	player.cargo[g] = cargo_qty(g) + fit
	Events.inventory_changed.emit()
	return fit


# --- Things on the ground ---------------------------------------------------------
# Felled logs, broken stone, picked berries and mob drops land here and fly to the player
# when they come near (GroundItemLayer). They are saved, and rot away after
# pickup.expire_hours so the world doesn't fill up with litter.

## Leaves `qty` of good `g` at world position `pos`. `from` (where it flew out of) and `delay`
## (seconds before it lands, e.g. while a tree falls) are for the view only. `made` keeps a
## perishable's age (Perish; -1 = made now). Returns the id.
func drop_on_ground(g: String, qty: int, pos: Vector2, from: Vector2 = Vector2.INF, delay: float = 0.0, made: float = -1.0) -> int:
	if qty <= 0 or not Content.has("goods", g):
		return 0
	var id := _next_ground_id
	_next_ground_id += 1
	ground[id] = {"good": g, "qty": qty, "x": pos.x, "y": pos.y, "t": GameClock.total_hours}
	if Perish.is_perishable(g):
		ground[id].made = GameClock.total_hours if made < 0.0 else made
	Events.ground_item_added.emit(id, pos if from == Vector2.INF else from, delay)
	return id


## Picks up as much of ground item `id` as fits. Returns how many units were taken.
func pick_up(id: int) -> int:
	if not ground.has(id):
		return 0
	var it: Dictionary = ground[id]
	var got := add_cargo(str(it.good), int(it.qty), float(it.get("made", -1.0)))
	if got <= 0:
		return 0
	it.qty = int(it.qty) - got
	if int(it.qty) <= 0:
		ground.erase(id)
		Events.ground_item_removed.emit(id)
	Events.item_picked_up.emit(str(it.good), got)
	return got


## True if at least one unit of ground item `id` would fit in the pack.
func can_pick_up(id: int) -> bool:
	if not ground.has(id):
		return false
	var wt := float(Content.get_entry("goods", str(ground[id].good)).get("weight", 1.0))
	return free_capacity() + 0.0001 >= wt


## Cut before building. Keep existing regrowth timers for felled timber and quarried stone.
func scythe(center: Vector2i) -> String:
	if cargo_qty("scythe") < 1:
		return "Buy a scythe at a market and carry it in your pack."
	var chunks := {}
	var count := 0
	for y in range(center.y - 1, center.y + 2):
		for x in range(center.x - 1, center.x + 2):
			var t := Vector2i(x, y)
			if not world.in_bounds(x, y) or world.is_override(t) or structures.has(t) or world.cleared.has(t):
				continue
			if not world.prop_covering(t).is_empty() or not world.tile_walkable(world.ground_at(x, y)):
				continue
			var tile := Content.entry_at("tiles", world.tile_at(x, y))
			if tile.get("layer", "") == "object" and tile.id not in WorldModel.CUTTABLE:
				continue
			world.regrowing.erase(t)
			world.cleared[t] = true
			chunks[world.chunk_of_tile(t)] = t
			count += 1
	for tile in chunks.values():
		Events.world_changed.emit(tile)
	var collected := 0
	var left := 0
	for id in ground.keys():
		var it: Dictionary = ground[id]
		var offset := world.tile_of(Vector2(it.x, it.y)) - center
		if maxi(absi(offset.x), absi(offset.y)) <= 1:
			collected += pick_up(id)
			if ground.has(id):
				left += int(ground[id].qty)
	Sfx.play("swing")
	return "Cleared %d tiles. Gathered %d items." % [count, collected] + (" Pack full: %d left." % left if left else "")


func _expire_ground() -> void:
	var limit := GameClock.total_hours - Content.cfg_f("pickup.expire_hours", 48.0)
	for id in ground.keys():
		if float(ground[id].t) < limit:
			ground.erase(id)
			Events.ground_item_removed.emit(id)


## Bushes picked clean fruit again once their time is up (WorldModel.regrowing). Felled trees
## and mined rocks come back too (WorldModel.removed), but never in sight of the player (config
## "regrow.hidden_tiles") and never under something you've built.
func _regrow() -> void:
	for t in world.regrowing.keys():
		if float(world.regrowing[t]) <= GameClock.total_hours:
			world.regrowing.erase(t)
			Events.world_changed.emit(t)
	var hide_px := Content.cfg_f("regrow.hidden_tiles", 24.0) * world.tile_size
	for t in world.removed.keys():
		if float(world.removed[t]) > GameClock.total_hours:
			continue
		var at := world.tile_center(t)
		if player_px != Vector2.INF and at.distance_to(player_px) < hide_px:
			continue
		if _built_near(t):
			continue
		world.removed.erase(t)
		world.invalidate_props(t)
		Events.world_changed.emit(t)


## Anything you've built within a prop's reach of tile `t` (props span up to 3x3 tiles).
func _built_near(t: Vector2i) -> bool:
	for dy in range(-1, 4):
		for dx in range(-1, 4):
			if structures.has(t + Vector2i(dx, dy)):
				return true
	return false


func remove_cargo(g: String, qty: int) -> int:
	var n := mini(qty, cargo_qty(g))
	if n <= 0:
		return 0
	var left := cargo_qty(g) - n
	if left <= 0:
		player.cargo.erase(g)
		Perish.pack().erase(g)
		player.get("wear", {}).erase(g)
		_paid().erase(g)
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
	return _transport_speed(on_paved) * (1.0 + Almanac.bonus("pace") * 0.01)


func _transport_speed(on_paved: bool) -> float:
	var t := transport()
	if t.is_empty():
		return 1.0
	if on_paved:
		return float(t.get("road_speed", 1.0))
	# Wheels bog down off the road in the rain (Weather).
	return float(t.get("offroad_speed", 1.0)) * (Weather.mud_mult() if t.get("wheels", false) else 1.0)


func transports_sold_in(town_id: String) -> Array:
	var tt := str(world.town_by_id.get(town_id, {}).get("type", ""))
	var sold := Content.all("transports").filter(func(t): return t.get("sold_by", []).has(tt))
	# A town that has grown big enough opens a stable of its own.
	if sold.is_empty() and Prosperity.band(town_id) >= Content.cfg_i("growth.stable_band", 3) and Prosperity.grown(town_id) > 0:
		var basic := Content.get_entry("transports", str(Content.cfg("growth.stable_sells", "pack_mule")))
		if not basic.is_empty():
			sold = [basic]
	return sold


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
	record_gold(-cost, "Transport / " + str(t.name), town_id)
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
	add_gold(resale_value(transport_id()), "Transport resale")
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
	# Measured against the town at its largest, so a camp never ends up inside a town that grows.
	var reach := float(near.get("town", {}).get("layout", {}).get("max_radius", near.get("town", {}).get("radius", 9.0))) * world.tile_size if not near.is_empty() else 0.0
	if not near.is_empty() and near.distance < reach + 2.0 * world.tile_size:
		return "The townsfolk won't let you build this close to town."
	if id == "cottage":
		var reason := Settlement.blocker(t)
		if reason != "":
			return reason
	if not can_afford_structure(id):
		return "You need %s." % cost_text(def.get("cost", {}))
	return ""


## Build `id` on tile `t`, paying from cargo. Returns "" or the reason it failed.
func build(id: String, t: Vector2i) -> String:
	var why := build_blocker(id, t)
	if why != "":
		return why
	var path: Array = []
	if id == "cottage":
		path = Settlement.road_to(t)
		if path.is_empty():
			return "No open street to the founding chest. Clear a path first."
	var def := Content.get_entry("structures", id)
	var cost: Dictionary = def.get("cost", {})
	for g in cost:
		remove_cargo_silent(g, int(cost[g]))
	var s := {"id": id, "x": t.x, "y": t.y}
	if def.has("fuel_good"):
		s.lit_until = GameClock.total_hours + float(def.get("start_fuel_hours", 0.0))
	if def.has("storage"):
		s.storage = {}
	if def.has("workshop"):
		s.workshop = Workshops.new_state()
	structures[t] = s
	if def.has("safe_radius"):
		_fires.append(t)
	stats.built = int(stats.get("built", 0)) + 1
	Events.inventory_changed.emit()
	if id == "cottage":
		Settlement.settle(t, path)
	Events.structure_built.emit(t)
	return ""


## Take a structure down, refunding half its cost (what fits in your cargo). Returns "" or why not.
func dismantle(t: Vector2i) -> String:
	if structure_at(t).get("id") == "cottage" or (t == Legacies.village_tile() and not Settlement.homes().is_empty()):
		return "The families depend on this building."
	if Community.protected_tile(t):
		return "Travellers depend on this public waystation."
	var s := structure_at(t)
	if s.is_empty():
		return "There's nothing to take down."
	if not storage_of(t).is_empty():
		return "Empty the chest first."
	if structure_at(t).has("workshop") and not Workshops.is_empty(structure_at(t).workshop):
		return "Take the goods out of the workshop first."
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


## Tiles of every campfire (lit or not).
func fire_tiles() -> Array[Vector2i]:
	return _fires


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
	if Community.protected_tile(t):
		return 0.0
	return float(structure_def(t).get("storage", 0.0))


func storage_weight(t: Vector2i) -> float:
	var w := 0.0
	var st := storage_of(t)
	for g in st:
		w += float(Content.get_entry("goods", g).get("weight", 1.0)) * int(st[g])
	return w


## Move up to qty units of a good from cargo into a chest. Returns how many moved.
func store(t: Vector2i, g: String, qty: int) -> int:
	if Community.protected_tile(t) or not structure_at(t).has("storage"):
		return 0
	var wt := float(Content.get_entry("goods", g).get("weight", 1.0))
	var room := storage_capacity(t) - storage_weight(t)
	var n := mini(qty, cargo_qty(g))
	if wt > 0.0:
		n = mini(n, floori((room + 0.0001) / wt))
	if n <= 0:
		return 0
	var made := Perish.made_of(Perish.pack(), g)
	remove_cargo_silent(g, n)
	var st: Dictionary = structures[t].storage
	if not structures[t].has("fresh"):
		structures[t]["fresh"] = {}
	Perish.merge(structures[t].fresh, g, int(st.get(g, 0)), n, made)
	st[g] = int(st.get(g, 0)) + n
	Events.inventory_changed.emit()
	Events.storage_changed.emit(t)
	return n


## Move up to qty units of a good from a chest into cargo. Returns how many moved.
func take(t: Vector2i, g: String, qty: int) -> int:
	var st := storage_of(t)
	var cf: Dictionary = structure_at(t).get("fresh", {})
	var n := add_cargo(g, mini(qty, int(st.get(g, 0))), Perish.made_of(cf, g) if cf.has(g) else -1.0)
	if n <= 0:
		return 0
	var left := int(st[g]) - n
	if left <= 0:
		st.erase(g)
		cf.erase(g)
	else:
		st[g] = left
	Events.storage_changed.emit(t)
	return n


# --- Trading ---------------------------------------------------------------------

## Buy up to qty units one at a time (price rises as stock falls). Returns units bought.
## Short of gold, a Trusted trader buys on credit (Standing.borrow); with the shelves bare during
## an event, they get first refusal on a few held-back units (Standing.reserve_left).
func buy(town_id: String, g: String, qty: int) -> int:
	var m: Market = markets[town_id]
	var wt := float(Content.get_entry("goods", g).get("weight", 1.0))
	var n := 0
	var spent := 0
	var borrowed := 0
	while n < qty:
		var p := m.buy_price(g)
		var reserved := m.available(g) < 1
		if (reserved and Standing.reserve_left(town_id, g) < 1) or free_capacity() + 0.0001 < wt:
			break
		if gold() < p:
			if not Standing.borrow(town_id, p - gold()):
				break
			borrowed += p - gold()
			player.gold = p
		player.gold = gold() - p
		if reserved:
			Standing.use_reserve(town_id, g)
		else:
			m.apply_buy(g, 1)
		Perish.merge(Perish.pack(), g, cargo_qty(g), 1)
		_note_paid(g, p)
		player.cargo[g] = cargo_qty(g) + 1
		spent += p
		n += 1
	if borrowed > 0:
		record_gold(borrowed, "Credit drawn", town_id)
		Events.message.emit("The merchants of %s put %d gold on your account (you owe %d)." % [town_name(town_id), borrowed, Standing.debt(town_id)])
	if n > 0:
		stats.trades = int(stats.get("trades", 0)) + 1
		record_gold(-spent, "Bought", town_id, g, n)
		_track_market_flow(town_id, g, n)
		stats.profit = int(stats.get("profit", 0)) - spent
		Events.trade_done.emit(town_id, g, n, spent, true)
		Events.inventory_changed.emit()
		record_prices(town_id)
	return n


## Sell up to qty units one at a time (price falls as stock rises). Returns units sold.
## Perishables fetch less as they age (Perish.price). With `above_cost`, stops at the first unit
## that would fetch less than you paid on average (the All button).
func sell(town_id: String, g: String, qty: int, above_cost: bool = false) -> int:
	var m: Market = markets[town_id]
	var basis := paid_avg(g)
	var floor_p := basis if above_cost else 0.0
	var n := 0
	var earned := 0
	var receipts := PackedInt32Array()
	while n < qty and cargo_qty(g) > 0:
		var p := Perish.price(g, m.sell_price(g))
		if p + 0.0001 < floor_p:
			break
		player.gold = gold() + p
		m.apply_sell(g, 1)
		remove_cargo_silent(g, 1)
		earned += p
		receipts.append(p)
		n += 1
	if n > 0:
		stats.trades = int(stats.get("trades", 0)) + 1
		record_gold(earned, "Sold", town_id, g, n, earned - roundi(basis * n) if basis > 0.0 else null)
		stats.profit = int(stats.get("profit", 0)) + earned
		Events.trade_done.emit(town_id, g, n, earned, false)
		var returned := mini(n, local_purchases(town_id, g))
		_track_market_flow(town_id, g, -n)
		if returned < n:
			quests.credit_sale(town_id, g, receipts.slice(returned))
		Events.inventory_changed.emit()
		record_prices(town_id)
	return n


# Supply notices pay bonuses for net deliveries. Track purchases outside the
# pack so storing and retrieving the goods cannot reset today's local balance.
func local_purchases(tid: String, g: String) -> int:
	var flow: Dictionary = player.get("market_flow", {})
	if int(flow.get("day", -1)) != GameClock.day():
		return 0
	return int(flow.get(tid + "/" + g, 0))


func _track_market_flow(tid: String, g: String, change: int) -> void:
	var flow: Dictionary = player.get("market_flow", {})
	if int(flow.get("day", -1)) != GameClock.day():
		flow = {"day": GameClock.day()}
		player.market_flow = flow
	flow[tid + "/" + g] = maxi(0, local_purchases(tid, g) + change)


# --- What you paid, and trade quotes ------------------------------------------------
# player.paid: good -> average gold paid per unit for what you carry. Only market buys set it;
# goods you find, make or take from storage join the lot at its average. Cleared when the last
# unit leaves your pack.

func _paid() -> Dictionary:
	if not player.has("paid"):
		player["paid"] = {}
	return player.paid


## Average paid per unit of `g` in your pack, or 0 if you didn't buy any.
func paid_avg(g: String) -> float:
	return float(_paid().get(g, 0.0))


func _note_paid(g: String, p: int) -> void:
	var q := cargo_qty(g)
	var paid := _paid()
	paid[g] = (float(paid[g]) * q + p) / (q + 1) if paid.has(g) and q > 0 else float(p)


## What buy(town_id, g, qty) would do, without doing it: {"n": units, "total": gold}.
func quote_buy(town_id: String, g: String, qty: int) -> Dictionary:
	var m: Market = markets[town_id]
	var wt := float(Content.get_entry("goods", g).get("weight", 1.0))
	var money := gold() + Standing.credit_left(town_id)
	var room := free_capacity()
	var held := Standing.reserve_left(town_id, g)
	var s: float = m.stock.get(g, 0.0)
	var n := 0
	var total := 0
	while n < qty:
		var p := m.buy_price_at(g, s)
		var reserved := floori(s) < 1
		if (reserved and held < 1) or room + 0.0001 < wt or money < p:
			break
		money -= p
		room -= wt
		if reserved:
			held -= 1
		else:
			s = maxf(0.0, s - 1.0)
		total += p
		n += 1
	return {"n": n, "total": total}


## What sell(town_id, g, qty, above_cost) would do, without doing it: {"n", "total"}.
func quote_sell(town_id: String, g: String, qty: int, above_cost: bool = false) -> Dictionary:
	var m: Market = markets[town_id]
	var floor_p := paid_avg(g) if above_cost else 0.0
	var s: float = m.stock.get(g, 0.0)
	var n := 0
	var total := 0
	while n < mini(qty, cargo_qty(g)):
		var p := Perish.price(g, m.sell_price_at(g, s))
		if p + 0.0001 < floor_p:
			break
		s += 1.0
		total += p
		n += 1
	return {"n": n, "total": total}


func remove_cargo_silent(g: String, qty: int) -> void:
	var left := cargo_qty(g) - qty
	if left <= 0:
		player.cargo.erase(g)
		Perish.pack().erase(g)
		player.get("wear", {}).erase(g)
		_paid().erase(g)
	else:
		player.cargo[g] = left


## Remember this town's current prices (the player only knows prices they have seen).
func record_prices(town_id: String) -> void:
	var m: Market = markets[town_id]
	var rec := {"t": GameClock.total_hours, "day": GameClock.day(), "hour": int(GameClock.hour_f()), "buy": {}, "sell": {}, "stock": {}}
	for g in m.goods():
		rec.buy[g] = m.buy_price(g)
		rec.sell[g] = m.sell_price(g)
		rec.stock[g] = m.available(g)
	known_prices[town_id] = rec


## Best known place to sell a good, excluding one town: {"town_id", "price", "day", "age"} or {}.
## `age` is in game hours since the price was seen (see price_age / price_text).
func best_known_sell(g: String, exclude_town: String = "") -> Dictionary:
	var best := {}
	for tid in known_prices:
		if tid == exclude_town:
			continue
		var p := int(known_prices[tid].sell.get(g, 0))
		if p > int(best.get("price", 0)):
			best = {"town_id": tid, "price": p, "day": int(known_prices[tid].day), "age": price_age(tid)}
	return best


# --- Price knowledge goes stale ---------------------------------------------------
# A price you saw three days ago is a guess, not a fact. The market and the map show how old
# each known price is, grey it out with age, and past knowledge.stale_days show a range.

## Game hours since this town's prices were seen (INF if never).
func price_age(town_id: String) -> float:
	var kp: Dictionary = known_prices.get(town_id, {})
	if kp.is_empty():
		return INF
	return maxf(0.0, GameClock.total_hours - float(kp.get("t", (int(kp.get("day", 1)) - 1) * 24.0 + float(kp.get("hour", 0)))))


## "just now", "5 h ago", "3 d ago".
static func age_text(hours: float) -> String:
	if hours == INF:
		return "never"
	if hours < 1.0:
		return "just now"
	if hours < 24.0:
		return "%d h ago" % int(hours)
	return "%d d ago" % int(hours / 24.0)


## 0 (fresh) .. 1 (stale): how much to grey a known price out.
static func staleness(hours: float) -> float:
	return clampf(hours / (Content.cfg_f("knowledge.stale_days", 4.0) * 24.0), 0.0, 1.0)


## A known price as text: the figure while fresh, a range once stale ("~28-40").
static func price_text(price: int, hours: float) -> String:
	var days := hours / 24.0
	if days < Content.cfg_f("knowledge.stale_days", 4.0):
		return str(price)
	var spread := minf(Content.cfg_f("knowledge.max_range", 0.5), days * Content.cfg_f("knowledge.range_per_day", 0.08))
	return "~%d-%d" % [maxi(1, floori(price * (1.0 - spread))), ceili(price * (1.0 + spread))]


## Text colour for a known price of this age: fresh is bright, stale fades to grey.
static func age_color(hours: float) -> Color:
	return UiKit.TEXT.lerp(Color(UiKit.MUTED, 0.55), staleness(hours))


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
		"community": community.duplicate(true),
		"contacts": contacts.duplicate(true),
		"accounts": accounts.duplicate(),
		"structures": structures.values().map(func(x): return x.duplicate(true)),
		"market_events": market_events.to_save(),
		"cleared": world.cleared.keys().map(func(t): return [t.x, t.y]),
		"mined": world.removed.keys().map(func(t): return [t.x, t.y, float(world.removed[t]) if float(world.removed[t]) != INF else -1.0]),
		"regrowing": world.regrowing.keys().map(func(t): return [t.x, t.y, world.regrowing[t]]),
		"ground": ground.values().map(func(x): return x.duplicate()),
		"legacy": legacy.duplicate(true),
		"growth": growth.duplicate(true),
		"plots": plots.duplicate(true),
		"traders": traders.duplicate(true),
		"sites": sites.duplicate(true),
		"explored": Fog.to_save(),
		"sea": sea.duplicate(true),
	}


func from_save(d: Dictionary) -> void:
	growth = {}
	legacy = d.get("legacy", {}).duplicate(true)
	for tid in d.get("growth", {}):
		var e: Dictionary = d.growth[tid]
		growth[str(tid)] = {"p": float(e.get("p", 0.0)), "band": int(e.get("band", 1)), "supplied": float(e.get("supplied", 0.0))}
		if e.has("pending"):
			growth[str(tid)].pending = int(e.pending)
	world = WorldGen.generate(int(d.seed), Prosperity.saved_bands(growth))
	for tid in growth.keys():
		if not world.town_by_id.has(tid):
			growth.erase(tid)
	for cell in d.get("cleared", []):
		world.cleared[Vector2i(int(cell[0]), int(cell[1]))] = true
	for m in d.get("mined", []):  # [x, y, hour it grows back (-1: never)]
		var back := float(m[2]) if m.size() > 2 else 0.0
		world.removed[Vector2i(int(m[0]), int(m[1]))] = INF if back < 0.0 else back
	for r in d.get("regrowing", []):
		world.regrowing[Vector2i(int(r[0]), int(r[1]))] = float(r[2])
	world.clear_prop_cache()
	ground = {}
	_next_ground_id = 1
	for e in d.get("ground", []):
		if typeof(e) == TYPE_DICTIONARY and Content.has("goods", str(e.get("good", ""))) and int(e.get("qty", 0)) > 0:
			ground[_next_ground_id] = {"good": str(e.good), "qty": int(e.qty), "x": float(e.x), "y": float(e.y), "t": float(e.get("t", 0.0))}
			if e.has("made"):
				ground[_next_ground_id].made = float(e.made)
			_next_ground_id += 1
	Mining.reset()
	Pedlars.reset()
	_build_markets()
	var mk: Dictionary = d.get("markets", {})
	for tid in mk:
		if markets.has(tid):
			markets[tid].from_save(mk[tid])
	player = d.get("player", {})
	player.merge({"relics": {}, "worn_relics": {}, "rooms": {}, "company": {}, "dog": ""})
	Settlement.restore()
	var cg := {}
	for g in player.get("cargo", {}):  # JSON numbers come back as floats
		if Content.has("goods", g):
			cg[g] = int(player.cargo[g])
	player.cargo = cg
	var fr := {}
	var old_fresh: Dictionary = player.get("fresh", {})
	for g in old_fresh:
		if cg.has(g) and Perish.is_perishable(g):
			fr[g] = float(old_fresh[g])
	player.fresh = fr
	if typeof(player.get("maps", null)) != TYPE_DICTIONARY:
		player.maps = {}
	player.gold = int(player.get("gold", 0))
	if not Content.has("transports", str(player.get("transport", ""))):
		player.transport = ""
	known_prices = d.get("known_prices", {})
	visited = d.get("visited", {})
	contacts = d.get("contacts", {}).duplicate(true)
	accounts = d.get("accounts", []).duplicate()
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
			var sf := {}
			var ef: Dictionary = e.get("fresh", {})
			for g in ef:
				if st.has(g):
					sf[g] = float(ef[g])
			s.fresh = sf
		if Content.get_entry("structures", s.id).has("workshop"):
			s.workshop = Workshops.load_state(e.get("workshop", {}))
		structures[t] = s
	_index_structures()
	plots = Workshops.load_plots(d.get("plots", {}))
	sites = {}
	var sd: Dictionary = d.get("sites", {})
	for sid in sd:
		if world.site_by_id.has(str(sid)) and typeof(sd[sid]) == TYPE_DICTIONARY:
			sites[str(sid)] = sd[sid]
	SeaLanes.reset()
	sea = d.get("sea", {}) if typeof(d.get("sea", {})) == TYPE_DICTIONARY else {}
	var sailed := {}
	for k in sea.get("sailed", {}):  # JSON keys come back as strings
		sailed[int(k)] = true
	sea["sailed"] = sailed
	sea["claims"] = int(sea.get("claims", 0))
	for e in sea.get("wrecks", []):
		if typeof(e) == TYPE_DICTIONARY:
			Ports.register_wreck(e)
	traders = TradingHouse.load_traders(d.get("traders", []))
	community = Community.empty()
	community.merge(d.get("community", {}).duplicate(true), true)
	community.routes = TradingHouse.load_traders(community.routes)
	quests = QuestSystem.new()
	quests.from_save(d.get("quests", {}))
	market_events = MarketEvents.new()
	market_events.from_save(d.get("market_events", {}))
	Smugglers.reset()
	Fog.from_save(str(d.get("explored", "")))
	if Fog.explored_count() == 0:  # a save from before map fog: reveal round the towns you know
		var r := Content.cfg_f("fog.migrate_radius_tiles", 160.0)
		for tid in visited:
			if world.town_by_id.has(tid):
				Fog.reveal(world.town_position(tid), r)
		var pp: Array = player.get("pos", [])
		if pp.size() == 2:
			Fog.reveal(Vector2(float(pp[0]), float(pp[1])), r)
