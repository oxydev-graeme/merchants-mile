class_name Market
extends RefCounted
## One town's market. Each tradeable good has:
##   stock        current units on hand (float, shown floored)
##   production   units made per game day (from the town type, jittered per town)
##   consumption  units used per game day
##   target       reference stock where the price equals the base price
## Every game hour: stock += (production - consumption) + drift back toward target.
## Equilibrium stock = target + (production - consumption) / drift, so producers sit above
## target (cheap) and consumers below (expensive). Price = base * (target / stock) ^ elasticity,
## clamped. Each unit you buy or sell moves stock by 1, so prices react to your trading.
## economy.market_depth scales target, production and consumption together: town-to-town price
## gaps stay the same, but each unit traded moves the price 1/depth as far (deeper markets).
## Saved stock is divided by depth, so changing depth doesn't upset old saves.
## Tuning lives in config.json "economy".

var town_id: String
var stock: Dictionary = {}
var production: Dictionary = {}
var consumption: Dictionary = {}
var target: Dictionary = {}
## Temporary modifiers from market events (see MarketEvents). Not saved: rebuilt from the
## active events on load. good -> {"prod_mult", "cons_mult", "cons_add"}.
var modifiers: Dictionary = {}
## Size multiplier on production and consumption: a town that has grown makes and uses more
## (Prosperity.market_scale). Not saved: set from the town's band.
var scale := 1.0
## economy.market_depth when the market was made (see the header).
var depth := 1.0


static func create(town: Dictionary, rng: RandomNumberGenerator) -> Market:
	var m := Market.new()
	m.town_id = town.id
	var tt := Content.get_entry("town_types", str(town.type))
	var jitter := Content.cfg_f("economy.production_jitter", 0.2)
	var produces: Dictionary = tt.get("produces", {})
	var consumes: Dictionary = tt.get("consumes", {})
	var default_target := Content.cfg_f("economy.default_target_stock", 30.0)
	m.depth = maxf(0.1, Content.cfg_f("economy.market_depth", 1.0))
	for g in Content.ids("goods"):
		var good := Content.get_entry("goods", g)
		if not good.get("tradeable", true) or good.get("contraband", false):  # contraband: under the counter only (Smugglers)
			continue
		m.target[g] = float(good.get("target_stock", default_target)) * m.depth
		m.production[g] = float(produces.get(g, 0.0)) * rng.randf_range(1.0 - jitter, 1.0 + jitter) * m.depth
		m.consumption[g] = float(consumes.get(g, 0.0)) * rng.randf_range(1.0 - jitter, 1.0 + jitter) * m.depth
		m.stock[g] = m.equilibrium_stock(g)
	return m


func goods() -> Array:
	return stock.keys()


func equilibrium_stock(g: String) -> float:
	var drift := Content.cfg_f("economy.drift_per_day", 0.25)
	return maxf(0.0, target[g] + (production[g] - consumption[g]) / drift)


## Production per day including event modifiers.
func production_now(g: String) -> float:
	var mo: Dictionary = modifiers.get(g, {})
	return float(production.get(g, 0.0)) * float(mo.get("prod_mult", 1.0)) * scale


## Consumption per day including event modifiers.
func consumption_now(g: String) -> float:
	var mo: Dictionary = modifiers.get(g, {})
	return float(consumption.get(g, 0.0)) * float(mo.get("cons_mult", 1.0)) * scale + float(mo.get("cons_add", 0.0)) * depth


## Stack an event's effect on one good (multipliers multiply, additions add).
func add_modifier(g: String, prod_mult: float, cons_mult: float, cons_add: float) -> void:
	if not stock.has(g):
		return
	var mo: Dictionary = modifiers.get(g, {"prod_mult": 1.0, "cons_mult": 1.0, "cons_add": 0.0})
	mo.prod_mult = float(mo.prod_mult) * prod_mult
	mo.cons_mult = float(mo.cons_mult) * cons_mult
	mo.cons_add = float(mo.cons_add) + cons_add
	modifiers[g] = mo


func clear_modifiers() -> void:
	modifiers = {}


func tick_hours(hours: float, season: Dictionary = {}, festival: bool = false) -> void:
	var supply: Dictionary = season.get("supply", {})
	var demand: Dictionary = season.get("demand", {})
	var drift := Content.cfg_f("economy.drift_per_day", 0.25)
	var d := hours / 24.0
	for g in stock:
		var s: float = stock[g]
		var made := production_now(g) * float(supply.get(g, 1.0))
		var used := consumption_now(g) * float(demand.get(g, 1.0))
		if festival and g in season.goods:
			used += 3.0 * depth
		s += (made - used) * d + (target[g] - s) * drift * d
		stock[g] = maxf(0.0, s)


func price(g: String) -> float:
	return price_at(g, stock[g])


## The mid price if stock were `s` (for quoting a trade of several units).
func price_at(g: String, s: float) -> float:
	var base := float(Content.get_entry("goods", g).get("base_price", 1))
	var mult := pow(target[g] / maxf(s, 1.0), Content.cfg_f("economy.elasticity", 0.9))
	mult = clampf(mult, Content.cfg_f("economy.min_mult", 0.35), Content.cfg_f("economy.max_mult", 3.0))
	return base * mult


## What the player pays for one unit.
func buy_price(g: String) -> int:
	return buy_price_at(g, stock[g])


func buy_price_at(g: String, s: float) -> int:
	return maxi(1, ceili(price_at(g, s) * (1.0 + Standing.spread(town_id))))


## What the player receives for one unit.
func sell_price(g: String) -> int:
	return sell_price_at(g, stock[g])


func sell_price_at(g: String, s: float) -> int:
	# The previous buyer removed one unit. Never pay enough to profit by
	# reversing that purchase, even at maximum standing or fractional stock.
	var bid := floori(price_at(g, s) * (1.0 - Standing.spread(town_id)))
	return maxi(1, mini(bid, buy_price_at(g, s + 1.0) - 1))


func available(g: String) -> int:
	return floori(stock.get(g, 0.0))


func is_producer(g: String) -> bool:
	return production.get(g, 0.0) > consumption.get(g, 0.0)


func is_consumer(g: String) -> bool:
	return consumption.get(g, 0.0) > production.get(g, 0.0)


func apply_buy(g: String, qty: int) -> void:
	stock[g] = maxf(0.0, stock[g] - qty)


func apply_sell(g: String, qty: int) -> void:
	stock[g] = stock[g] + qty


## Saves stock only; production/consumption are regenerated from the seed, so edits to
## town_types.json apply to existing saves.
func to_save() -> Dictionary:
	var s := {}
	for g in stock:
		s[g] = float(stock[g]) / depth
	return {"stock": s}


func from_save(d: Dictionary) -> void:
	var s: Dictionary = d.get("stock", {})
	for g in s:
		if stock.has(g):
			stock[g] = float(s[g]) * depth
