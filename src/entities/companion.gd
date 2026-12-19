extends Node2D
## Follow the same trail as the pack animal with a little room behind it.
var target: Node2D
var trail: Array[Vector2] = []
var step := 0.0
var facing := 1
var walking := false


func _physics_process(delta: float) -> void:
	visible = GameState.player.get("dog", "") != "" and not GameState.player.get("dog_home", false)
	if not visible or not target:
		return
	var pos := target.global_position
	if trail.is_empty() or pos.distance_to(global_position) > 140:
		global_position = pos + Vector2(-12, 0)
		trail = [global_position, pos]
	if trail[-1].distance_to(pos) > 1.5:
		trail.append(pos)
	var gap := 19.0 if GameState.transport_id() == "" else 34.0
	var head := pos
	var aim := global_position
	for i in range(trail.size() - 1, -1, -1):
		var d := head.distance_to(trail[i])
		if d >= gap:
			aim = head.move_toward(trail[i], gap)
			if i > 0:
				trail = trail.slice(i)
			break
		gap -= d
		head = trail[i]
	walking = aim.distance_to(global_position) > 0.3
	if absf(aim.x - global_position.x) > 0.25:
		facing = signi(roundi((aim.x - global_position.x) * 10))
	global_position = aim
	step += delta * (14 if walking else 5)
	queue_redraw()


const PIP := preload("res://art/hd/woodland/dog.png")


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, Vector2(facing, 1) / Visuals.density())
	draw_rect(Rect2(-10, -1, 22, 2), Color("31223966"))
	var frame := int(step) % 4 if walking else (1 if sin(step) > 0 else 3)
	draw_texture_rect_region(PIP, Rect2(-15, -21, 32, 22), Rect2(frame * 32, 0, 32, 22))
