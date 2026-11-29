class_name Perish
extends RefCounted
## Perishable goods: fish and berries (anything with "perish_days" in goods.json) lose value as
## they age in the pack, and are thrown out once they reach that age. Smoked fish is the answer.
##
## Each store of goods (the player's pack, a chest) keeps a freshness map beside it:
## good -> the mean GameClock hour its units were made (bought, picked or caught). Adding units
## blends their hour in by quantity; taking units out doesn't change the mean. So a pack of
## fish bought over two days ages as one lot, which is close enough and needs no per-unit state.
## Value falls in a straight line from full when made to `perish.floor` at perish_days, then the
## lot rots. Only selling is affected (markets, pedlars); market prices themselves are for fresh goods.


static func days(g: String) -> float:
	return float(Content.get_entry("goods", g).get("perish_days", 0.0))


static func is_perishable(g: String) -> bool:
	return days(g) > 0.0


## The player's freshness map (made on demand: old saves and new games start empty).
static func pack() -> Dictionary:
	if not GameState.player.has("fresh"):
		GameState.player["fresh"] = {}
	return GameState.player.fresh


## `fresh` gains `n` units of `g` made at hour `made` (-1 = now), on top of `had` already there.
static func merge(fresh: Dictionary, g: String, had: int, n: int, made: float = -1.0) -> void:
	if not is_perishable(g) or n <= 0:
		return
	var t := GameClock.total_hours if made < 0.0 else made
	if had <= 0 or not fresh.has(g):
		fresh[g] = t
	else:
		fresh[g] = (float(fresh[g]) * had + t * n) / float(had + n)


## When the units of `g` in `fresh` were made (now if unknown).
static func made_of(fresh: Dictionary, g: String) -> float:
	return float(fresh.get(g, GameClock.total_hours))


static func age_hours(fresh: Dictionary, g: String) -> float:
	return maxf(0.0, GameClock.total_hours - made_of(fresh, g))


## 1.0 fresh .. perish.floor at perish_days.
static func mult_at(g: String, age_h: float) -> float:
	var d := days(g)
	if d <= 0.0:
		return 1.0
	return lerpf(1.0, Content.cfg_f("perish.floor", 0.25), clampf(age_h / (d * 24.0), 0.0, 1.0))


## What the player's `g` is worth as a fraction of fresh.
static func value_mult(g: String) -> float:
	return mult_at(g, age_hours(pack(), g)) if is_perishable(g) else 1.0


## A sale price for the player's own `g`, given the price for fresh goods.
static func price(g: String, fresh_price: int) -> int:
	if not is_perishable(g):
		return fresh_price
	return maxi(1, roundi(fresh_price * value_mult(g)))


## Hours left before the player's `g` goes off.
static func hours_left(g: String) -> float:
	return maxf(0.0, days(g) * 24.0 - age_hours(pack(), g))


## "Fresh." / "2 days old: fetches 60% of the fresh price. Goes off in about 1 day."
static func status(g: String) -> String:
	if not is_perishable(g):
		return ""
	var age := age_hours(pack(), g)
	var left := hours_left(g)
	var when := "%d h" % ceili(left) if left < 24.0 else "%d d" % roundi(left / 24.0)
	if age < 6.0:
		return "Fresh. Goes off in about %s." % when
	return "%s old: fetches %d%% of the fresh price. Goes off in about %s." % [GameState.age_text(age).trim_suffix(" ago"), roundi(value_mult(g) * 100.0), when]


## Throw out every lot in `store` ({g: qty}) whose freshness has run out. Returns the goods thrown.
static func rot(store: Dictionary, fresh: Dictionary) -> Array:
	var out: Array = []
	for g in store.keys():
		if is_perishable(g) and int(store[g]) > 0 and age_hours(fresh, g) >= days(g) * 24.0:
			out.append(g)
			store.erase(g)
			fresh.erase(g)
	for g in fresh.keys():  # tidy: no freshness without goods
		if not store.has(g):
			fresh.erase(g)
	return out


## Hourly: goods go off in the pack and in chests.
static func tick() -> void:
	if GameState.player.is_empty():
		return
	var gone := rot(GameState.player.get("cargo", {}), pack())
	if not gone.is_empty():
		var names: Array = gone.map(func(g): return str(Content.get_entry("goods", g).get("name", g)).to_lower())
		Events.message.emit("Your %s %s gone off. You throw it away." % [" and ".join(names), "has" if names.size() == 1 else "have"])
		Events.inventory_changed.emit()
	for t in GameState.structures:
		var s: Dictionary = GameState.structures[t]
		if s.has("storage"):
			if not s.has("fresh"):
				s["fresh"] = {}
			if not rot(s.storage, s.fresh).is_empty():
				Events.storage_changed.emit(t)
