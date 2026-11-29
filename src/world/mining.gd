class_name Mining
extends RefCounted
## Breaking rocks and boulders, felling trees. Anything with a "mine" block in tiles.json (object
## tiles) or props.json (props) can be mined: {"tool": good id, "hits": n, "yield": {good: [min, max]},
## "chance": {good: [probability, min, max]}, optional "verb" ("mine"), "done" ("break"),
## "material" ("stone"; "wood" plays chopping sounds and makes props fall over), and for
## forageables "regrow_hours" + "bare" (the tile it shows meanwhile), and "night_only" (glowcaps:
## they can only be picked while it's dark)}. "tool": "" needs no tool.
## Swinging (Space, or clicking it) with the tool in your pack chips at it; the last hit breaks
## it and drops the yield on the ground (GameState.drop_on_ground; it flies to the player). It
## is recorded in WorldModel.removed (saved) until it grows back, or WorldModel.regrowing.
## Felled trees grow back after config "regrow.wood_hours", rocks after "regrow.stone_hours"
## (a "respawn_hours" in the mine block overrides it), never while you can see the spot.

const REACH := 24.0  ## px from the player's feet to the nearest point of the rock

static var _hits: Dictionary = {}  ## key tile -> hits so far (forgotten on load; rocks are patient)
static var _rng := RandomNumberGenerator.new()


## The mineable thing covering tile `t`: {"key", "def", "name", "rect" (world px), ["height"]
## (a prop's sprite height, for where a felled tree's logs land)}, or {}.
static func at_tile(t: Vector2i) -> Dictionary:
	var w := GameState.world
	var p := w.prop_covering(t)
	if not p.is_empty():
		var e := Content.entry_at("props", int(p.prop))
		if not e.has("mine"):
			return {}
		return {"key": p.anchor, "def": e.mine, "name": str(e.get("name", e.id)).to_lower(),
			"rect": Rect2(Vector2(p.anchor) * w.tile_size, Vector2(p.size) * w.tile_size),
			"height": float((e.get("size", [16, 16]) as Array)[1])}
	if w.is_override(t):
		return {}
	var o := w.base_object_at(t.x, t.y)
	if o < 0:
		return {}
	var te := Content.entry_at("tiles", o)
	if not te.has("mine"):
		return {}
	return {"key": t, "def": te.mine, "name": str(te.get("name", te.id)).to_lower(),
		"rect": Rect2(Vector2(t) * w.tile_size, Vector2.ONE * w.tile_size)}


## The mineable thing the player at `pos` facing `facing` would hit, or {}.
static func target(pos: Vector2, facing: Vector2) -> Dictionary:
	var w := GameState.world
	var c := w.tile_of(pos)
	var best: Dictionary = {}
	var best_d := INF
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var m := at_tile(c + Vector2i(dx, dy))
			if m.is_empty():
				continue
			var r: Rect2 = m.rect
			var near := Vector2(clampf(pos.x, r.position.x, r.end.x), clampf(pos.y, r.position.y, r.end.y))
			var to := near - pos
			if to.length() > REACH or (to.length() > 6.0 and facing.dot(to.normalized()) < 0.2):
				continue
			if to.length() < best_d:
				best_d = to.length()
				best = m
	return best


## False for night-only finds (glowcaps) while it's light.
static func open_now(def: Dictionary) -> bool:
	return not def.get("night_only", false) or GameClock.is_night()


## The mine block's "tool" is a gear kind (Gear): any axe fells, the best one in the pack is used.
static func has_tool(def: Dictionary) -> bool:
	var t := str(def.get("tool", "pickaxe"))
	return t == "" or Gear.best(t) != ""


static func tool_name(def: Dictionary) -> String:
	return str(Content.get_entry("goods", str(def.get("tool", "pickaxe"))).get("name", "pickaxe")).to_lower()


## One swing at `m` (from target()) by a player standing at `from` (trees fall away from it).
## Returns a message for the log, or "" for a plain chip.
static func strike(m: Dictionary, from: Vector2 = Vector2.INF) -> String:
	var def: Dictionary = m.def
	if not open_now(def):
		return "The %s are shut tight by day. Come back after dark." % m.name
	if not has_tool(def):
		return "You need %s to %s the %s." % [_a(tool_name(def)), _done(def), m.name]
	var key: Vector2i = m.key
	var kind := str(def.get("tool", "pickaxe"))
	var n := int(_hits.get(key, 0)) + (Gear.power(kind) if kind != "" else 1)
	var worn := Gear.use(kind) if kind != "" else ""
	if n < int(def.get("hits", 1)):
		_hits[key] = n
		Events.rock_struck.emit(key, false, _material(def))
		return worn
	_hits.erase(key)
	var out := _break(m, from)
	return out + (" " + worn if worn != "" else "")


static func _break(m: Dictionary, from: Vector2) -> String:
	var def: Dictionary = m.def
	var key: Vector2i = m.key
	var w := GameState.world
	var r: Rect2 = m.rect
	var base := Vector2(r.get_center().x, r.end.y - 2.0)  # bottom centre: a trunk's foot
	var fells := _material(def) == "wood"
	var dir := 1.0
	if from != Vector2.INF and from.x > base.x:
		dir = -1.0  # fall away from the player
	if def.has("regrow_hours"):
		w.regrowing[key] = GameClock.total_hours + float(def.regrow_hours)
	else:
		w.removed[key] = GameClock.total_hours + respawn_hours(def)
	w.invalidate_props(key)
	var gains := {}
	var y: Dictionary = def.get("yield", {})
	for g in y:
		var span: Array = y[g]
		gains[g] = int(gains.get(g, 0)) + _rng.randi_range(int(span[0]), int(span[1]))
	var ch: Dictionary = def.get("chance", {})
	for g in ch:
		var c: Array = ch[g]
		if _rng.randf() < float(c[0]):
			gains[g] = int(gains.get(g, 0)) + _rng.randi_range(int(c[1]), int(c[2]))
	# Felled trees drop their logs along the trunk once it hits the ground; everything else
	# pops out around it. One pickup per unit (up to 6 per good), so a haul scatters.
	var height := float(m.get("height", w.tile_size))
	for g in gains:
		var n := int(gains[g])
		var pieces := mini(n, 6)
		for i in pieces:
			var qty := n / pieces + (1 if i < n % pieces else 0)
			var at: Vector2
			if fells:
				var along := lerpf(0.35, 0.95, (i + 0.5) / pieces) * height
				at = base + Vector2(dir * along, _rng.randf_range(-3.0, 3.0))
			else:
				at = r.get_center() + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(6.0, 14.0)
			GameState.drop_on_ground(g, qty, at, r.get_center(), Content.cfg_f("pickup.fall_seconds", 0.75) if fells else 0.0)
	Events.rock_struck.emit(key, true, _material(def))
	if fells:
		Events.tree_felled.emit(key, dir)
	Events.world_changed.emit(key)
	return "You %s the %s." % [_done(def), m.name]


## Context hint for the HUD when standing at a mineable thing, or "".
static func prompt(pos: Vector2, facing: Vector2) -> String:
	var m := target(pos, facing)
	if m.is_empty():
		return ""
	if not open_now(m.def):
		return "%s, shut by day. They open and glow after dark." % _cap(m.name)
	if not has_tool(m.def):
		return "%s. %s would %s it for %s." % [_cap(_a(m.name)), _cap(_a(tool_name(m.def))),
			_done(m.def), _yield_names(m.def)]
	if int(m.def.get("hits", 1)) <= 1:
		return "[Space] %s the %s" % [_cap(str(m.def.get("verb", "mine"))), m.name]
	var kind := str(m.def.get("tool", ""))
	var per := Gear.power(kind) if kind != "" else 1
	var left := ceili(float(int(m.def.get("hits", 1)) - int(_hits.get(m.key, 0))) / per)
	return "[Space] %s the %s (%d more %s)" % [_cap(str(m.def.get("verb", "mine"))), m.name, left,
		"hit" if left == 1 else "hits"]


## Upper-cases the first letter only (String.capitalize() would title-case every word).
static func _cap(s: String) -> String:
	return s.left(1).to_upper() + s.substr(1)


static func _done(def: Dictionary) -> String:
	return str(def.get("done", "break"))


static func _material(def: Dictionary) -> String:
	return str(def.get("material", "stone"))


## "a pickaxe", "an axe", "an oak".
static func _a(noun: String) -> String:
	return ("an " if "aeiou".contains(noun.left(1)) else "a ") + noun


## What it's guaranteed to give, for the hint: "stone", "timber".
static func _yield_names(def: Dictionary) -> String:
	var y: Dictionary = def.get("yield", {})
	var names: Array[String] = []
	for g in y:
		names.append(str(Content.get_entry("goods", str(g)).get("name", g)).to_lower())
	return " and ".join(names) if not names.is_empty() else "what's inside"


## Hours before a felled tree or mined rock comes back.
static func respawn_hours(def: Dictionary) -> float:
	if def.has("respawn_hours"):
		return float(def.respawn_hours)
	return Content.cfg_f("regrow.wood_hours", 240.0) if _material(def) == "wood" else Content.cfg_f("regrow.stone_hours", 720.0)


static func reset() -> void:
	_hits.clear()
