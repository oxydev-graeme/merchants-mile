class_name Gear
extends RefCounted
## Tools and weapons: goods with a "gear" block in goods.json,
##   {"kind": "axe"|"pickaxe"|"weapon", "tier": 1|2, "durability": uses,
##    "power": hits per swing (tools), "damage": added to a swing (weapons),
##    "upgrade": {"to": good id, "gold": n, "goods": {good: qty}} (what a smith asks to make the next tier)}.
## You always use the best one of a kind in your pack. Each use wears the one in use; at 0 it
## breaks and is gone, and the next one (if any) comes out fresh. Wear is per good id in
## GameState.player.wear (uses left on the one in use; absent = as new). A town's smith
## repairs, sells the basic weapon and upgrades iron to steel (Smithy tab).


static func def_of(g: String) -> Dictionary:
	return Content.get_entry("goods", g).get("gear", {})


static func is_gear(g: String) -> bool:
	return not def_of(g).is_empty()


## Every gear good of `kind`, lowest tier first.
static func of_kind(kind: String) -> Array:
	var out: Array = []
	for g in Content.ids("goods"):
		if str(def_of(g).get("kind", "")) == kind:
			out.append(g)
	out.sort_custom(func(a, b): return int(def_of(a).get("tier", 1)) < int(def_of(b).get("tier", 1)))
	return out


## The best `kind` in the pack (highest tier), or "".
static func best(kind: String) -> String:
	var pick := ""
	var tier := -1
	for g in of_kind(kind):
		if GameState.cargo_qty(g) > 0 and int(def_of(g).get("tier", 1)) > tier:
			pick = g
			tier = int(def_of(g).get("tier", 1))
	return pick


static func durability(g: String) -> int:
	return int(def_of(g).get("durability", 100))


static func _wear() -> Dictionary:
	if not GameState.player.has("wear"):
		GameState.player["wear"] = {}
	return GameState.player.wear


## Uses left on the one of `g` in use.
static func uses_left(g: String) -> int:
	return int(_wear().get(g, durability(g)))


## Hits a swing of the best `kind` deals to a rock or tree (1 bare-handed for tool-less work).
static func power(kind: String) -> int:
	var g := best(kind)
	return int(def_of(g).get("power", 1)) if g != "" else 1


## Damage your best weapon adds to a swing.
static func weapon_bonus() -> float:
	var g := best("weapon")
	return float(def_of(g).get("damage", 0.0)) if g != "" else 0.0


## Wear the best `kind` by one use. Returns a message when it breaks or is nearly worn out, else "".
static func use(kind: String) -> String:
	var g := best(kind)
	if g == "":
		return ""
	var left := uses_left(g) - 1
	var name := str(Content.get_entry("goods", g).get("name", g)).to_lower()
	if left <= 0:
		_wear().erase(g)
		GameState.remove_cargo(g, 1)
		Events.gear_broke.emit(g)
		var more := GameState.cargo_qty(g)
		return "Your %s breaks.%s" % [name, " You take out another." if more > 0 else ""]
	_wear()[g] = left
	if left == ceili(durability(g) * Content.cfg_f("gear.warn_fraction", 0.15)):
		return "Your %s is wearing thin. A smith can mend it." % name
	return ""


## Forget the wear on `g` once none are left (sold, dropped, lost on death).
static func tidy() -> void:
	for g in _wear().keys():
		if GameState.cargo_qty(str(g)) <= 0:
			_wear().erase(g)


## Worn gear in the pack: [{good, left, max, cost}].
static func worn() -> Array:
	var out: Array = []
	for g in GameState.cargo():
		if is_gear(str(g)) and uses_left(str(g)) < durability(str(g)):
			out.append({"good": str(g), "left": uses_left(str(g)), "max": durability(str(g)), "cost": repair_cost(str(g))})
	return out


## Gold to mend the one of `g` in use back to new.
static func repair_cost(g: String) -> int:
	var missing := 1.0 - float(uses_left(g)) / maxf(1.0, durability(g))
	return maxi(1, ceili(float(Content.get_entry("goods", g).get("base_price", 20)) * Content.cfg_f("gear.repair_fraction", 0.6) * missing))


## Mend `g`. Returns "" or why not.
static func repair(g: String) -> String:
	if uses_left(g) >= durability(g):
		return "It doesn't need mending."
	var cost := repair_cost(g)
	if GameState.gold() < cost:
		return "You can't afford the repair (%d gold)." % cost
	GameState.add_gold(-cost, "Repair")
	_wear().erase(g)
	Events.inventory_changed.emit()
	return ""


## What making the next tier of `g` costs, or {} if there is none.
static func upgrade_of(g: String) -> Dictionary:
	return def_of(g).get("upgrade", {})


static func can_upgrade(g: String) -> String:
	var up := upgrade_of(g)
	if up.is_empty():
		return "There's nothing better a smith can make of it."
	if GameState.cargo_qty(g) <= 0:
		return "You have none to bring."
	if GameState.gold() < int(up.get("gold", 0)):
		return "You need %d gold." % int(up.get("gold", 0))
	var goods: Dictionary = up.get("goods", {})
	for x in goods:
		if GameState.cargo_qty(str(x)) < int(goods[x]):
			return "You need %d %s." % [int(goods[x]), str(Content.get_entry("goods", str(x)).get("name", x)).to_lower()]
	return ""


## Trade one `g` (the one in use) plus the price for one of the next tier, new. "" or why not.
static func upgrade(g: String) -> String:
	var why := can_upgrade(g)
	if why != "":
		return why
	var up := upgrade_of(g)
	var to := str(up.to)
	GameState.add_gold(-int(up.get("gold", 0)), "Reforge")
	var goods: Dictionary = up.get("goods", {})
	for x in goods:
		GameState.remove_cargo(str(x), int(goods[x]))
	GameState.remove_cargo(g, 1)
	_wear().erase(g)  # the worn one went to the smith; any others are as new
	GameState.add_cargo(to, 1)
	_wear().erase(to)
	Events.inventory_changed.emit()
	return ""


## Gear a smith sells outright (goods with "smith_price").
static func smith_stock() -> Array:
	return Content.ids("goods").filter(func(g): return Content.get_entry("goods", g).has("smith_price"))


static func buy(g: String) -> String:
	var price := int(Content.get_entry("goods", g).get("smith_price", 0))
	if GameState.gold() < price:
		return "You can't afford it (%d gold)." % price
	if GameState.add_cargo(g, 1) < 1:
		return "No room in your pack."
	GameState.add_gold(-price, "Equipment")
	Events.inventory_changed.emit()
	return ""


## "34 / 60 uses left" for the Pack and the Smithy.
static func wear_text(g: String) -> String:
	return "%d / %d uses left" % [uses_left(g), durability(g)]
