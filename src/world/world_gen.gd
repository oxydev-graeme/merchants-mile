class_name WorldGen
extends RefCounted
## Builds a WorldModel from a seed, in stages:
##   1. macro layer: biome per chunk (used by the map, towns and roads)
##   2. towns: spaced out on land, type chosen from data/town_types.json by biome
##   3. roads: A* over the macro grid; Kruskal-style so every kept town is connected,
##      plus a few extra links for loops; towns that can't be reached are dropped
##   0. rivers: from high ground, downhill on the macro grid to the sea (or a lake)
##   4. rasterise: rivers, then roads (bridges where they cross water), then town plazas,
##      all written into WorldModel.overrides
## If a seed gives too few towns, the next seed is tried (the model records the seed used).
##   4b. fords: a slow crossing or two per river, well away from the (tolled) bridges
##   5. sites (Sites.place): ruins, shrines, wrecks, abandoned camps, from their own RNG
##   6. the sea (SeaGen.add): islands, harbour towns, harbour quarters, sea lanes, pirate coves
## New world features (dungeons, landmarks) belong here as another stage.

const MAX_ATTEMPTS := 10


## `bands` (town id -> size band, from a save) lays grown towns out at their current size.
static func generate(seed_value: int, bands: Dictionary = {}) -> WorldModel:
	var w: WorldModel = null
	var min_towns := Content.cfg_i("world.min_towns", 6)
	for attempt in MAX_ATTEMPTS:
		w = WorldModel.new(seed_value + attempt * 7919)
		var rng := RandomNumberGenerator.new()
		rng.seed = w.world_seed
		_build_macro(w)
		_build_rivers(w, rng)
		_place_towns(w, rng)
		_build_roads(w, rng)
		if w.towns.size() >= min_towns:
			break
		push_warning("WorldGen: seed %d gave only %d towns, retrying" % [w.world_seed, w.towns.size()])
	_rasterize(w, bands)
	Sites.place(w)  # from its own RNG: ruins, shrines, wrecks, abandoned camps
	SeaGen.add(w, bands)  # last, from its own RNG: islands, harbour towns, harbours, sea lanes, coves
	w.clear_prop_cache()  # props rolled before roads and plazas existed may sit on them
	return w


## Lay a town out again at another size band (it grew or declined). The ground it covers is put
## back exactly as it was before the town was first laid out, so the result is the same as a
## fresh world generated with this band. Returns the chunks that changed.
static func relayout_town(w: WorldModel, t: Dictionary, band: int) -> Array[Vector2i]:
	var pre: Dictionary = t.get("pre_layout", {})
	var center: Vector2i = t.tile
	var r := TownLayout.clear_radius(t)
	var chunks := {}
	for dy in range(-r - 1, r + 2):
		for dx in range(-r - 1, r + 2):
			var p := center + Vector2i(dx, dy)
			var c := w.chunk_of_tile(p)
			chunks[c] = true
			if pre.has(p):
				w.set_override(p, int(pre[p]))
			elif w.overrides.has(c):
				w.overrides[c].erase(p)
	w.clear_prop_cache()
	t["layout"] = TownLayout.build(w, t, _town_rng(w, t), band)
	t["radius"] = float(t.layout.radius)
	Harbour.lay_out(w, t)
	w.clear_prop_cache()
	var out: Array[Vector2i] = []
	out.assign(chunks.keys())
	return out


static func _town_rng(w: WorldModel, t: Dictionary) -> RandomNumberGenerator:
	var trng := RandomNumberGenerator.new()
	trng.seed = w.world_seed * 31 + hash(str(t.id))
	return trng


static func _build_macro(w: WorldModel) -> void:
	var n := w.size_chunks
	var half := w.chunk_size / 2
	w.macro.resize(n * n)
	for cy in n:
		for cx in n:
			w.macro[cy * n + cx] = w.biome_at(cx * w.chunk_size + half, cy * w.chunk_size + half)


# --- Towns -------------------------------------------------------------------

static func _place_towns(w: WorldModel, rng: RandomNumberGenerator) -> void:
	var n := w.size_chunks
	var want := Content.cfg_i("world.town_count", 30)
	var spacing := Content.cfg_f("world.town_min_spacing_chunks", 15.0)
	var types := Content.all("town_types")
	var type_counts := {}
	var names_used := {}
	var margin := 4
	var cs := w.chunk_size
	for i in want * 400:
		if w.towns.size() >= want:
			break
		var c := Vector2i(rng.randi_range(margin, n - 1 - margin), rng.randi_range(margin, n - 1 - margin))
		var b := w.macro_biome(c)
		if not w.biome_walkable(b) or _near_river(w, c, 1):
			continue
		var too_close := false
		for t in w.towns:
			if Vector2(t.chunk).distance_to(Vector2(c)) < spacing:
				too_close = true
				break
		if too_close:
			continue
		var coastal := _is_coastal(w, c, 2)
		var type_id := _pick_town_type(types, w.biome_id(b), coastal, type_counts, rng)
		if type_id == "":
			continue
		type_counts[type_id] = int(type_counts.get(type_id, 0)) + 1
		var tile := Vector2i(c.x * cs + cs / 2 + rng.randi_range(-3, 3), c.y * cs + cs / 2 + rng.randi_range(-3, 3))
		w.add_town({
			"id": "town_%d" % w.towns.size(),
			"name": _make_name(rng, names_used),
			"type": type_id,
			"tile": tile,
			"chunk": c,
			"biome": w.biome_id(b),
			"coastal": coastal,
		})


static func _is_coastal(w: WorldModel, c: Vector2i, r: int) -> bool:
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if not w.biome_walkable(w.macro_biome(c + Vector2i(dx, dy))):
				var bid := w.biome_id(w.macro_biome(c + Vector2i(dx, dy)))
				if bid.contains("ocean"):
					return true
	return false


static func _pick_town_type(types: Array, biome: String, coastal: bool, counts: Dictionary, rng: RandomNumberGenerator) -> String:
	var ids: Array = []
	var weights: Array = []
	var total := 0.0
	for t in types:
		if t.get("coastal", false) and not coastal:
			continue
		var wgt := float(t.get("biome_weights", {}).get(biome, 0.0)) * float(t.get("rarity", 1.0))
		wgt /= 1.0 + float(counts.get(t.id, 0))  # favour variety
		if wgt <= 0.0:
			continue
		ids.append(t.id)
		weights.append(wgt)
		total += wgt
	if ids.is_empty():
		return ""
	var r := rng.randf() * total
	for i in ids.size():
		r -= weights[i]
		if r <= 0.0:
			return ids[i]
	return ids[-1]


static func _make_name(rng: RandomNumberGenerator, used: Dictionary) -> String:
	var names := Content.single("names")
	var pre: Array = names.get("town_prefixes", ["Town"])
	var suf: Array = names.get("town_suffixes", [""])
	for i in 50:
		var name := str(pre[rng.randi() % pre.size()]) + str(suf[rng.randi() % suf.size()])
		if not used.has(name):
			used[name] = true
			return name
	return "Town %d" % used.size()


# --- Rivers ------------------------------------------------------------------

## Rivers run on the macro grid: from a high chunk, always to the lowest unvisited neighbour,
## until they reach the sea (or join another river). A river that gets stuck in a hollow for
## too long ends in a lake. Kept rivers are recorded in w.rivers as {cells, lake}.
static func _build_rivers(w: WorldModel, rng: RandomNumberGenerator) -> void:
	var n := w.size_chunks
	var want := Content.cfg_i("world.river_count", 12)
	var min_len := Content.cfg_i("world.river_min_chunks", 8)
	var half := w.chunk_size / 2
	var elev := PackedFloat32Array()
	elev.resize(n * n)
	for cy in n:
		for cx in n:
			elev[cy * n + cx] = w.elevation(cx * w.chunk_size + half, cy * w.chunk_size + half)
	var taken := {}  # chunk -> true for chunks with a river
	var sources: Array[Vector2i] = []
	for i in want * 60:
		if w.rivers.size() >= want:
			break
		var c := Vector2i(rng.randi_range(4, n - 5), rng.randi_range(4, n - 5))
		var e := elev[c.y * n + c.x]
		if e < 0.3 or e > 0.6 or taken.has(c):
			continue
		var far := true
		for s in sources:
			far = far and Vector2(s).distance_to(Vector2(c)) > 14.0
		if not far:
			continue
		var cells: Array[Vector2i] = [c]
		var seen := {c: true}
		var uphill := 0
		var ends := ""
		while cells.size() < 400:
			var cur: Vector2i = cells[-1]
			var best := Vector2i.MAX
			var best_e := INF
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = cur + d
				if q.x < 0 or q.y < 0 or q.x >= n or q.y >= n or seen.has(q):
					continue
				var qe := elev[q.y * n + q.x] + rng.randf() * 0.01
				if qe < best_e:
					best_e = qe
					best = q
			if best == Vector2i.MAX:
				ends = "lake"
				break
			if best_e > elev[cur.y * n + cur.x]:
				uphill += 1
				if uphill > 3:
					ends = "lake"
					break
			cells.append(best)
			seen[best] = true
			if not w.biome_walkable(w.macro_biome(best)) and w.biome_id(w.macro_biome(best)).contains("ocean"):
				ends = "sea"
				break
			if taken.has(best):
				ends = "join"
				break
		if cells.size() < min_len or ends == "":
			continue
		for q in cells:
			taken[q] = true
		sources.append(c)
		w.rivers.append({"cells": cells, "lake": ends == "lake"})
	w.river_chunks = taken


static func _near_river(w: WorldModel, c: Vector2i, r: int) -> bool:
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if w.river_chunks.has(c + Vector2i(dx, dy)):
				return true
	return false


## Water tiles for each river: a smoothed, wiggling line through jittered chunk centres,
## 2 tiles wide at the source widening to 4 near the mouth, plus a lake if it ended in one.
static func _rasterize_rivers(w: WorldModel) -> void:
	var water := Content.index_of("tiles", "water")
	var cs := w.chunk_size
	for r in w.rivers:
		var cells: Array = r.cells
		var pts: Array[Vector2] = []
		for c in cells:
			var jx := (WorldModel.hash2(c.x, c.y, w.world_seed + 91) - 0.5) * cs * 0.6
			var jy := (WorldModel.hash2(c.x, c.y, w.world_seed + 92) - 0.5) * cs * 0.6
			pts.append(Vector2(c.x * cs + cs / 2.0 + jx, c.y * cs + cs / 2.0 + jy))
		var tiles: Array = []
		var total := pts.size() - 1
		for i in total:
			var p0: Vector2 = pts[maxi(i - 1, 0)]
			var p1: Vector2 = pts[i]
			var p2: Vector2 = pts[i + 1]
			var p3: Vector2 = pts[mini(i + 2, total)]
			var steps := int(p1.distance_to(p2) * 1.5) + 1
			for s in steps:
				var t := float(s) / steps
				var p := _catmull(p0, p1, p2, p3, t)
				var along := (i + t) / maxf(1.0, total)
				var rad := lerpf(1.0, 2.1, along)
				_stamp(w, p, rad, water)
		if r.lake:
			var end: Vector2 = pts[-1]
			var lr := 3.0 + WorldModel.hash2(int(end.x), int(end.y), w.world_seed + 93) * 4.0
			for k in 6:  # a lumpy lake: overlapping discs
				var o := Vector2.from_angle(k * 1.1 + w.world_seed) * lr * 0.6
				_stamp(w, end + o, lr * (0.6 + 0.1 * k), water)
		r["points"] = pts


static func _catmull(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)


## Water in a disc of radius `rad` tiles round `p` (tiles), except over the sea itself.
static func _stamp(w: WorldModel, p: Vector2, rad: float, water: int) -> void:
	var r := int(ceil(rad))
	var c := Vector2i(floori(p.x), floori(p.y))
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var t := c + Vector2i(dx, dy)
			if Vector2(t) .distance_to(p - Vector2(0.5, 0.5)) > rad or not w.in_bounds(t.x, t.y):
				continue
			if w.is_override(t) or not w.tile_walkable(w.base_tile_at(t.x, t.y)) and w.biome_id(w.biome_at(t.x, t.y)).contains("ocean"):
				continue
			w.set_override(t, water)


# --- Roads -------------------------------------------------------------------

static func _build_roads(w: WorldModel, rng: RandomNumberGenerator) -> void:
	var n := w.size_chunks
	var astar := AStarGrid2D.new()
	astar.region = Rect2i(0, 0, n, n)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	for cy in n:
		for cx in n:
			var b := w.macro[cy * n + cx]
			var c := Vector2i(cx, cy)
			if w.biome_walkable(b):
				# Rivers cost extra, so roads cross them instead of running alongside.
				var river := Content.cfg_f("world.road_river_cost", 4.0) if w.river_chunks.has(c) else 0.0
				astar.set_point_weight_scale(c, w.biome_road_cost(b) + river)
			else:
				astar.set_point_solid(c, true)

	var count := w.towns.size()
	var link_dist := Content.cfg_f("world.road_link_distance_chunks", 40.0)
	var pairs: Array = []
	for i in count:
		for j in range(i + 1, count):
			var d := Vector2(w.towns[i].chunk).distance_to(Vector2(w.towns[j].chunk))
			if d <= link_dist:
				pairs.append([d, i, j])
	pairs.sort_custom(func(a, b): return a[0] < b[0])

	var parent: Array = range(count)
	var find := func(x: int) -> int:
		while parent[x] != x:
			parent[x] = parent[parent[x]]
			x = parent[x]
		return x
	var extra_chance := Content.cfg_f("world.extra_road_chance", 0.3)
	var linked := {}
	# Pass 1: connect components, shortest links first. Pass 2: a few extra links for loops.
	for pass_no in 2:
		for p in pairs:
			var i: int = p[1]
			var j: int = p[2]
			var key := "%d-%d" % [i, j]
			if linked.has(key):
				continue
			var ri: int = find.call(i)
			var rj: int = find.call(j)
			if pass_no == 0 and ri == rj:
				continue
			if pass_no == 1 and (ri != rj or rng.randf() > extra_chance or p[0] > link_dist * 0.6):
				continue
			var path: Array[Vector2i] = astar.get_id_path(w.towns[i].chunk, w.towns[j].chunk)
			if path.is_empty():
				continue
			linked[key] = true
			parent[ri] = rj
			w.roads.append({"a": w.towns[i].id, "b": w.towns[j].id, "cells": path})

	# Keep only the largest connected group of towns.
	var sizes := {}
	for i in count:
		var r: int = find.call(i)
		sizes[r] = int(sizes.get(r, 0)) + 1
	var best := -1
	var best_size := 0
	for r in sizes:
		if sizes[r] > best_size:
			best_size = sizes[r]
			best = r
	var kept: Array = []
	var kept_ids := {}
	for i in count:
		if find.call(i) == best:
			kept.append(w.towns[i])
			kept_ids[w.towns[i].id] = true
	w.towns = []
	w.town_by_id = {}
	for t in kept:
		w.add_town(t)
	w.roads = w.roads.filter(func(r): return kept_ids.has(r.a) and kept_ids.has(r.b))


## A straight deck from bank tile `from` to bank tile `to`, 3 tiles wide, along the main axis.
## East-west decks use the rotated plank tile (bridge_ew) so planks always cross the way you walk.
static func _bridge(w: WorldModel, from: Vector2i, to: Vector2i, road: int, bridge: int) -> void:
	var vertical := absi(to.y - from.y) >= absi(to.x - from.x)
	var deck := bridge if vertical else Content.index_of("tiles", "bridge_ew")
	if deck < 0:
		deck = bridge
	var mid := (from + to) / 2
	var lo := mini(from.y, to.y) if vertical else mini(from.x, to.x)
	var hi := maxi(from.y, to.y) if vertical else maxi(from.x, to.x)
	# Another road already bridged this crossing (roads often share a stretch): use that one.
	for s in range(lo - 1, hi + 2):
		for k in range(-3, 4):
			var q := Vector2i(mid.x + k, s) if vertical else Vector2i(s, mid.y + k)
			if _is_bridge(w, q):
				return
	var idx := w.bridges.size()
	w.bridges.append({"mid": mid, "from": from, "to": to, "vertical": vertical})
	for s in range(lo - 1, hi + 2):
		for k in range(-1, 2):
			var q := Vector2i(mid.x + k, s) if vertical else Vector2i(s, mid.y + k)
			if not w.in_bounds(q.x, q.y):
				continue
			if (s >= lo and s <= hi) or _needs_bridge(w, q) or _is_bridge(w, q):
				w.set_override(q, deck)  # a rectangle bank to bank, plus any water it overhangs
				w.bridge_tiles[q] = idx
			elif not w.is_override(q) or w.tile_at(q.x, q.y) == road:
				w.set_override(q, road)
	# Join the deck's ends to where the road meets each bank.
	for end in [from, to]:
		var tip := Vector2i(mid.x, end.y + (-1 if end.y < mid.y else 1)) if vertical else Vector2i(end.x + (-1 if end.x < mid.x else 1), mid.y)
		_line_plain(w, end, tip, road)


## Water a road must bridge. Ground marked "road_fills" (bog pools) is just paved over, so
## swamp roads become causeways instead of a scatter of plank rafts.
## Only rivers and their lakes (water overrides) get bridges: roads only ever clip the sea at
## the coast (the macro route avoids sea chunks), so there they're built out as a causeway.
static func _needs_bridge(w: WorldModel, q: Vector2i) -> bool:
	var g := w.ground_at(q.x, q.y)
	if w.tile_walkable(g) or not w.is_override(q):
		return false
	return not bool(Content.entry_at("tiles", g).get("road_fills", false))


static func _is_bridge(w: WorldModel, q: Vector2i) -> bool:
	if not w.is_override(q):
		return false
	var id := str(Content.entry_at("tiles", w.tile_at(q.x, q.y)).get("id", ""))
	return id == "bridge" or id == "bridge_ew"


static func _line_plain(w: WorldModel, a: Vector2i, b: Vector2i, road: int) -> void:
	var n := maxi(absi(b.x - a.x), absi(b.y - a.y))
	for i in n + 1:
		var p := Vector2i(Vector2(a).lerp(Vector2(b), float(i) / maxf(1.0, n)).round())
		for o in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1)]:
			var q: Vector2i = p + o
			if not _needs_bridge(w, q) and not _is_bridge(w, q):
				w.set_override(q, road)


# --- Rasterise roads and plazas into tile overrides ----------------------------

## One road's tile points (jittered chunk centres between its towns), written into the ground.
static func _lay_one_road(w: WorldModel, r: Dictionary) -> void:
	var cs := w.chunk_size
	var cells: Array = r.cells
	var pts: Array = [w.town_by_id[r.a].tile]
	for i in range(1, cells.size() - 1):
		var c: Vector2i = cells[i]
		var jx := int((WorldModel.hash2(c.x, c.y, w.world_seed + 77) - 0.5) * 8.0)
		var jy := int((WorldModel.hash2(c.x, c.y, w.world_seed + 78) - 0.5) * 8.0)
		pts.append(Vector2i(c.x * cs + cs / 2 + jx, c.y * cs + cs / 2 + jy))
	pts.append(w.town_by_id[r.b].tile)
	r["points"] = pts
	_lay_road(w, pts, Content.index_of("tiles", "road"), Content.index_of("tiles", "bridge"))


static func _rasterize(w: WorldModel, bands: Dictionary = {}) -> void:
	_rasterize_rivers(w)
	for r in w.roads:
		_lay_one_road(w, r)
	for t in w.towns:
		# Remember the ground under the town before it's laid out, so it can be redone later at
		# another size (relayout_town). Only the tiles that were overrides (roads, rivers) matter.
		var pre := {}
		var r := TownLayout.clear_radius(t)
		var center: Vector2i = t.tile
		for dy in range(-r - 1, r + 2):
			for dx in range(-r - 1, r + 2):
				var p := center + Vector2i(dx, dy)
				var ov: Dictionary = w.overrides.get(w.chunk_of_tile(p), {})
				if ov.has(p):
					pre[p] = ov[p]
		t["pre_layout"] = pre
		t["layout"] = TownLayout.build(w, t, _town_rng(w, t), int(bands.get(t.id, -1)))
		t["radius"] = float(t.layout.radius)
	_place_fords(w)


## Fords: the back way over a river. Up to `fords.per_river` places per river, at least
## `fords.bridge_gap_tiles` from any bridge and well clear of towns, where the river's water is
## turned into a shallow "ford" patch bank to bank. Wading is slow (Tolls explains why it's worth
## it). From their own RNG, so they never move anything else.
static func _place_fords(w: WorldModel) -> void:
	var ford := Content.index_of("tiles", "ford")
	var water := Content.index_of("tiles", "water")
	if ford < 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([w.world_seed, "fords"])
	var gap := Content.cfg_f("fords.bridge_gap_tiles", 50.0)
	var spacing := Content.cfg_f("fords.spacing_tiles", 60.0)
	var per := Content.cfg_i("fords.per_river", 2)
	for r in w.rivers:
		var pts: Array = r.get("points", [])
		if pts.size() < 6:
			continue
		var made := 0
		for attempt in 12:
			if made >= per:
				break
			var i := rng.randi_range(2, int((pts.size() - 1) * 0.85))
			var p: Vector2 = pts[i]
			var ok := true
			for b in w.bridges:
				if Vector2(b.mid).distance_to(p) < gap:
					ok = false
					break
			for f in w.fords:
				if ok and Vector2(f).distance_to(p) < spacing:
					ok = false
			for t in w.towns:
				if ok and Vector2(t.tile).distance_to(p) < float(t.get("layout", {}).get("max_radius", 12)) + 12.0:
					ok = false
			if not ok:
				continue
			var along := float(i) / maxf(1.0, pts.size() - 1)
			var rad := lerpf(1.0, 2.1, along) + 1.6
			var c := Vector2i(floori(p.x), floori(p.y))
			var cells := 0
			for dy in range(-4, 5):
				for dx in range(-4, 5):
					var q := c + Vector2i(dx, dy)
					if Vector2(q).distance_to(p - Vector2(0.5, 0.5)) <= rad and w.is_override(q) and w.tile_at(q.x, q.y) == water:
						w.set_override(q, ford)
						cells += 1
			if cells > 0:
				w.fords.append(c)
				made += 1


## A road along `pts` (tiles), 2 tiles wide, walked as one continuous line so a crossing that
## spans two segments is still one bridge. Where it meets river water it lays a straight 3-wide
## deck across (along the road's main axis) instead of a staircase of planks.
static func _lay_road(w: WorldModel, pts: Array, road: int, bridge: int) -> void:
	var tiles: Array[Vector2i] = []
	for i in pts.size() - 1:
		var seg := _bresenham(pts[i], pts[i + 1])
		if i > 0:
			seg.remove_at(0)
		tiles.append_array(seg)
	var wet_from := Vector2i.MAX  # last dry tile before the current water crossing
	var last_dry: Vector2i = tiles[0]
	for p in tiles:
		var wet := _needs_bridge(w, p)  # rivers are already overrides
		if wet and wet_from == Vector2i.MAX:
			wet_from = last_dry
		elif not wet:
			if wet_from != Vector2i.MAX:
				_bridge(w, wet_from, p, road, bridge)
				wet_from = Vector2i.MAX
			for o in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1)]:
				var q: Vector2i = p + o
				if not _needs_bridge(w, q) and not _is_bridge(w, q):
					w.set_override(q, road)
			last_dry = p
	if wet_from != Vector2i.MAX:
		_bridge(w, wet_from, tiles[-1], road, bridge)


static func _bresenham(a: Vector2i, b: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var dx := absi(b.x - a.x)
	var dy := -absi(b.y - a.y)
	var sx := 1 if a.x < b.x else -1
	var sy := 1 if a.y < b.y else -1
	var err := dx + dy
	var p := a
	while true:
		out.append(p)
		if p == b:
			return out
		var e2 := 2 * err
		if e2 >= dy:
			err += dy
			p.x += sx
		if e2 <= dx:
			err += dx
			p.y += sy
	return out


