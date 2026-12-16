class_name TownLayout
extends RefCounted
## Lays out a town: a cobbled square, 2 to 4 streets running out from it (along the roads
## that arrive where possible), buildings on lots down both sides, clutter by the doors, lamps
## spaced along the streets, and the walk points villagers wander between. Pure data and
## deterministic from the seed: WorldGen stores it as town.layout and writes the ground into
## WorldModel.overrides; TownNode turns it into sprites. All positions are local px from the
## town centre (the middle of the square); building positions are bottom-centre anchors.
##
## Size comes from town_types.json "size" (1 village .. 3 city): the town's starting band. Towns
## grow and decline between that and `max_band` (see Prosperity). The whole town is always laid
## out at its largest size and only the first buildings (nearest the square) are shown for the
## current band, so growing only ever adds lots further out: nothing built moves. Streets are
## paved as far as the shown houses reach; past that a road arm is plain road.
## Tuning lives in config "towns" and "growth".

const DIRS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
## Buildings every town has, one per service (TownNode.SERVICES), placed first so they get the
## lots round the square. A town without a stable shows its stable lot as a house.
const SERVICE_BUILDINGS: Array[String] = ["inn", "tavern", "smithy", "trading_house", "workshop_hall", "stable"]
const STREET_HALF := 1  ## street is 2 * STREET_HALF + 1 tiles wide


## The town type's size: the band a town starts at and never declines below.
static func start_band(town: Dictionary) -> int:
	return int(Content.get_entry("town_types", str(town.type)).get("size", 2))


## The largest band this town can grow to.
static func max_band(town: Dictionary) -> int:
	return mini(start_band(town) + Content.cfg_i("growth.bands_up", 2), Content.cfg_i("growth.top_band", 4))


## Radius (tiles) of the ground a town clears and lays out, at its largest.
static func clear_radius(town: Dictionary) -> int:
	var plaza_r := Content.cfg_i("towns.plaza_radius_base", 4) + start_band(town)
	return plaza_r + Content.cfg_i("towns.street_base", 8) + Content.cfg_i("towns.street_per_size", 5) * max_band(town) + 3


## How many buildings (the service buildings included) a town of this band shows.
static func buildings_for(band: int) -> int:
	return SERVICE_BUILDINGS.size() + Content.cfg_i("towns.buildings_base", 4) + Content.cfg_i("towns.buildings_per_size", 4) * band


static func build(w: WorldModel, town: Dictionary, rng: RandomNumberGenerator, band: int = -1) -> Dictionary:
	var ts := w.tile_size
	var size := start_band(town)
	var top := max_band(town)
	band = size if band < 0 else clampi(band, size, top)
	var center: Vector2i = town.tile
	var plaza_r := Content.cfg_i("towns.plaza_radius_base", 4) + size
	var arm_len := Content.cfg_i("towns.street_base", 8) + Content.cfg_i("towns.street_per_size", 5) * top
	var out := {"size": band, "start_band": size, "max_band": top, "plaza_radius": plaza_r, "buildings": [], "lamps": [], "arms": [], "radius": 0.0}
	var occupied: Array[Rect2] = []  # local px rects already used (buildings, streets, square)

	# The square.
	var plaza := Content.index_of("tiles", "town_floor")
	var street := Content.index_of("tiles", "street")
	var road := Content.index_of("tiles", "road")
	var clear_r := clear_radius(town)
	_clear_area(w, center, clear_r, town)
	w.clear_prop_cache()  # props rolled before the clearing would still block lots
	for dy in range(-plaza_r, plaza_r + 1):
		for dx in range(-plaza_r, plaza_r + 1):
			if dx * dx + dy * dy <= plaza_r * plaza_r + 1:
				_pave(w, center + Vector2i(dx, dy), plaza, true)
	# (The square itself needs no rect: lots refuse town_floor tiles.)

	# Streets: where the roads come in first, then random others, up to 1 + max band arms. Laid
	# out at full length here; paved below only as far as the shown houses reach.
	var road_dirs := _road_dirs(w, town)
	var dirs: Array[Vector2i] = []
	for d in road_dirs:
		if not dirs.has(d):
			dirs.append(d)
	var spare := DIRS.duplicate()
	_shuffle(spare, rng)
	for d in spare:
		if dirs.size() >= mini(4, 1 + top):
			break
		if not dirs.has(d):
			dirs.append(d)
	var arms: Array = []  # every arm at full length
	for d in dirs:
		var length := 0
		for k in range(plaza_r, plaza_r + arm_len + 1):
			if not _buildable(w, center + d * k, true):
				break
			length = k
		if length <= plaza_r + 2:
			continue
		var a0 := Vector2(d) * (plaza_r + 1) * ts
		var a1 := Vector2(d) * length * ts
		arms.append({"dir": d, "from": a0, "to": a1, "length": length, "road": road_dirs.has(d), "reach": 0})
		var half := (STREET_HALF + 0.5) * ts
		occupied.append(Rect2(a0, Vector2.ZERO).expand(a1).grow(half))

	# Roads were cleared inside the town; join each one back on at the far end of the nearest
	# street (or the edge of the square) so they lead into the streets, not alongside them.
	_rejoin_roads(w, town, arms, plaza_r, clear_r)

	# Square furniture (fixed spots, as before), then lots round the square and along the streets.
	var stall_at := Vector2(0, -14)
	_place(out, occupied, "market_stall", stall_at, w, center, true)
	_place(out, occupied, "notice_board", Vector2(30, -10), w, center, true)
	_place(out, occupied, "well", Vector2(0, plaza_r * ts * 0.55), w, center, true)
	var queue: Array[String] = SERVICE_BUILDINGS.duplicate()
	var homes: Array = Content.cfg("towns.houses", ["house", "house_b", "house_c"])
	for i in buildings_for(top) - SERVICE_BUILDINGS.size():
		queue.append(str(homes[rng.randi() % homes.size()]))
	var clutter: Array = Content.get_entry("town_types", str(town.type)).get("clutter", ["barrel", "crates", "planter", "bench"])
	# Reserve the same side streets at every growth band. Each pair encloses
	# a block between two approach roads, leaving the central square intact.
	var lanes := _side_streets(w, town, arms, occupied, plaza_r, street)
	var lots := _ring_lots(plaza_r, ts) + _lots(arms + lanes, ts)
	var doors: Array[Rect2] = []  # the ground in front of each service building's door
	var shown := buildings_for(band)
	var keep: Array = out.buildings.duplicate()  # what this band shows
	var placed := 0
	for lot in lots:
		if queue.is_empty():
			break
		var id: String = queue[0]
		var at := _ring_anchor(lot, id, ts) if lot.has("ring") else _lot_anchor(lot, id, ts)
		if _place(out, occupied, id, at, w, center, false):
			queue.pop_front()
			if SERVICE_BUILDINGS.has(id):  # keep the ground in front of its door clear of clutter
				var dw := float(Visuals.sprite(id).get_width())
				doors.append(Rect2(at + Vector2(-dw / 2.0, -2.0), Vector2(dw, ts * 2.5)))
			var visible := placed < shown
			placed += 1
			var bw := float(Visuals.sprite(id).get_width())
			if visible:
				keep.append(out.buildings[-1])
				if lot.has("arm"):
					var arm: Dictionary = lot.arm
					arm.reach = maxi(int(arm.reach), plaza_r + 1 + ceili((float(lot.t) + bw) / ts) + 1)
			if rng.randf() < Content.cfg_f("towns.clutter_chance", 0.6) and not clutter.is_empty():
				var cid := str(clutter[rng.randi() % clutter.size()])
				var sgn := -1.0 if rng.randf() < 0.5 else 1.0
				var c_at := at + Vector2(sgn * (bw / 2.0 + 7.0), -1.0)
				if not _blocks_door(doors, cid, c_at) and _place(out, occupied, cid, c_at, w, center, false) and visible:
					keep.append(out.buildings[-1])
	out["all_buildings"] = placed
	out.buildings = keep

	# Pave the streets as far as the shown houses reach (a road arm always gets a short street),
	# and lay plain road down the rest of a road arm so it still meets the square.
	var min_street := plaza_r + Content.cfg_i("towns.min_street_tiles", 4)
	for arm in arms:
		var reach := mini(int(arm.length), int(arm.reach))
		if arm.road:
			reach = maxi(reach, mini(int(arm.length), min_street))
		var d: Vector2i = arm.dir
		var side := Vector2i(d.y, d.x)  # perpendicular
		for k in range(plaza_r, int(arm.length) + 1):
			var p := center + d * k
			if k <= reach:
				for o in range(-STREET_HALF, STREET_HALF + 1):
					_pave(w, p + side * o, street)
			elif arm.road:
				for o in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1)]:
					_pave(w, p + o, road)
		if reach > plaza_r + 2:
			out.arms.append({"dir": d, "from": arm.from, "to": Vector2(d) * reach * ts})

	for lane in lanes:
		out.arms.append(lane)
	out["lanes"] = lanes.size()

	# Lamps: two on the square, then along each street, spaced well apart so pools of light
	# don't merge and wash the screen out.
	var gap := Content.cfg_f("towns.lamp_spacing_tiles", 8.0) * ts
	out.lamps.append(Vector2(-(plaza_r - 1) * ts, 6))
	out.lamps.append(Vector2((plaza_r - 1) * ts, 6))
	var flip := 1.0
	for arm in out.arms:
		var a0: Vector2 = arm.from
		var a1: Vector2 = arm.to
		var d := Vector2(arm.dir)
		var side := Vector2(d.y, d.x)
		var along := gap * 0.75
		while along < a0.distance_to(a1):
			var lamp := a0 + d * along + side * flip * (STREET_HALF + 0.9) * ts + Vector2(0, 4)
			if not out.lamps.any(func(other): return lamp.distance_to(other) < gap * 0.5):
				out.lamps.append(lamp)
			flip = -flip
			along += gap

	# Walk points for villagers: the square's middle plus points down each street.
	var junctions := {}
	var walk: Array = [Vector2.ZERO, Vector2(-plaza_r * 0.5, plaza_r * 0.3) * ts, Vector2(plaza_r * 0.5, plaza_r * 0.3) * ts]
	for arm in out.arms:
		var a0: Vector2 = arm.from
		var a1: Vector2 = arm.to
		for f in [0.0, 0.5, 1.0]:
			if arm.has("side_street"):
				junctions[walk.size()] = a0
			walk.append(a0.lerp(a1, f))
	out["junctions"] = junctions
	out["walk"] = walk
	var reach := float(plaza_r)
	for arm in out.arms:
		reach = maxf(reach, (arm.to as Vector2).length() / ts)
	out.radius = reach + 2.0
	var full := maxf(float(plaza_r), reach)
	for arm in arms:
		full = maxf(full, float(arm.length))
	out["max_radius"] = full + 2.0  ## the safe zone at the largest band: nobody may build inside it
	out["occupied"] = occupied  ## every lot at the largest band (local px): the harbour keeps clear of them
	return out


## Where each road arriving at this town leaves it, as cardinal directions.
static func _road_dirs(w: WorldModel, town: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for r in w.roads:
		var pts: Array = r.get("points", [])
		if pts.size() < 2:
			continue
		var next: Vector2i
		if r.a == town.id:
			next = pts[1]
		elif r.b == town.id:
			next = pts[pts.size() - 2]
		else:
			continue
		var v := Vector2(next - (town.tile as Vector2i))
		out.append(Vector2i(int(signf(v.x)), 0) if absf(v.x) > absf(v.y) else Vector2i(0, int(signf(v.y))))
	return out


## True if clutter `id` at `at` would stand in front of a service building's door.
static func _blocks_door(doors: Array[Rect2], id: String, at: Vector2) -> bool:
	var tex := Visuals.sprite(id)
	var r := Rect2(at - Vector2(tex.get_width() / 2.0, tex.get_height()), tex.get_size())
	for d in doors:
		if d.intersects(r):
			return true
	return false


## Lots facing the square, round its edge (the inn and tavern go here first).
static func _ring_lots(plaza_r: int, ts: int) -> Array:
	var lots: Array = []
	for i in 16:
		var a := TAU * i / 16.0 - PI / 2.0
		lots.append({"ring": Vector2.from_angle(a) * (plaza_r + 0.8) * ts, "t": -1.0})
	# North side first: those buildings face the square with their doors.
	lots.sort_custom(func(x, y): return x.ring.y < y.ring.y)
	return lots


## Bottom-centre anchor for building `id` on a lot at the square's edge, standing outside it.
static func _ring_anchor(lot: Dictionary, id: String, ts: int) -> Vector2:
	var tex := Visuals.sprite(id)
	var p: Vector2 = lot.ring
	var bw := float(tex.get_width())
	var bh := float(tex.get_height())
	var out := p + Vector2(signf(p.x) * bw * 0.35 * absf(p.normalized().x), 0)
	if p.y < -ts:
		return out + Vector2(0, 2)            # north: base on the square's edge, door onto it
	if p.y > ts:
		return out + Vector2(0, bh + 2)       # south: stands just outside, back to the square
	return out + Vector2(signf(p.x) * bw * 0.2, bh * 0.5)


static func _rejoin_roads(w: WorldModel, town: Dictionary, arms: Array, plaza_r: int, clear_r: int) -> void:
	var road := Content.index_of("tiles", "road")
	var center: Vector2i = town.tile
	for r in w.roads:
		var pts: Array = r.get("points", [])
		if pts.size() < 2 or (r.a != town.id and r.b != town.id):
			continue
		var seq := pts.duplicate()
		if r.b == town.id:
			seq.reverse()
		var out_pt := Vector2i.MAX  # first tile of the road outside the cleared circle
		for i in seq.size() - 1:
			for p in WorldGen._bresenham(seq[i], seq[i + 1]):
				if Vector2(p - center).length() > clear_r - 1 and out_pt == Vector2i.MAX:
					out_pt = p
			if out_pt != Vector2i.MAX:
				break
		if out_pt == Vector2i.MAX:
			continue
		var dir := Vector2(out_pt - center).normalized()
		var target := center + Vector2i((dir * plaza_r).round())
		var best := 0.6
		for arm in arms:
			var d := Vector2(arm.dir)
			if d.dot(dir) > best:
				best = d.dot(dir)
				target = center + Vector2i(((arm.to as Vector2) / w.tile_size).round())
		for p in WorldGen._bresenham(target, out_pt):
			for o in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1)]:
				var q: Vector2i = p + o
				var id := str(Content.entry_at("tiles", w.tile_at(q.x, q.y)).get("id", ""))
				if w.tile_walkable(w.ground_at(q.x, q.y)) and not ["street", "town_floor", "bridge", "bridge_ew"].has(id):
					w.set_override(q, road)


## Lots down both sides of each street: {"arm", "t" (px along), "side" (-1/1)}, nearest the
## square first so the inn and tavern get the best spots.
static func _side_streets(w: WorldModel, town: Dictionary, arms: Array, occupied: Array[Rect2], plaza: int, street: int) -> Array:
	var lanes: Array = []
	var ts := w.tile_size
	var key := absi(hash([w.world_seed, town.id, "blocks"]))
	var center: Vector2i = town.tile
	for i in 4:
		if lanes.size() >= 2 * mini(4, start_band(town) + 1):
			break
		var a := DIRS[(key + i) % 4]
		var b := DIRS[(key + i + 1) % 4]
		var x := plaza + 3 + (key >> (i + 2)) % 3
		var y := plaza + 3 + (key >> (i + 5)) % 3
		var links := arms.filter(func(arm): return (arm.dir == a and arm.length >= x) or (arm.dir == b and arm.length >= y))
		if links.size() != 2:
			continue
		var corner := a * x + b * y
		var cells: Array[Vector2i] = []
		for k in range(y + 1):
			cells.append(a * x + b * k)
		for k in range(x):
			cells.append(b * y + a * k)
		if not cells.all(func(p): return _buildable(w, center + p, true)):
			continue
		for start in [a * x, b * y]:
			var dir := Vector2i(Vector2(corner - start).normalized())
			var p0 := Vector2(start) * ts
			var p1 := Vector2(corner) * ts
			occupied.append(Rect2(p0, Vector2.ZERO).expand(p1).grow(ts * 1.4))
			lanes.append({"dir": dir, "from": p0, "to": p1, "side_street": true, "reach": 0})
		for arm in links:
			arm.reach = maxi(int(arm.reach), x if arm.dir == a else y)
		# All reserved lanes with houses need paving even before further growth.
		for p in cells:
			_pave(w, center + p, street)
			var inward := -a if p.x * a.x + p.y * a.y == x else -b
			if _buildable(w, center + p + inward, true):
				_pave(w, center + p + inward, street)
	return lanes


static func _lots(arms: Array, ts: int) -> Array:
	var lots: Array = []
	for arm in arms:
		var a0: Vector2 = arm.from
		var a1: Vector2 = arm.to
		var t := ts * 0.5
		while t < a0.distance_to(a1) - ts:
			for side in [-1, 1]:
				lots.append({"arm": arm, "t": t, "side": side, "order": t + (ts if arm.has("side_street") else 0)})
			t += ts * 1.5
	lots.sort_custom(func(x, y): return x.order < y.order)
	return lots


## Bottom-centre anchor for building `id` on a lot.
static func _lot_anchor(lot: Dictionary, id: String, ts: int) -> Vector2:
	var tex := Visuals.sprite(id)
	var bw := float(tex.get_width())
	var bh := float(tex.get_height())
	var arm: Dictionary = lot.arm
	var d := Vector2(arm.dir)
	var p: Vector2 = (arm.from as Vector2) + d * float(lot.t)
	var edge := (STREET_HALF + 0.5) * ts + 3.0
	if d.x == 0.0:  # north-south street: buildings stand left and right of it
		return p + Vector2(float(lot.side) * (edge + bw / 2.0), bh * 0.5)
	# East-west street: north side backs onto it with the door facing the street; south side
	# stands a step back from the kerb.
	if lot.side < 0:
		return p + Vector2(bw / 2.0, -edge + 2.0)
	return p + Vector2(bw / 2.0, edge + bh)


## Places `id` at `at` if its whole sprite fits on clear ground without overlapping anything.
static func _place(out: Dictionary, occupied: Array[Rect2], id: String, at: Vector2, w: WorldModel, center: Vector2i, force: bool) -> bool:
	var tex := Visuals.sprite(id)
	var rect := Rect2(at - Vector2(tex.get_width() / 2.0, tex.get_height()), tex.get_size())
	if not force:
		for o in occupied:
			if o.grow(-1.0).intersects(rect):
				return false
		var ts := float(w.tile_size)
		# Local px are measured from the centre tile's middle, so shift by half a tile.
		var lo := Vector2i(((rect.position + Vector2(ts, ts) * 0.5) / ts).floor())
		var hi := Vector2i(((rect.end + Vector2(ts, ts) * 0.5 - Vector2.ONE) / ts).floor())
		for y in range(lo.y, hi.y + 1):
			for x in range(lo.x, hi.x + 1):
				if not _buildable(w, center + Vector2i(x, y), false):
					return false
	occupied.append(rect.grow(2.0))
	out.buildings.append([id, at])
	return true


## Can a street (or a building) go on this tile? Not on water, mountains, roads or bridges.
static func _buildable(w: WorldModel, t: Vector2i, street: bool) -> bool:
	if not w.in_bounds(t.x, t.y) or not w.is_walkable(t):
		return false
	if not w.is_override(t):
		return true
	var id := str(Content.entry_at("tiles", w.tile_at(t.x, t.y)).get("id", ""))
	if street:
		return id != "bridge" and id != "bridge_ew"
	return not ["road", "bridge", "bridge_ew", "street", "town_floor"].has(id)


static func _pave(w: WorldModel, t: Vector2i, tile: int, over_water: bool = false) -> void:
	var id := str(Content.entry_at("tiles", w.tile_at(t.x, t.y)).get("id", ""))
	if id == "bridge" or id == "bridge_ew" or (not over_water and not w.tile_walkable(w.ground_at(t.x, t.y))):
		return
	w.set_override(t, tile)


## Clears trees, rocks and props from the town's ground (they'd stand in the streets) by
## writing each tile's own ground back as an override. Bog pools are filled in.
static func _clear_area(w: WorldModel, center: Vector2i, r: int, town: Dictionary) -> void:
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if dx * dx + dy * dy > r * r:
				continue
			var t := center + Vector2i(dx, dy)
			if not w.in_bounds(t.x, t.y):
				continue
			if w.is_override(t):
				# Roads inside the town are taken up (_rejoin_roads lays them back to the streets).
				if str(Content.entry_at("tiles", w.tile_at(t.x, t.y)).get("id", "")) != "road":
					continue
			var b := w.biome_at(t.x, t.y)
			if not w.biome_walkable(b):
				continue
			w.set_override(t, Content.index_of("tiles", str(Content.entry_at("biomes", b).tile)))


static func _shuffle(a: Array, rng: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = a[i]
		a[i] = a[j]
		a[j] = tmp
