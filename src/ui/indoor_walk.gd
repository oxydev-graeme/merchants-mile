extends RefCounted
## Continuous, tile-relative motion for paused indoor views.
const SPEED := 4.5
const RADIUS := 0.14
const CENTER := Vector2(0.5, 0.5)
const STEP := 1.0 / 90.0

var position: Vector2
var velocity := Vector2.ZERO
var path: Array[Vector2] = []
var bounds: Rect2i
var blocked: Callable
var accel := Content.cfg_f("player.accel", 12.0)
var decel := Content.cfg_f("player.decel", 14.0)


func _init(start: Vector2i, region: Rect2i, obstacle: Callable) -> void:
	position = Vector2(start) + CENTER
	bounds = region
	blocked = obstacle


func tile() -> Vector2i:
	return Vector2i(position.floor())


func stop() -> void:
	path.clear()
	velocity = Vector2.ZERO


func resolve_overlap() -> void:
	# Placing furniture next to a player near a tile boundary can overlap a foot.
	if not _fits(position):
		var center := Vector2(tile()) + CENTER
		position = position.clamp(center - Vector2.ONE * 0.35, center + Vector2.ONE * 0.35)


func _fits(point: Vector2) -> bool:
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var cell := Vector2i((point + corner * RADIUS).floor())
		if not bounds.has_point(cell) or blocked.call(cell):
			return false
	return true


## A maze click chooses one visible stretch of floor, never a route around a wall.
func walk_straight(point: Vector2) -> bool:
	var end := Vector2i(point.floor())
	var goal := Vector2(end) + CENTER
	if not _fits(goal) or not _clear(position, goal):
		return false
	stop()
	path.append(goal)
	return true


func walk_to(point: Vector2) -> void:
	var end := Vector2i(point.floor())
	if not bounds.has_point(end) or blocked.call(end):
		return
	# Rebuild on click so newly placed home furniture is always respected.
	var grid := AStarGrid2D.new()
	grid.region = bounds
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	for y in range(bounds.position.y, bounds.end.y):
		for x in range(bounds.position.x, bounds.end.x):
			var cell := Vector2i(x, y)
			if blocked.call(cell):
				grid.set_point_solid(cell)
	var cells := grid.get_id_path(tile(), end)
	path.clear()
	if cells.is_empty():
		return
	var center := Vector2(end) + CENTER
	var goal := point if _fits(point) else center
	# Work backward, keeping only bends that clear the character's footprint.
	path.append(goal)
	for i in range(cells.size() - 1, -1, -1):
		var previous := position if i == 0 else Vector2(cells[i - 1]) + CENTER
		if not _clear(previous, path[-1]):
			var bend := Vector2(cells[i]) + CENTER
			if bend != path[-1]:
				path.append(bend)
	path.reverse()


func _clear(start: Vector2, end: Vector2) -> bool:
	var samples := ceili(start.distance_to(end) * 10)
	for i in range(1, samples):
		if not _fits(start.lerp(end, float(i) / samples)):
			return false
	return true


func advance(delta: float, input: Vector2) -> void:
	if input != Vector2.ZERO:
		path.clear()
	# Short steps keep wall sliding and braking consistent on slow frames.
	while delta > 0.0:
		var dt := minf(delta, STEP)
		delta -= dt
		var target := input.limit_length() * SPEED
		if not path.is_empty():
			var offset := path[0] - position
			if path.size() > 1 and offset.length() < 0.15:
				path.pop_front()
				offset = path[0] - position
			if path.size() == 1 and offset.length() < 0.04:
				position = path[0]
				stop()
				return
			target = offset.normalized() * SPEED
			if path.size() == 1:
				target = target.limit_length(maxf(0.375, offset.length() * 7.0))
		var rate := accel if target.length_squared() >= velocity.length_squared() else decel
		velocity = velocity.lerp(target, 1.0 - exp(-rate * dt))
		if target == Vector2.ZERO and velocity.length() < 0.03:
			velocity = Vector2.ZERO
			return
		for axis in 2:
			var next := position
			next[axis] += velocity[axis] * dt
			if _fits(next):
				position = next
			else:
				velocity[axis] = 0.0


func draw_target(view: Control, origin: Vector2, cell_size: float) -> void:
	if path.is_empty():
		return
	var goal := (origin + path[-1] * cell_size).round()
	for side: int in [-1, 1]:
		for row in range(5):
			var p := goal + Vector2(side * (4 - row), row)
			view.draw_rect(Rect2(p, Vector2(2, 2)), Color("ffdf96"))
			view.draw_rect(Rect2(p - Vector2(0, 2 * row), Vector2(2, 2)), Color("ffdf96"))
