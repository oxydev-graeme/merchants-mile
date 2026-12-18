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


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, Vector2(facing, 1))
	draw_rect(Rect2(-6, -1, 13, 2), Color("31223977"))
	var fur := Color("bc6731")
	var cream := Color("ffe2a5")
	var dark := Color("49282a")
	var wag := roundi(2 * sin(step))
	draw_line(Vector2(-4, -5), Vector2(-8, -8 + wag), fur, 2)
	for x in [-4, 2]:
		draw_rect(Rect2(x, -4, 2, 4 - (1 if walking and x * wag > 0 else 0)), dark)
	draw_rect(Rect2(-5, -7, 10, 5), fur)
	draw_rect(Rect2(-4, -4, 8, 2), cream)
	draw_rect(Rect2(2, -8, 2, 5), Color("2fa9ac"))
	draw_rect(Rect2(3, -11, 6, 6), fur)
	draw_rect(Rect2(2, -11, 3, 5), dark)
	draw_rect(Rect2(6, -7, 5, 2), cream)
	draw_rect(Rect2(10, -8, 2, 2), dark)
	draw_rect(Rect2(7, -10, 1, 2), dark)
