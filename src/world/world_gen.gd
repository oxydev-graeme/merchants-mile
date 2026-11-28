class_name WorldGen
extends RefCounted
## Builds a WorldModel from a seed, in stages:
##   1. macro layer: biome per chunk (used by the map, towns and roads)
##   2. towns: spaced out on land, type chosen from data/town_types.json by biome
##   3. roads: A* over the macro grid; Kruskal-style so every kept town is connected,
##      plus a few extra links for loops; towns that can't be reached are dropped
##   4. rasterise: roads, bridges and town plazas written into WorldModel.overrides
## If a seed gives too few towns, the next seed is tried (the model records the seed used).
## New world features (dungeons, ruins, landmarks) belong here as another stage.

const MAX_ATTEMPTS := 10


static func generate(seed_value: int) -> WorldModel:
	var w: WorldModel = null
	var min_towns := Content.cfg_i("world.min_towns", 6)
	for attempt in MAX_ATTEMPTS:
		w = WorldModel.new(seed_value + attempt * 7919)
		var rng := RandomNumberGenerator.new()
		rng.seed = w.world_seed
		_build_macro(w)
		_place_towns(w, rng)
		_build_roads(w, rng)
		if w.towns.size() >= min_towns:
			break
		push_warning("WorldGen: seed %d gave only %d towns, retrying" % [w.world_seed, w.towns.size()])
	_rasterize(w)
	return w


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
		if not w.biome_walkable(b):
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
				astar.set_point_weight_scale(c, w.biome_road_cost(b))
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


# --- Rasterise roads and plazas into tile overrides ----------------------------

static func _rasterize(w: WorldModel) -> void:
	var cs := w.chunk_size
	var road := Content.index_of("tiles", "road")
	var bridge := Content.index_of("tiles", "bridge")
	var plaza := Content.index_of("tiles", "town_floor")
	for r in w.roads:
		var cells: Array = r.cells
		var pts: Array = [w.town_by_id[r.a].tile]
		for i in range(1, cells.size() - 1):
			var c: Vector2i = cells[i]
			var jx := int((WorldModel.hash2(c.x, c.y, w.world_seed + 77) - 0.5) * 8.0)
			var jy := int((WorldModel.hash2(c.x, c.y, w.world_seed + 78) - 0.5) * 8.0)
			pts.append(Vector2i(c.x * cs + cs / 2 + jx, c.y * cs + cs / 2 + jy))
		pts.append(w.town_by_id[r.b].tile)
		r["points"] = pts
		for i in pts.size() - 1:
			_line(w, pts[i], pts[i + 1], road, bridge)
	var radius := Content.cfg_i("world.plaza_radius", 5)
	for t in w.towns:
		var center: Vector2i = t.tile
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				if dx * dx + dy * dy <= radius * radius + 1:
					w.set_override(center + Vector2i(dx, dy), plaza)


static func _line(w: WorldModel, a: Vector2i, b: Vector2i, road: int, bridge: int) -> void:
	var dx := absi(b.x - a.x)
	var dy := -absi(b.y - a.y)
	var sx := 1 if a.x < b.x else -1
	var sy := 1 if a.y < b.y else -1
	var err := dx + dy
	var p := a
	while true:
		for o in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1)]:
			var q: Vector2i = p + o
			var under := w.base_tile_at(q.x, q.y)
			w.set_override(q, road if w.tile_walkable(under) else bridge)
		if p == b:
			break
		var e2 := 2 * err
		if e2 >= dy:
			err += dy
			p.x += sx
		if e2 <= dx:
			err += dx
			p.y += sy
