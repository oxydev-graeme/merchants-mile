class_name SeaGen
extends RefCounted
## The last stage of world generation: the sea. Runs after Sites.place, and everything in it
## comes from its own RNG, so the towns, roads, rivers and sites of existing worlds stay where
## they were. In order:
##   1. islands: 3 to 6 swells of land raised out of open sea (WorldModel.isles), each with an
##      island port (`isle_N`) reachable only by ship
##   2. harbour towns: 1 to 3 extra coastal towns (`harb_N`) on the mainland, joined to the
##      nearest town by a new road, so passage and a shipyard exist from day one
##   3. harbour quarters for every coastal town (Harbour.lay_out)
##   4. sea lanes (SeaLanes.build)
##   5. sea sites: a wreck on every island's beach, and 1 to 2 pirate coves (havens)
## Tuning in config "sea".


static func add(w: WorldModel, bands: Dictionary = {}) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([w.world_seed, "sea"])
	var new_towns: Array = []
	new_towns.append_array(_islands(w, rng))
	new_towns.append_array(_harbour_towns(w, rng, bands))
	for t in new_towns:
		_lay_town(w, t, bands)
	for t in w.towns:
		Harbour.lay_out(w, t)
	SeaLanes.build(w)
	_sea_sites(w, rng)
	w.clear_prop_cache()


static func _lay_town(w: WorldModel, t: Dictionary, bands: Dictionary) -> void:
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
	t["layout"] = TownLayout.build(w, t, WorldGen._town_rng(w, t), int(bands.get(t.id, -1)))
	t["radius"] = float(t.layout.radius)


static func _used_names(w: WorldModel) -> Dictionary:
	var used := {}
	for t in w.towns:
		used[str(t.name)] = true
	return used


static func _pick_type(w: WorldModel, biome: String, flag: String, rng: RandomNumberGenerator) -> String:
	var ids: Array = []
	var weights: Array = []
	var total := 0.0
	for tt in Content.all("town_types"):
		if not tt.get(flag, false):
			continue
		var wgt := float(tt.get("biome_weights", {}).get(biome, 0.5))
		ids.append(str(tt.id))
		weights.append(wgt)
		total += wgt
	if ids.is_empty():
		return ""
	var r := rng.randf() * total
	for i in ids.size():
		r -= float(weights[i])
		if r <= 0.0:
			return ids[i]
	return ids[-1]


# --- 1. Islands -----------------------------------------------------------------

## Raise islands out of open sea and give each a port. Returns the new towns.
static func _islands(w: WorldModel, rng: RandomNumberGenerator) -> Array:
	var n := w.size_chunks
	var cs := w.chunk_size
	var dist := SeaLanes.land_distance(w)
	var want_r: Array = Content.cfg("sea.islands", [3, 6])
	var want := rng.randi_range(int(want_r[0]), int(want_r[1]))
	var rad_r: Array = Content.cfg("sea.island_radius_chunks", [3, 5])
	var gap := Content.cfg_i("sea.island_gap_chunks", 3)
	var off: Array = Content.cfg("sea.island_offshore_chunks", [4, 34])
	var used := _used_names(w)
	var out: Array = []
	var centres: Array[Vector2i] = []
	for attempt in 400:
		if out.size() >= want:
			break
		var rad := rng.randi_range(int(rad_r[0]), int(rad_r[1]))
		var m := rad + gap + 2
		var c := Vector2i(rng.randi_range(m, n - 1 - m), rng.randi_range(m, n - 1 - m))
		var d0 := dist[c.y * n + c.x]
		if d0 < int(off[0]) + rad or d0 > int(off[1]) + rad:
			continue
		var clear := true  # open sea all round, and well apart from other islands
		for dy in range(-(rad + gap), rad + gap + 1):
			for dx in range(-(rad + gap), rad + gap + 1):
				if clear and dist[(c.y + dy) * n + c.x + dx] < 1:
					clear = false
		for o in centres:
			clear = clear and Vector2(o).distance_to(Vector2(c)) > rad * 2 + gap * 2 + 4
		if not clear:
			continue
		var cx := c.x * cs + cs / 2
		var cy := c.y * cs + cs / 2
		var r_t := float(rad * cs)
		var bump := [cx, cy, r_t * r_t, 0.24]
		w.isles.append(bump)
		_remacro(w, c, rad + 1)
		var land := _flood(w, c, rad + 1)
		var town := _island_town(w, land, rng, used)
		if land.size() < 6 or town.is_empty():
			w.isles.erase(bump)
			_remacro(w, c, rad + 1)
			continue
		town["id"] = "isle_%d" % out.size()
		centres.append(c)
		w.add_town(town)
		out.append(town)
	return out


static func _remacro(w: WorldModel, c: Vector2i, r: int) -> void:
	var half := w.chunk_size / 2
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var q := c + Vector2i(dx, dy)
			if q.x >= 0 and q.y >= 0 and q.x < w.size_chunks and q.y < w.size_chunks:
				w.macro[q.y * w.size_chunks + q.x] = w.biome_at(q.x * w.chunk_size + half, q.y * w.chunk_size + half)


## Walkable chunks within r of c, joined to c's... any walkable chunk in the box (an island is small).
static func _flood(w: WorldModel, c: Vector2i, r: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var q := c + Vector2i(dx, dy)
			if w.biome_walkable(w.macro_biome(q)):
				out.append(q)
	return out


## A port on the island's shore, facing the open sea. {} if there's no good spot.
static func _island_town(w: WorldModel, land: Array[Vector2i], rng: RandomNumberGenerator, used: Dictionary) -> Dictionary:
	var shore: Array[Vector2i] = []
	for c in land:
		var by_sea := false
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			by_sea = by_sea or not w.biome_walkable(w.macro_biome(c + d))
		var inner := 0
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if w.biome_walkable(w.macro_biome(c + d)):
				inner += 1
		if by_sea and inner >= 2:
			shore.append(c)
	if shore.is_empty():
		return {}
	var c: Vector2i = shore[rng.randi() % shore.size()]
	var cs := w.chunk_size
	var tile := Vector2i(c.x * cs + cs / 2, c.y * cs + cs / 2)
	if not w.tile_walkable(w.base_tile_at(tile.x, tile.y)):
		# Nudge onto dry land within the chunk.
		var found := false
		for k in 64:
			var p := tile + Vector2i(rng.randi_range(-6, 6), rng.randi_range(-6, 6))
			if w.tile_walkable(w.base_tile_at(p.x, p.y)):
				tile = p
				found = true
				break
		if not found:
			return {}
	var biome := w.biome_id(w.macro_biome(c))
	var type_id := _pick_type(w, biome, "island", rng)
	if type_id == "":
		return {}
	return {"name": WorldGen._make_name(rng, used), "type": type_id, "tile": tile, "chunk": c,
		"biome": biome, "coastal": true, "island": true}


# --- 2. Harbour towns ----------------------------------------------------------------

## Harbour towns: first one on the mainland coast nearest each island that has no port selling
## passage within reach (so every island is served from day one), then a few more at random.
static func _harbour_towns(w: WorldModel, rng: RandomNumberGenerator, _bands: Dictionary) -> Array:
	var n := w.size_chunks
	var want_r: Array = Content.cfg("sea.harbour_towns", [1, 3])
	var want := rng.randi_range(int(want_r[0]), int(want_r[1]))
	var ctx := {"main": _main_land(w), "outer": outer_sea(w), "used": _used_names(w), "astar": _road_astar(w), "out": []}
	var reach := Content.cfg_f("sea.island_port_reach_chunks", 40.0)
	for isle in w.towns.filter(func(t): return t.get("island", false)):
		var served := false
		for t in w.towns:
			served = served or (_day_one_port(w, t, ctx.outer) and Vector2(t.chunk).distance_to(Vector2(isle.chunk)) <= reach)
		if served:
			continue
		var best := Vector2i.MAX
		for attempt in 500:
			var c: Vector2i = isle.chunk + Vector2i(rng.randi_range(-int(reach), int(reach)), rng.randi_range(-int(reach), int(reach)))
			if c.x < 4 or c.y < 4 or c.x > n - 5 or c.y > n - 5 or Vector2(c).distance_to(Vector2(isle.chunk)) > reach:
				continue
			if _spot(w, c, 7.0, ctx) != Vector2i.MAX and (best == Vector2i.MAX or Vector2(c).distance_to(Vector2(isle.chunk)) < Vector2(best).distance_to(Vector2(isle.chunk))):
				best = c
		if best != Vector2i.MAX:
			_found(w, best, rng, ctx)
	for spacing in [Content.cfg_f("sea.harbour_town_spacing_chunks", 10.0), 7.0]:
		for attempt in 600:
			if (ctx.out as Array).size() >= want or (spacing < 10.0 and not (ctx.out as Array).is_empty()):
				break
			var c := Vector2i(rng.randi_range(4, n - 5), rng.randi_range(4, n - 5))
			if _spot(w, c, spacing, ctx) != Vector2i.MAX:
				_found(w, c, rng, ctx)
	return ctx.out


## A port that sells passage from day one, on the open sea (not a lake).
static func _day_one_port(w: WorldModel, t: Dictionary, outer: Dictionary) -> bool:
	if t.get("island", false) or not t.get("coastal", false):
		return false
	var tt := Content.get_entry("town_types", str(t.type))
	if not (tt.get("harbour", false) or (int(tt.get("size", 1)) >= 2 and str(t.type) != "fishing_port")):
		return false
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			if outer.has((t.chunk as Vector2i) + Vector2i(dx, dy)):
				return true
	return false


## The town tile for a harbour town in chunk c, or MAX if it won't do there.
static func _spot(w: WorldModel, c: Vector2i, spacing: float, ctx: Dictionary) -> Vector2i:
	var cs := w.chunk_size
	if not ctx.main.has(c) or WorldGen._near_river(w, c, 1) or not WorldGen._is_coastal(w, c, 2):
		return Vector2i.MAX
	var on_open_sea := false  # not a lake: the sea here reaches the world's edge
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var q := c + Vector2i(dx, dy)
			if absi(dx) <= 1 and absi(dy) <= 1 and not w.biome_walkable(w.macro_biome(q)):
				return Vector2i.MAX  # a chunk back from the shore, so the town's lots stay on dry land
			on_open_sea = on_open_sea or ctx.outer.has(q)
	if not on_open_sea:
		return Vector2i.MAX
	for t in w.towns:
		if Vector2(t.chunk).distance_to(Vector2(c)) < spacing:
			return Vector2i.MAX
	var tile := Vector2i(c.x * cs + cs / 2, c.y * cs + cs / 2)
	for s in w.sites:
		if Vector2(s.tile).distance_to(Vector2(tile)) <= 50.0:
			return Vector2i.MAX
	if not w.tile_walkable(w.base_tile_at(tile.x, tile.y)) or w.is_override(tile):
		return Vector2i.MAX
	var rr := Content.cfg_i("towns.plaza_radius_base", 4) + 2 + Content.cfg_i("towns.street_base", 8) + Content.cfg_i("towns.street_per_size", 5) * 4 + 6
	for dy in range(-rr, rr + 1, 2):  # a road running through would be cut by the town's streets
		for dx in range(-rr, rr + 1, 2):
			if w.is_override(tile + Vector2i(dx, dy)):
				return Vector2i.MAX
	return tile


## Found a harbour town in chunk c (already checked by _spot) and join it to the nearest town.
static func _found(w: WorldModel, c: Vector2i, rng: RandomNumberGenerator, ctx: Dictionary) -> void:
	var near: Dictionary = {}
	for t in w.towns:
		if t.get("island", false) or str(t.id).begins_with("harb_"):
			continue
		if near.is_empty() or Vector2(t.chunk).distance_to(Vector2(c)) < Vector2(near.chunk).distance_to(Vector2(c)):
			near = t
	if near.is_empty():
		return
	var path: Array[Vector2i] = (ctx.astar as AStarGrid2D).get_id_path(c, near.chunk)
	if path.is_empty():
		return
	var biome := w.biome_id(w.macro_biome(c))
	var out: Array = ctx.out
	var type_id := _pick_type(w, biome, "harbour", rng)
	if type_id == "":
		return
	var town := {"id": "harb_%d" % out.size(), "name": WorldGen._make_name(rng, ctx.used), "type": type_id,
		"tile": _spot(w, c, 0.0, ctx), "chunk": c, "biome": biome, "coastal": true}
	w.add_town(town)
	out.append(town)
	var road := {"a": town.id, "b": near.id, "cells": path}
	w.roads.append(road)
	WorldGen._lay_one_road(w, road)
	_rejoin(w, near)


## Sea chunks joined to the edge of the world (the open sea, not an inland lake).
static func outer_sea(w: WorldModel) -> Dictionary:
	var start := Vector2i.ZERO
	var seen := {start: true}
	var stack: Array[Vector2i] = [start]
	while not stack.is_empty():
		var c: Vector2i = stack.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = c + d
			if q.x < 0 or q.y < 0 or q.x >= w.size_chunks or q.y >= w.size_chunks or seen.has(q):
				continue
			if SeaLanes._is_sea_chunk(w, q):
				seen[q] = true
				stack.append(q)
	return seen


## The chunks joined to the starting town by land.
static func _main_land(w: WorldModel) -> Dictionary:
	var start: Vector2i = w.towns[0].chunk
	var seen := {start: true}
	var stack: Array[Vector2i] = [start]
	while not stack.is_empty():
		var c: Vector2i = stack.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = c + d
			if not seen.has(q) and w.biome_walkable(w.macro_biome(q)):
				seen[q] = true
				stack.append(q)
	return seen


static func _road_astar(w: WorldModel) -> AStarGrid2D:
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
				var river := Content.cfg_f("world.road_river_cost", 4.0) if w.river_chunks.has(c) else 0.0
				astar.set_point_weight_scale(c, w.biome_road_cost(b) + river)
			else:
				astar.set_point_solid(c, true)
	return astar


## A new road reaches an existing town: lay that town out again so the road joins its streets.
static func _rejoin(w: WorldModel, t: Dictionary) -> void:
	var pre: Dictionary = t.get("pre_layout", {})
	var road := Content.index_of("tiles", "road")
	var r := TownLayout.clear_radius(t)
	var center: Vector2i = t.tile
	for dy in range(-r - 1, r + 2):
		for dx in range(-r - 1, r + 2):
			var p := center + Vector2i(dx, dy)
			if not pre.has(p) and w.is_override(p) and w.tile_at(p.x, p.y) == road:
				pre[p] = road
	WorldGen.relayout_town(w, t, int(t.get("layout", {}).get("size", -1)))


# --- 5. Sea sites ------------------------------------------------------------------

static func _sea_sites(w: WorldModel, rng: RandomNumberGenerator) -> void:
	var n_wreck := 0
	for t in w.towns:
		if not t.get("island", false):
			continue
		var spot := _beach_spot(w, t.chunk, 5, rng, 8.0)
		if spot != Vector2i.MAX:
			_add_site(w, "isle_wreck_%d" % n_wreck, "shipwreck", spot)
			n_wreck += 1
	var hv: Array = Content.cfg("sea.haven_count", [1, 2])
	var want := rng.randi_range(int(hv[0]), int(hv[1]))
	var start := Vector2(w.towns[0].tile)
	var made := 0
	for attempt in 300:
		if made >= want or w.lanes.is_empty():
			break
		var lane: Dictionary = w.lanes[rng.randi() % w.lanes.size()]
		var cells: Array = lane.cells
		var c: Vector2i = cells[rng.randi() % cells.size()]
		var spot := _beach_spot(w, c, 4, rng, 60.0)
		if spot == Vector2i.MAX or Vector2(spot).distance_to(start) < 450.0:
			continue
		var far := true
		for s in w.sites:
			far = far and not (str(s.type) == "pirate_cove" and Vector2(s.tile).distance_to(Vector2(spot)) < 600.0)
		if not far:
			continue
		_add_site(w, "cove_%d" % made, "pirate_cove", spot)
		made += 1


## A dry tile beside the sea within r chunks of c, clear of towns and other sites, or MAX.
static func _beach_spot(w: WorldModel, c: Vector2i, r: int, rng: RandomNumberGenerator, town_gap: float) -> Vector2i:
	var cs := w.chunk_size
	for k in 120:
		var q := c + Vector2i(rng.randi_range(-r, r), rng.randi_range(-r, r))
		var t := Vector2i(q.x * cs + rng.randi_range(1, cs - 2), q.y * cs + rng.randi_range(1, cs - 2))
		if not w.in_bounds(t.x, t.y) or w.is_override(t) or not w.tile_walkable(w.base_tile_at(t.x, t.y)):
			continue
		var by_sea := false
		for d in [Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, 3), Vector2i(0, -3)]:
			by_sea = by_sea or Harbour.is_sea(w, t + d)
		if not by_sea or not Sites._clear_ground(w, t, 1):
			continue
		var ok := true
		for town in w.towns:
			ok = ok and Vector2(town.tile).distance_to(Vector2(t)) > float(town.get("layout", {}).get("max_radius", 20.0)) + town_gap
		for s in w.sites:
			ok = ok and Vector2(s.tile).distance_to(Vector2(t)) > 40.0
		if ok:
			return t
	return Vector2i.MAX


static func _add_site(w: WorldModel, id: String, type: String, tile: Vector2i) -> void:
	var site := {"id": id, "type": type, "tile": tile}
	w.sites.append(site)
	w.site_by_id[id] = site
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var p := tile + Vector2i(dx, dy)
			if w.tile_walkable(w.base_tile_at(p.x, p.y)):
				w.set_override(p, w.base_tile_at(p.x, p.y))
