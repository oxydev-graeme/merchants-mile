extends Node2D
## A cart or ship, positioned by the timetable. No market transactions here.
var ship: Sprite2D
var carter: SpriteAnimator
var phase := 0.0
var bob := 0.0
var direction := Vector2.RIGHT
var moving := true
var last := Vector2.INF


func drive(offset: Vector2, walking: bool, delta: float) -> void:
	if not carter:
		carter = SpriteAnimator.new()
		carter.setup("hired_trader" if Visuals.sprite_or_null("hired_trader") else "pedlar")
		add_child(carter)
	carter.position = offset
	carter.animate(offset.normalized() * 64 if walking else Vector2.ZERO, offset.normalized(), delta)


func vessel(id: String) -> void:
	ship = Sprite2D.new()
	ship.texture = Visuals.sprite(id)
	add_child(ship)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var pos := global_position
	if last != Vector2.INF:
		moving = last.distance_squared_to(pos) > 0.00001
		if moving:
			direction = last.direction_to(pos)
			phase += last.distance_to(pos) * 0.45
	last = pos
	if ship:
		ship.flip_h = direction.x < 0
		bob += delta * 2.0
		ship.position.y = -3 + sin(bob) * 1.2
	queue_redraw()


func _draw() -> void:
	if ship:
		if moving:
			for side in [-1, 1]:
				for i in 9:
					var p: Vector2 = -direction * (8 + i * 2) + direction.orthogonal() * side * (3 + i * 0.55 + sin(phase + i))
					draw_rect(Rect2(p.round(), Vector2(2, 1)), Color(0.88, 1, 1, 0.8 - i * 0.08))
		return
	if carter:
		draw_line(Vector2(0, -5), carter.position + Vector2(0, -5), Color("74452c"), 2)
	draw_rect(Rect2(-8, -2, 16, 3), Color("30212c70"))
	draw_rect(Rect2(-7, -9, 14, 7), Color("492e25"))
	for x in [-6, 0]:
		draw_rect(Rect2(x, -12, 5, 7), Color("d3a765"))
		draw_rect(Rect2(x + 2, -12, 1, 7), Color("835239"))
	draw_rect(Rect2(-7, -7, 14, 2), Color("b67442"))
	for x in [-4, 4]:
		var hub := Vector2(x, -2)
		draw_circle(hub, 3, Color("392827"))
		var spoke := Vector2.from_angle(phase) * 2
		draw_line(hub - spoke, hub + spoke, Color("d99d58"))
