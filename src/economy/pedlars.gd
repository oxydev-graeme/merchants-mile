class_name Pedlars
extends RefCounted
## Travelling pedlars: lone traders who walk the roads from town to town, resting a few hours
## in each. Where a pedlar is at any moment is worked out from the seed and the game clock
## (no saved state): pedlar i starts in some town, and each leg picks a road out of the town
## it's in. Each leg they carry a few goods bought cheap where they set out, sold to you at a
## markup, and they'll buy what you carry at a cut of what it fetches where they're heading.
## So meeting one on the road can save you a trip. What you trade with them is remembered for
## that leg only (session memory, not saved). Tuning in config.json "pedlars".

static var _sold: Dictionary = {}    ## "i:leg" -> {good: qty the pedlar has sold you}
static var _bought: Dictionary = {}  ## "i:leg" -> units the pedlar has bought from you
static var _resume: Dictionary = {}  ## i -> [leg, start hour, town, seed]: skip legs already walked


static func count() -> int:
	return Content.cfg_i("pedlars.count", 8) if GameState.world and GameState.world.roads.size() > 0 else 0


static func name_of(i: int) -> String:
	var names: Array = Content.single("names").get("pedlar_names", ["Hob"])
	return str(names[(i * 7 + GameState.world.world_seed) % names.size()])


## Roads leaving a town: [{road, forward}] (forward = the road's points run away from it).
static func _roads_from(town_id: String) -> Array:
	var out: Array = []
	for r in GameState.world.roads:
		if r.a == town_id:
			out.append({"road": r, "forward": true})
		elif r.b == town_id:
			out.append({"road": r, "forward": false})
	return out


static func _road_len(pts: Array) -> float:
	var n := 0.0
	for k in pts.size() - 1:
		n += Vector2(pts[k]).distance_to(Vector2(pts[k + 1]))
	return n


## Where pedlar `i` is at game hour `hours`: {"leg", "from", "to", "resting" (in `from`),
## "pos" (world px), "dir" (unit facing)}.
static func state(i: int, hours: float) -> Dictionary:
	var w := GameState.world
	var speed := Content.cfg_f("pedlars.speed_tiles_per_hour", 40.0)
	var rest := Content.cfg_f("pedlars.rest_hours", 4.0)
	var town: String = w.towns[(i * 5 + 3) % w.towns.size()].id
	var t := -float(i) * 2.7  # stagger their timetables
	var leg := 0
	var r0: Array = _resume.get(i, [])
	if not r0.is_empty() and int(r0[3]) == w.world_seed and hours >= float(r0[1]):
		leg = int(r0[0])
		t = float(r0[1])
		town = str(r0[2])
	while true:
		_resume[i] = [leg, t, town, w.world_seed]
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([w.world_seed, "pedlar", i, leg])
		var exits := _roads_from(town)
		if exits.is_empty():
			return {"leg": leg, "from": town, "to": town, "resting": true, "pos": _rest_spot(town, i), "dir": Vector2.DOWN}
		var pick: Dictionary = exits[rng.randi() % exits.size()]
		var pts: Array = pick.road.get("points", [])
		if not pick.forward:
			pts = pts.duplicate()
			pts.reverse()
		var to := str(pick.road.b if pick.forward else pick.road.a)
		var walk_h := _road_len(pts) / speed
		if hours < t + rest:
			return {"leg": leg, "from": town, "to": to, "resting": true, "pos": _rest_spot(town, i), "dir": Vector2.DOWN}
		if hours < t + rest + walk_h:
			var along := (hours - t - rest) * speed
			var at := _along(pts, along)
			return {"leg": leg, "from": town, "to": to, "resting": false, "pos": w.tile_center(Vector2i.ZERO) + at[0] * w.tile_size, "dir": at[1]}
		t += rest + walk_h
		town = to
		leg += 1
	return {}


## [point (tiles, float), direction] `dist` tiles along a polyline.
static func _along(pts: Array, dist: float) -> Array:
	for k in pts.size() - 1:
		var a := Vector2(pts[k])
		var b := Vector2(pts[k + 1])
		var seg := a.distance_to(b)
		if dist <= seg or k == pts.size() - 2:
			return [a.lerp(b, clampf(dist / maxf(seg, 0.001), 0.0, 1.0)), (b - a).normalized()]
		dist -= seg
	return [Vector2(pts[-1]), Vector2.DOWN]


## Where a resting pedlar stands: on the square, a little off to one side.
static func _rest_spot(town_id: String, i: int) -> Vector2:
	var w := GameState.world
	var t: Dictionary = w.town_by_id[town_id]
	var r := float(t.get("layout", {}).get("plaza_radius", 4)) * w.tile_size * 0.6
	return w.tile_center(t.tile) + Vector2.from_angle(PI * 0.15 + i * 2.3) * r


## What pedlar `i` carries on leg `leg` from `from`: {good: {"qty", "price"}} (price to you).
static func stock(i: int, leg: int, from: String) -> Dictionary:
	var m: Market = GameState.markets[from]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([GameState.world.world_seed, "pedlar_stock", i, leg])
	var goods: Array = m.goods().filter(func(g): return bool(Content.get_entry("goods", g).get("tradeable", true)))
	goods.sort_custom(func(a, b): return m.buy_price(a) / float(Content.get_entry("goods", a).base_price) < m.buy_price(b) / float(Content.get_entry("goods", b).base_price))
	var out := {}
	var key := "%d:%d" % [i, leg]
	var sold: Dictionary = _sold.get(key, {})
	var markup := Content.cfg_f("pedlars.markup", 1.25)
	for g in goods.slice(0, Content.cfg_i("pedlars.goods", 3)):
		var qty := rng.randi_range(3, 9) - int(sold.get(g, 0))
		if qty > 0:
			out[g] = {"qty": qty, "price": maxi(1, int(round(m.buy_price(g) * markup)))}
	return out


## What pedlar `i` pays you for a unit of `g` on a leg heading to `to`.
static func offer(g: String, to: String) -> int:
	var m: Market = GameState.markets[to]
	return maxi(1, int(m.sell_price(g) * Content.cfg_f("pedlars.buy_cut", 0.8)))


static func can_buy_more(i: int, leg: int) -> bool:
	return int(_bought.get("%d:%d" % [i, leg], 0)) < Content.cfg_i("pedlars.buy_limit", 20)


## You buy one unit from pedlar `i`. Returns a message ("" on success).
static func buy_from(i: int, st: Dictionary, g: String) -> String:
	var s := stock(i, int(st.leg), str(st.from))
	if not s.has(g):
		return "Sold out of that."
	var p := int(s[g].price)
	if GameState.gold() < p:
		return "You can't afford it."
	if GameState.add_cargo(g, 1) < 1:
		return "Your pack is full."
	GameState.add_gold(-p, "Pedlar purchase", "", g, 1)
	var key := "%d:%d" % [i, int(st.leg)]
	var sold: Dictionary = _sold.get(key, {})
	sold[g] = int(sold.get(g, 0)) + 1
	_sold[key] = sold
	Sfx.play("coin")
	return ""


## You sell one unit to pedlar `i`. Returns a message ("" on success).
static func sell_to(i: int, st: Dictionary, g: String) -> String:
	if GameState.cargo_qty(g) < 1:
		return "You have none."
	if not Content.get_entry("goods", g).get("tradeable", true):
		return "That isn't yours to sell."
	if Content.get_entry("goods", g).get("contraband", false):
		return "Not that. Not on the open road."
	if not can_buy_more(i, int(st.leg)):
		return "The pedlar's pack is full."
	var p := Perish.price(g, offer(g, str(st.to)))
	GameState.remove_cargo(g, 1)
	GameState.add_gold(p, "Pedlar sale", "", g, 1)
	var key := "%d:%d" % [i, int(st.leg)]
	_bought[key] = int(_bought.get(key, 0)) + 1
	Sfx.play("coin")
	return ""


static func reset() -> void:
	_resume.clear()
	_sold.clear()
	_bought.clear()
