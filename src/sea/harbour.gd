class_name Harbour
extends RefCounted
## The harbour quarter of a coastal town: a quay road from the town down to the shore, a plank
## pier out over the sea, and the harbour buildings round the quay (harbour master, warehouse,
## shipyard, customs house), each shown once the port is big enough for it (level_for).
## Pure data and deterministic, like TownLayout: lay_out() writes the ground into
## WorldModel.overrides and adds the buildings to town.layout.buildings, and stores what the
## view needs as town.harbour. Buildings are placed clear of every lot the town will ever use
## (layout.occupied, at its largest band), so a growing town never moves them.
## Tuning in config "sea" (quay_max_tiles, pier_tiles).

## Harbour buildings in the order they're placed (nearest the pier first), and what each needs.
const BUILDINGS := [["harbour_master", "jetty"], ["warehouse", "harbour"], ["shipyard", "shipyard"], ["customs_house", "customs"]]


## What a port of this band has: {"jetty", "harbour", "shipyard", "customs"} (all false for a
## town without a harbour quarter).
##   jetty     any coastal town with a shore in reach: fishing boats, sea charts
##   harbour   passage, mooring, a warehouse: band 2+ (a fishing port once it has grown), harbour
##             towns and island ports from the start
##   shipyard  buy, repair and refit ships: harbour towns, and any port of band 3+
##   customs   import duty, the bonded warehouse, insurance: band 3+ (port cities)
static func level_for(t: Dictionary, band: int) -> Dictionary:
	var out := {"jetty": false, "harbour": false, "shipyard": false, "customs": false}
	if not t.get("coastal", false) or (t.get("harbour", {}) as Dictionary).is_empty():
		return out
	var tt := Content.get_entry("town_types", str(t.type))
	var start := int(tt.get("size", 2))
	out.jetty = true
	if tt.get("harbour", false) or tt.get("island", false):
		out.harbour = true
	elif band >= 2 and (str(t.type) != "fishing_port" or band > start):
		out.harbour = true
	out.shipyard = out.harbour and (tt.get("harbour", false) or band >= 3)
	out.customs = out.harbour and band >= 3
	return out


## True for open sea (not a river, lake or bog): where a pier can go and ships sail.
static func is_sea(w: WorldModel, t: Vector2i) -> bool:
	if not w.in_bounds(t.x, t.y) or w.is_override(t):
		return false
	if w.tile_walkable(w.base_tile_at(t.x, t.y)):
		return false
	return w.biome_id(w.biome_at(t.x, t.y)).contains("ocean")


## Lay out (or lay out again, after the town changed size) the harbour of town `t`. Needs
## t.layout. Does nothing for a town with no shore within reach.
static func lay_out(w: WorldModel, t: Dictionary) -> void:
	if not t.get("coastal", false):
		return
	var h: Dictionary = t.get("harbour", {})
	if h.is_empty():
		h = _plan(w, t)
		t["harbour"] = h
		if h.is_empty():
			return
	_pave(w, t, h)
	var layout: Dictionary = t.layout
	var lv := level_for(t, int(layout.get("size", 1)))
	for b in BUILDINGS:
		var at: Variant = h.spots.get(b[0], null)
		if at != null and lv.get(b[1], false):
			layout.buildings.append([b[0], at])
	var sh: Vector2i = h.shore
	var tt: Vector2i = t.tile
	var reach := Vector2(sh - tt).length() + 4.0
	layout.radius = maxf(float(layout.radius), reach)
	layout.max_radius = maxf(float(layout.get("max_radius", 0.0)), reach)
	t["radius"] = float(layout.radius)
	var walk: Array = layout.get("walk", [])
	var quay: Vector2 = h.quay
	if not walk.has(quay):
		walk.append(quay)


## Where the harbour goes (pure; nothing written): {} if the sea is out of reach.
## {"shore": tile on the beach where the pier starts, "dir": cardinal Vector2i out to sea,
##  "pier": [tiles], "tip": tile at the pier's end, "quay": local px on the shore,
##  "road": [tiles of the quay road], "spots": {building id: local px anchor},
##  "moor": [local px where ships tie up], "light": local px of the lighthouse spot}
static func _plan(w: WorldModel, t: Dictionary) -> Dictionary:
	var center: Vector2i = t.tile
	var max_t := Content.cfg_i("sea.quay_max_tiles", 56)
	var near_sites: Array = w.sites.filter(func(s): return Vector2(s.tile).distance_to(Vector2(center)) < max_t + 8)
	var best := {}
	for i in 32:
		var dir := Vector2.from_angle(TAU * i / 32.0)
		var last := center
		for k in range(1, max_t + 1):
			var p := center + Vector2i((dir * k).round())
			if not w.in_bounds(p.x, p.y):
				break
			if is_sea(w, p):
				if k > 2 and (best.is_empty() or k < int(best.k)):
					best = {"shore": last, "dir": dir, "k": k}
				break
			if not w.tile_walkable(w.ground_at(p.x, p.y)):
				break  # a river, a mountain, bog water: no quay this way
			var by_site := false
			for s in near_sites:
				by_site = by_site or Vector2(s.tile).distance_to(Vector2(p)) < 4.0
			if by_site:
				break
			last = p
	if best.is_empty():
		return {}
	var shore: Vector2i = best.shore
	var dir: Vector2 = best.dir
	var cards: Array[Vector2i] = []
	cards.append(Vector2i(int(signf(dir.x)), 0) if absf(dir.x) >= absf(dir.y) else Vector2i(0, int(signf(dir.y))))
	cards.append(Vector2i(0, int(signf(dir.y))) if absf(dir.x) >= absf(dir.y) else Vector2i(int(signf(dir.x)), 0))
	var pier_len := Content.cfg_i("sea.pier_tiles", 6)
	var d := Vector2i.ZERO
	var start := shore
	for c in cards:
		if c == Vector2i.ZERO:
			continue
		# Walk the shore a step or two along this way until the sea is right in front.
		for step in 4:
			var n := 0
			for k in range(1, pier_len + 1):
				if not is_sea(w, start + c * k):
					break
				n = k
			if n >= 3:
				d = c
				pier_len = n
				break
			var nxt := start + c
			if not w.tile_walkable(w.ground_at(nxt.x, nxt.y)) or is_sea(w, nxt):
				break
			start = nxt
		if d != Vector2i.ZERO:
			break
		start = shore
	if d == Vector2i.ZERO:
		return {}
	shore = start
	var side := Vector2i(d.y, d.x)
	var pier: Array = []
	for k in range(1, pier_len + 1):
		for o in range(-1, 2):
			var q := shore + d * k + side * o
			if is_sea(w, q):
				pier.append(q)
	var tip := shore + d * pier_len
	var ts := w.tile_size
	var cpx := w.tile_center(center)
	var local := func(q: Vector2i) -> Vector2: return w.tile_center(q) - cpx
	# The quay road: from the shore back toward the town until it meets the town's lots.
	var occupied: Array[Rect2] = []
	occupied.assign(t.layout.get("occupied", []))
	var road: Array = []
	for p in WorldGen._bresenham(shore, center):
		var inside := false
		for q in [p, p + Vector2i(1, 0), p + Vector2i(0, 1)]:
			var lq: Vector2 = local.call(q)
			for o in occupied:
				inside = inside or o.intersects(Rect2(lq - Vector2(ts, ts) * 0.5, Vector2(ts, ts)))
		if inside or w.is_paved(p) or Vector2(p - center).length() < 3.0:
			break
		if not w.tile_walkable(w.ground_at(p.x, p.y)):
			break
		road.append(p)
	# Building spots round the quay, clear of the town's lots, the road and the pier.
	var block: Array[Rect2] = []
	for o in occupied:  # a tile clear of every town lot, so no harbour building crowds a door
		block.append(o.grow(float(ts)))
	for q in road + pier:
		block.append(Rect2(local.call(q) - Vector2(ts, ts) * 0.5, Vector2(ts, ts)).grow(ts * 0.5))
	for q in road:  # the road is two tiles wide
		block.append(Rect2(local.call(q) - Vector2(ts, ts) * 0.5, Vector2(ts * 2, ts * 2)).grow(2.0))
	for back in range(0, 3):  # the cobbled quay
		for o in range(-2, 3):
			var q: Vector2i = shore - d * back + side * o
			block.append(Rect2(local.call(q) - Vector2(ts, ts) * 0.5, Vector2(ts, ts)).grow(2.0))
	var cands: Array[Vector2i] = []
	for dy in range(-12, 13):
		for dx in range(-12, 13):
			var q := shore + Vector2i(dx, dy)
			if Vector2(q - shore).dot(Vector2(d)) <= 0.0:
				cands.append(q)
	cands.sort_custom(func(a, b): return Vector2(a - shore).length_squared() < Vector2(b - shore).length_squared())
	var spots := {}
	var tmp := {"buildings": []}
	for b in BUILDINGS:
		for q in cands:
			var at: Vector2 = local.call(q) + Vector2(0, ts * 0.5)
			if TownLayout._place(tmp, block, str(b[0]), at, w, center, false):
				spots[b[0]] = at
				break
	var moor: Array = []
	for k in range(2, pier_len + 1, 2):
		for o in [-2, 2]:
			var q: Vector2i = shore + d * k + side * o
			if is_sea(w, q):
				moor.append(local.call(q))
	return {"shore": shore, "dir": d, "pier": pier, "tip": tip, "quay": local.call(shore),
		"road": road, "spots": spots, "moor": moor, "light": local.call(tip) + Vector2(side) * ts * 1.5,
		"k": int(best.k)}


## Write the quay, the road and the pier into the ground.
static func _pave(w: WorldModel, t: Dictionary, h: Dictionary) -> void:
	var road := Content.index_of("tiles", "road")
	var street := Content.index_of("tiles", "street")
	var d: Vector2i = h.dir
	var deck := Content.index_of("tiles", "pier" if d.x == 0 else "pier_ew")
	var tip_deck := Content.index_of("tiles", "pier_end")
	var tip: Vector2i = h.tip
	var lots: Array = t.layout.get("occupied", [])
	var cpx := w.tile_center(t.tile)
	var ts := float(w.tile_size)
	for p in h.road:
		for o in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1)]:
			var q: Vector2i = p + o
			var lq := w.tile_center(q) - cpx
			var in_lot := false
			for r in lots:
				in_lot = in_lot or (r as Rect2).intersects(Rect2(lq - Vector2(ts, ts) * 0.5, Vector2(ts, ts)))
			if not in_lot and w.tile_walkable(w.ground_at(q.x, q.y)) and not w.is_paved(q):
				w.set_override(q, road)
	var shore: Vector2i = h.shore
	var side := Vector2i(d.y, d.x)
	for back in range(0, 3):  # a cobbled quay where the road meets the pier (never over a town lot)
		for o in range(-2, 3):
			var q := shore - d * back + side * o
			var lq := w.tile_center(q) - cpx
			var in_lot := false
			for r in lots:
				in_lot = in_lot or (r as Rect2).intersects(Rect2(lq - Vector2(ts, ts) * 0.5, Vector2(ts, ts)))
			if not in_lot and w.tile_walkable(w.ground_at(q.x, q.y)):
				w.set_override(q, street)
	for q in h.pier:
		var qq: Vector2i = q
		var on_tip := Vector2(qq - tip).dot(Vector2(d)) == 0.0
		w.set_override(q, tip_deck if on_tip else deck)
	w.clear_prop_cache()
