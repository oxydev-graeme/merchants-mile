class_name SeaLanes
extends RefCounted
## Sea lanes: the routes ships sail between ports. Built at world generation (SeaGen) as a pure
## function of the seed, never saved: A* over the macro grid's sea chunks between the pier tips
## of every town with a harbour quarter (jetties too, so a village that grows into a port just
## switches its lanes on). Deep ocean costs more, so lanes hug the coast. A sparse graph like the
## roads: shortest links first until every port is joined (Kruskal), a few extra links for loops,
## and every island gets a lane to a mainland port that sells passage from day one.
##
## A lane: {"a", "b" (town ids), "cells" (chunks), "points" (Vector2 tiles: pier tip, sea chunk
## centres, pier tip), "length" (tiles), "open" (share of the lane far out at sea),
## "coastal" (bool: small ships may sail it)}. WorldModel.lanes, WorldModel.lanes_of.
## Tuning in config "sea".

static var _routes: Dictionary = {}  ## "a>b>coastal" -> route (see route())


static func reset() -> void:
	_routes.clear()


static func _is_sea_chunk(w: WorldModel, c: Vector2i) -> bool:
	var b := w.macro_biome(c)
	return not w.biome_walkable(b) and w.biome_id(b).contains("ocean")


## Chunks from the nearest land chunk, by 4-way steps (0 on land). Used for "open water".
static func land_distance(w: WorldModel) -> PackedInt32Array:
	var n := w.size_chunks
	var dist := PackedInt32Array()
	dist.resize(n * n)
	dist.fill(-1)
	var queue: Array[Vector2i] = []
	for cy in n:
		for cx in n:
			if not _is_sea_chunk(w, Vector2i(cx, cy)):
				dist[cy * n + cx] = 0
				queue.append(Vector2i(cx, cy))
	var head := 0
	while head < queue.size():
		var c: Vector2i = queue[head]
		head += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = c + d
			if q.x < 0 or q.y < 0 or q.x >= n or q.y >= n or dist[q.y * n + q.x] >= 0:
				continue
			dist[q.y * n + q.x] = dist[c.y * n + c.x] + 1
			queue.append(q)
	return dist


## The sea chunk a port's ships leave from: the pier tip's chunk if it's sea, else the nearest
## sea chunk to it. Vector2i.MAX if none.
static func port_chunk(w: WorldModel, t: Dictionary) -> Vector2i:
	var h: Dictionary = t.get("harbour", {})
	if h.is_empty():
		return Vector2i.MAX
	var tip: Vector2i = h.tip
	var c := w.chunk_of_tile(tip)
	var r := Content.cfg_i("sea.port_search_chunks", 3)
	var best := Vector2i.MAX
	var best_d := INF
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var q := c + Vector2i(dx, dy)
			if not _is_sea_chunk(w, q):
				continue
			var d := Vector2(q).distance_to(Vector2(c))
			if d < best_d:
				best_d = d
				best = q
	return best


static func build(w: WorldModel) -> void:
	reset()
	w.lanes = []
	w.lanes_of = {}
	var ports: Array = w.towns.filter(func(t): return not (t.get("harbour", {}) as Dictionary).is_empty())
	var n := w.size_chunks
	var astar := AStarGrid2D.new()
	astar.region = Rect2i(0, 0, n, n)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.update()
	var deep := Content.cfg_f("sea.deep_cost", 1.6)
	for cy in n:
		for cx in n:
			var c := Vector2i(cx, cy)
			if _is_sea_chunk(w, c):
				astar.set_point_weight_scale(c, deep if w.biome_id(w.macro_biome(c)) == "deep_ocean" else 1.0)
			else:
				astar.set_point_solid(c, true)
	var chunk := {}
	for t in ports:
		var pc := port_chunk(w, t)
		if pc != Vector2i.MAX:
			chunk[t.id] = pc
	ports = ports.filter(func(t): return chunk.has(t.id))
	var dist := land_distance(w)
	var link := Content.cfg_f("sea.lane_link_chunks", 70.0)
	var pairs: Array = []
	for i in ports.size():
		for j in range(i + 1, ports.size()):
			var d := Vector2(chunk[ports[i].id]).distance_to(Vector2(chunk[ports[j].id]))
			if d <= link:
				pairs.append([d, i, j])
	pairs.sort_custom(func(a, b): return a[0] < b[0])
	var parent: Array = range(ports.size())
	var find := func(x: int) -> int:
		while parent[x] != x:
			parent[x] = parent[parent[x]]
			x = parent[x]
		return x
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([w.world_seed, "lanes"])
	var extra := Content.cfg_f("sea.extra_lane_chance", 0.35)
	var linked := {}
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
			if pass_no == 1 and (rng.randf() > extra or p[0] > link * 0.6):
				continue
			if _add(w, astar, dist, ports[i], ports[j], chunk):
				linked[key] = true
				parent[ri] = rj
	# Every island needs passage from day one: a lane to the nearest mainland port that sells it.
	for i in ports.size():
		var isle: Dictionary = ports[i]
		if not isle.get("island", false):
			continue
		var has_direct := false
		for li in w.lanes_of.get(isle.id, []):
			var other: Dictionary = w.town_by_id[other_end(w.lanes[li], str(isle.id))]
			has_direct = has_direct or (not other.get("island", false) and _day_one_harbour(other))
		if has_direct:
			continue
		var mainland: Array = ports.filter(func(t): return not t.get("island", false) and _day_one_harbour(t))
		mainland.sort_custom(func(a, b): return Vector2(chunk[a.id]).distance_to(Vector2(chunk[isle.id])) < Vector2(chunk[b.id]).distance_to(Vector2(chunk[isle.id])))
		for m in mainland.slice(0, 2):  # the nearest; never round half the world for it
			if Vector2(chunk[m.id]).distance_to(Vector2(chunk[isle.id])) > Content.cfg_f("sea.lane_link_chunks", 70.0) * 1.3:
				break
			if _add(w, astar, dist, isle, m, chunk):
				break


static func _day_one_harbour(t: Dictionary) -> bool:
	return Harbour.level_for(t, TownLayout.start_band(t)).harbour


static func _add(w: WorldModel, astar: AStarGrid2D, dist: PackedInt32Array, a: Dictionary, b: Dictionary, chunk: Dictionary) -> bool:
	if a.id == b.id or lane_between(w, str(a.id), str(b.id)) >= 0:
		return false
	var path: Array[Vector2i] = astar.get_id_path(chunk[a.id], chunk[b.id])
	if path.is_empty():
		return false
	var cs := w.chunk_size
	var pts: Array = [Vector2(a.harbour.tip)]
	for c in path:
		pts.append(Vector2(c.x * cs + cs / 2.0, c.y * cs + cs / 2.0))
	pts.append(Vector2(b.harbour.tip))
	var length := 0.0
	for k in pts.size() - 1:
		length += (pts[k] as Vector2).distance_to(pts[k + 1])
	var open_at := Content.cfg_i("sea.open_water_chunks", 3)
	var open := 0
	for c in path:
		if dist[c.y * w.size_chunks + c.x] >= open_at:
			open += 1
	if length > Content.cfg_f("sea.lane_max_tiles", 2600.0) * (1.5 if a.get("island", false) or b.get("island", false) else 1.0):
		return false  # round half the continent: that's what the road is for
	var share := float(open) / maxf(1.0, path.size())
	var lane := {"a": str(a.id), "b": str(b.id), "cells": path, "points": pts, "length": length,
		"open": share, "coastal": share <= Content.cfg_f("sea.coastal_lane_max_open", 0.25)}
	var idx := w.lanes.size()
	w.lanes.append(lane)
	w.lanes_of[a.id] = w.lanes_of.get(a.id, []) + [idx]
	w.lanes_of[b.id] = w.lanes_of.get(b.id, []) + [idx]
	return true


## Index of the lane joining two ports directly, or -1.
static func lane_between(w: WorldModel, a: String, b: String) -> int:
	for li in w.lanes_of.get(a, []):
		if other_end(w.lanes[li], a) == b:
			return li
	return -1


static func other_end(lane: Dictionary, town_id: String) -> String:
	return str(lane.b) if str(lane.a) == town_id else str(lane.a)


## The lane's points from `from` to the other end.
static func points_from(lane: Dictionary, from: String) -> Array:
	var pts: Array = lane.points.duplicate()
	if str(lane.a) != from:
		pts.reverse()
	return pts


## Ports joined to `town_id` by a lane: [{"to", "lane" (index)}].
static func neighbours(w: WorldModel, town_id: String) -> Array:
	var out: Array = []
	for li in w.lanes_of.get(town_id, []):
		out.append({"to": other_end(w.lanes[li], town_id), "lane": li})
	return out


## The shortest way by sea from a to b over lanes a ship may sail (coastal lanes only for small
## ships): {"towns" (ports passed, a..b), "lanes" (indexes), "points" (Vector2 tiles), "length"},
## or {} if there's none.
static func route(a: String, b: String, coastal_only: bool = false) -> Dictionary:
	var key := "%s>%s>%s" % [a, b, coastal_only]
	if _routes.has(key):
		return _routes[key]
	var w := GameState.world
	var dist := {a: 0.0}
	var prev := {}
	var open: Array = [a]
	var done := {}
	while not open.is_empty():
		open.sort_custom(func(x, y): return float(dist[x]) < float(dist[y]))
		var u: String = open.pop_front()
		if u == b:
			break
		if done.has(u):
			continue
		done[u] = true
		for li in w.lanes_of.get(u, []):
			var lane: Dictionary = w.lanes[li]
			if coastal_only and not lane.coastal:
				continue
			var v := other_end(lane, u)
			var d := float(dist[u]) + float(lane.length)
			if not dist.has(v) or d < float(dist[v]):
				dist[v] = d
				prev[v] = [u, li]
				open.append(v)
	if a == b or not dist.has(b):
		_routes[key] = {}
		return {}
	var towns: Array = [b]
	var lanes: Array = []
	var pts: Array = []
	var at := b
	while at != a:
		var pv: Array = prev[at]
		lanes.push_front(int(pv[1]))
		var seg := points_from(w.lanes[int(pv[1])], str(pv[0]))
		pts = seg + pts.slice(1) if not pts.is_empty() else seg
		at = str(pv[0])
		towns.push_front(at)
	var out := {"towns": towns, "lanes": lanes, "points": pts, "length": float(dist[b])}
	_routes[key] = out
	return out


## A point `along` tiles down a polyline of Vector2 tiles.
static func along(pts: Array, d: float) -> Vector2:
	if pts.is_empty():
		return Vector2.ZERO
	var left := d
	for k in pts.size() - 1:
		var a: Vector2 = pts[k]
		var b: Vector2 = pts[k + 1]
		var seg := a.distance_to(b)
		if left <= seg:
			return a.lerp(b, left / maxf(0.001, seg))
		left -= seg
	return pts[-1]
