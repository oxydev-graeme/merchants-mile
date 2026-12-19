class_name Villager
extends Node2D
## A townsperson ambling between the town's walk points (TownLayout "walk": the square and
## points down each street). Purely for life: no collision, no saving. Going between two
## streets they cut through the square, so they keep to paved ground. Fades out when
## `indoors` is set (night) and back in when it clears. Each has a name and a place in its town
## (`town_id`, `index`), so you can talk to them (E: TalkWindow) and run their errands (Errands).
## While you talk they stop and face you.

const SPEED := 22.0
signal door_used(tab: String)
var destination := ""
var inside := ""
var carrying := false:
	set(value):
		if carrying != value:
			carrying = value
			queue_redraw()

var indoors := false
var town_id := ""
var index := 0
var display_name := ""
var talking := false
var sprite_id := ""
var _walk: Array = []
var _junctions: Dictionary
var _stop := 0
var workplace := 0
var evening := 0
var sheltering := false
var _lane := false
var _route: Array[Vector2] = []
var _wait := 0.0
var _anim: SpriteAnimator
var _rng := RandomNumberGenerator.new()


func setup(walk_points: Array, p_sprite_id: String, seed_value: int, junctions: Dictionary = {}) -> void:
	_junctions = junctions
	_walk = walk_points
	sprite_id = p_sprite_id
	_rng.seed = seed_value
	_stop = _rng.randi() % _walk.size()
	position = _walk[_stop] + Vector2(_rng.randf_range(-10, 10), _rng.randf_range(-6, 6))
	_anim = SpriteAnimator.new()
	_anim.setup(p_sprite_id)
	_anim.material = Visuals.swap_material(p_sprite_id, seed_value)  # random clothes
	_anim.show_behind_parent = true
	add_child(_anim)
	_wait = _rng.randf_range(0.0, 3.0)


## Can you talk to them right now (out in the street, not fading indoors)?
func available() -> bool:
	return visible and modulate.a > 0.9 and not indoors


func face(toward: Vector2) -> void:
	_anim.animate(Vector2.ZERO, (toward - global_position).normalized(), 0.0)


func _process(delta: float) -> void:
	if _lane:
		indoors = GameClock.darkness() > 0.6
	var want := 0.0 if indoors else 1.0
	modulate.a = move_toward(modulate.a, want, delta * 0.8)
	visible = modulate.a > 0.01
	if talking or inside != "":
		return
	if carrying:
		queue_redraw()
	if _wait > 0.0:
		_wait -= delta
		_anim.animate(Vector2.ZERO, Vector2.DOWN, delta)
		return
	if _route.is_empty():
		if destination == "":
			_plan()
		else:
			_anim.animate(Vector2.ZERO, Vector2.UP, delta)
		return
	var to := _route[0] - position
	if to.length() < 2.0:
		_route.remove_at(0)
		if _route.is_empty():
			if destination == "":
				_wait = _rng.randf_range(1.5, 6.0)
			else:
				_arrive()
		return
	var v := to.normalized() * SPEED * (1.65 if sheltering else 1.0)
	position += (v * delta).limit_length(to.length())
	_anim.animate(v, to.normalized(), delta)


## A resident is present in a room only after actually reaching its door.
func visit(tab: String, door: Vector2) -> void:
	if talking or tab == destination:
		return
	if inside != "":
		door_used.emit(inside)
	inside = ""
	indoors = false
	destination = tab
	_route.clear()
	_wait = 0.0
	if tab == "":
		return
	for point in Pathfinder.find_path(global_position, door):
		_route.append(point - get_parent().global_position)
	if _route.is_empty() and global_position.distance_to(door) > 6:
		destination = ""
		return
	if _route.is_empty():
		_route.append(door - get_parent().global_position)


func _arrive() -> void:
	if destination == "Market" or destination.begins_with("Shop"):
		_wait = 2.5
	elif carrying:
		carrying = false
		door_used.emit(destination)
		_wait = 2.0
		queue_redraw()
	else:
		inside = destination
		indoors = true
		door_used.emit(destination)


func _draw() -> void:
	if carrying:
		draw_texture_rect(Visuals.item("parcel"), Rect2(-6, -12 + roundi(sin(Time.get_ticks_msec() * 0.009)), 12, 12), false)



func follow_lane(points: Array, art: String, resident_seed: int) -> void:
	setup(points, art, resident_seed)
	_lane = true
	position = _walk[_stop]


func _plan() -> void:
	if _lane:
		if _walk.size() < 2:
			return
		var finish := 0 if _stop > 0 else _walk.size() - 1
		var step := 1 if finish > _stop else -1
		while _stop != finish:
			_stop += step
			_route.append(_walk[_stop])
		return
	var next := routine(GameClock.hour_f(), index, workplace, evening, sheltering)
	# Alternate between the scheduled destination and its nearby streets.
	if next == _stop and not sheltering:
		next = _rng.randi() % _walk.size()
	elif next == _stop:
		_wait = 2.0
		return
	var goal: Vector2 = _walk[next] + Vector2(_rng.randf_range(-12, 12), _rng.randf_range(-6, 6))
	# Reach the main street before crossing the square, then turn at the
	# destination junction. Walking straight to the square cuts across houses.
	var exit_point: Vector2 = _junctions.get(_stop, position)
	var entrance: Vector2 = _junctions.get(next, goal)
	if exit_point != entrance:
		if _junctions.has(_stop):
			_route.append(exit_point)
		if not _same_street(exit_point, entrance):
			_route.append((_walk[0] as Vector2) + Vector2(_rng.randf_range(-20, 20), _rng.randf_range(-10, 10)))
		if _junctions.has(next):
			_route.append(entrance)
	_stop = next
	_route.append(goal)


static func routine(hour: float, resident: int, work: int, inn: int, storm: bool) -> int:
	var stagger := (resident % 4) * 0.2
	if storm or hour >= 17.0 + stagger or hour < 6.0:
		return inn
	if hour < 9.0 + stagger or (hour >= 12.0 + stagger and hour < 13.5 + stagger):
		return 0
	return work


static func _same_street(a: Vector2, b: Vector2) -> bool:
	# Streets run straight out along an axis from the centre, so two points share one if they
	# lie the same way along the same axis.
	var da := Vector2(signf(a.x), 0) if absf(a.x) > absf(a.y) else Vector2(0, signf(a.y))
	var db := Vector2(signf(b.x), 0) if absf(b.x) > absf(b.y) else Vector2(0, signf(b.y))
	return da == db or a.length() < 60.0 or b.length() < 60.0
