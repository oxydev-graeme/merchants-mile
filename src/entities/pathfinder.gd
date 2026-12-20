class_name Pathfinder
extends RefCounted
## Tile pathfinding for click-to-walk. Runs A* (AStarGrid2D) over a window of tiles around the
## start and goal, so cost stays small however big the world is. Blocked = unwalkable terrain,
## objects (trees, rocks), solid structures (walls, tents, chests) and town buildings' bases.
## The raw tile path is then smoothed by string-pulling: waypoints are dropped wherever the
## player's feet box could walk straight from the previous kept one, so paths cut corners
## naturally instead of zig-zagging tile by tile.

const PAD := 12          ## tiles of slack around the start/goal box
const MAX_SPAN := 96     ## refuse goals further than this many tiles away
const FEET_HALF := Player.FEET_SIZE / 2.0 + Vector2(0.5, 0.5)  ## half the player's collision box, plus a hair of margin

## Town building bases near the current search (set by find_path / find_tiles).
static var _rects: Array[Rect2] = []


static func blocked(t: Vector2i) -> bool:
	var w := GameState.world
	if not w.is_walkable(t):
		return true
	if bool(GameState.structure_def(t).get("solid", false)):
		return true
	if not _rects.is_empty():
		var ts := float(w.tile_size)
		var r := Rect2(Vector2(t) * ts, Vector2(ts, ts))
		for b in _rects:
			if r.intersects(b):
				return true
	return false


## Gather the building bases of towns near the tile box `lo`..`hi`.
static func _gather_towns(lo: Vector2i, hi: Vector2i) -> void:
	_rects.clear()
	var w := GameState.world
	var box := Rect2(Vector2(lo) * w.tile_size, Vector2(hi - lo + Vector2i.ONE) * w.tile_size)
	for door: Vector2i in w.manor_doors:
		var manor := w.manor_rect(door)
		if box.intersects(manor):
			_rects.append(manor)
	for town in w.towns:
		var c := w.tile_center(town.tile)
		if box.grow(w.town_radius_px(town) + 64.0).has_point(c):
			_rects.append_array(TownNode.footprints(town))


## Previously saved feet can be inside a new building after a town layout update.
static func restore_position(pos: Vector2) -> Vector2:
	var w := GameState.world
	var t := w.tile_of(pos)
	_gather_towns(t - Vector2i(5, 5), t + Vector2i(5, 5))
	var feet := Rect2(pos + Player.FEET_OFFSET - Player.FEET_SIZE / 2.0, Player.FEET_SIZE)
	for rect in _rects:
		if rect.intersects(feet):
			var tile := nearest_open(t, 5)
			if tile != Vector2i.MAX:
				return w.tile_center(tile)
	return pos


## The nearest open tile to `t` within `radius` tiles (for clicks on a tree or a wall), or
## Vector2i.MAX if there isn't one.
static func nearest_open(t: Vector2i, radius: int = 3) -> Vector2i:
	if not blocked(t):
		return t
	var best := Vector2i.MAX
	var best_d := INF
	for dy in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			var c := t + Vector2i(dx, dy)
			var d := Vector2(dx, dy).length()
			if d < best_d and not blocked(c):
				best = c
				best_d = d
	return best


## Tile path from `from` to `to` (both included), or [] if there's no way. Ignores everything
## outside a padded box around the two tiles.
static func find_tiles(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if absi(to.x - from.x) > MAX_SPAN or absi(to.y - from.y) > MAX_SPAN:
		return out
	var lo := Vector2i(mini(from.x, to.x) - PAD, mini(from.y, to.y) - PAD)
	var hi := Vector2i(maxi(from.x, to.x) + PAD, maxi(from.y, to.y) + PAD)
	_gather_towns(lo, hi)
	if blocked(to):
		return out
	var g := AStarGrid2D.new()
	g.region = Rect2i(lo, hi - lo + Vector2i.ONE)
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	g.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	g.update()
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var c := Vector2i(x, y)
			if c != from and blocked(c):
				g.set_point_solid(c)
	for p in g.get_id_path(from, to):
		out.append(p)
	return out


## World-space waypoints for the player's feet, from `start_pos` (player.global_position) to
## `goal_pos`. Empty if unreachable. The last waypoint is the exact goal when it's open ground.
static func find_path(start_pos: Vector2, goal_pos: Vector2) -> PackedVector2Array:
	var w := GameState.world
	var out := PackedVector2Array()
	var feet := Player.FEET_OFFSET
	var from := w.tile_of(start_pos + feet)
	_gather_towns(from.min(w.tile_of(goal_pos)), from.max(w.tile_of(goal_pos)))
	var goal_tile := nearest_open(w.tile_of(goal_pos + feet))
	if goal_tile == Vector2i.MAX:
		return out
	var tiles := find_tiles(from, goal_tile)
	if tiles.is_empty():
		return out
	var exact_goal := goal_tile == w.tile_of(goal_pos + feet)
	var pts: Array[Vector2] = [start_pos]
	for i in range(1, tiles.size()):
		pts.append(w.tile_center(tiles[i]) - feet)
	if exact_goal and tiles.size() > 1:
		pts[pts.size() - 1] = goal_pos
	elif tiles.size() == 1:
		if not exact_goal:
			pts.append(w.tile_center(goal_tile) - feet)
		else:
			pts.append(goal_pos)
	# String-pull: keep a point only when the straight line to the one after it is blocked.
	var anchor := pts[0]
	var i := 1
	while i < pts.size():
		var j := i
		while j + 1 < pts.size() and clear_line(anchor, pts[j + 1]):
			j += 1
		out.append(pts[j])
		anchor = pts[j]
		i = j + 1
	return out


## True if the player's feet box can slide straight from `a` to `b` (positions are anchors).
static func clear_line(a: Vector2, b: Vector2) -> bool:
	var w := GameState.world
	var feet := Player.FEET_OFFSET
	var steps := maxi(1, ceili(a.distance_to(b) / 3.0))
	for s in steps + 1:
		var c := a.lerp(b, float(s) / steps) + feet
		for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			if blocked(w.tile_of(c + corner * FEET_HALF)):
				return false
	return true
