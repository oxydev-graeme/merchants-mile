class_name Mining
extends RefCounted
## Breaking rocks and boulders. Anything with a "mine" block in tiles.json (object tiles) or
## props.json (props) can be mined: {"tool": good id, "hits": n, "yield": {good: [min, max]},
## "chance": {good: [probability, min, max]}}. Swinging (Space, or clicking the rock) with the
## tool in your pack chips at it; the last hit breaks it, adds the yield to your cargo and
## records the tile in WorldModel.removed (saved), so it stays gone.

const REACH := 24.0  ## px from the player's feet to the nearest point of the rock

static var _hits: Dictionary = {}  ## key tile -> hits so far (forgotten on load; rocks are patient)
static var _rng := RandomNumberGenerator.new()


## The mineable thing covering tile `t`: {"key", "def", "name", "rect" (world px)}, or {}.
static func at_tile(t: Vector2i) -> Dictionary:
	var w := GameState.world
	var p := w.prop_covering(t)
	if not p.is_empty():
		var e := Content.entry_at("props", int(p.prop))
		if not e.has("mine"):
			return {}
		return {"key": p.anchor, "def": e.mine, "name": str(e.get("name", e.id)).to_lower(),
			"rect": Rect2(Vector2(p.anchor) * w.tile_size, Vector2(p.size) * w.tile_size)}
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


static func has_tool(def: Dictionary) -> bool:
	return GameState.cargo_qty(str(def.get("tool", "pickaxe"))) > 0


static func tool_name(def: Dictionary) -> String:
	return str(Content.get_entry("goods", str(def.get("tool", "pickaxe"))).get("name", "pickaxe")).to_lower()


## One swing at `m` (from target()). Returns a message for the log, or "" for a plain chip.
static func strike(m: Dictionary) -> String:
	var def: Dictionary = m.def
	if not has_tool(def):
		return "You need a %s to break the %s." % [tool_name(def), m.name]
	var key: Vector2i = m.key
	var n := int(_hits.get(key, 0)) + 1
	if n < int(def.get("hits", 1)):
		_hits[key] = n
		Events.rock_struck.emit(key, false)
		return ""
	_hits.erase(key)
	return _break(m)


static func _break(m: Dictionary) -> String:
	var def: Dictionary = m.def
	var key: Vector2i = m.key
	var w := GameState.world
	w.removed[key] = true
	w.invalidate_props(key)
	var got: Array[String] = []
	var lost := false
	var gains := {}
	var y: Dictionary = def.get("yield", {})
	for g in y:
		var r: Array = y[g]
		gains[g] = int(gains.get(g, 0)) + _rng.randi_range(int(r[0]), int(r[1]))
	var ch: Dictionary = def.get("chance", {})
	for g in ch:
		var r: Array = ch[g]
		if _rng.randf() < float(r[0]):
			gains[g] = int(gains.get(g, 0)) + _rng.randi_range(int(r[1]), int(r[2]))
	for g in gains:
		var fit := GameState.add_cargo(g, int(gains[g]))
		if fit > 0:
			got.append("%d %s" % [fit, str(Content.get_entry("goods", g).get("name", g)).to_lower()])
		lost = lost or fit < int(gains[g])
	Events.rock_struck.emit(key, true)
	Events.world_changed.emit(key)
	var msg := "You break the %s" % m.name
	if not got.is_empty():
		msg += ": +" + ", +".join(got)
	msg += "."
	if lost:
		msg += " Your pack is full; the rest is left on the ground."
	return msg


## Context hint for the HUD when standing at a mineable thing, or "".
static func prompt(pos: Vector2, facing: Vector2) -> String:
	var m := target(pos, facing)
	if m.is_empty():
		return ""
	if not has_tool(m.def):
		return "A %s. A %s would break it for stone." % [m.name, tool_name(m.def)]
	var left := int(m.def.get("hits", 1)) - int(_hits.get(m.key, 0))
	return "[Space] Mine the %s (%d more %s)" % [m.name, left, "hit" if left == 1 else "hits"]


static func reset() -> void:
	_hits.clear()
