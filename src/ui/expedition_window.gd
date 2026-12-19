extends Control

const Expedition := preload("res://src/world/expedition.gd")
const CELL := 36
const ORIGIN := Vector2(226, 124)
signal leave(destination: Dictionary)
var trip := Expedition.new()
const IndoorWalk := preload("res://src/ui/indoor_walk.gd")
var walk: IndoorWalk
var feet: Vector2i
var actor: SpriteAnimator
var facing := Vector2.DOWN
var hint: Label
var feedback: Label


func _ready() -> void:
	size = Vector2(1280, 720)
	pivot_offset = size / 2
	get_viewport().size_changed.connect(_resize)
	_resize()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	feet = trip.start
	walk = IndoorWalk.new(feet, Rect2i(Vector2i.ZERO, Expedition.SIZE), _blocked)
	actor = SpriteAnimator.new()
	actor.setup("player")
	actor.scale = Vector2(2, 2)
	actor.position = _point(feet) + Vector2(0, 11)
	add_child(actor)
	_caption(trip.title, 66, 24, UiKit.GOLD)
	hint = _caption("", 98, 14, UiKit.TEXT)
	feedback = _caption("", 604, 16, UiKit.GOLD)
	_caption("Click, WASD or arrows to walk     /     E to interact     /     Esc to return", 638, 14, UiKit.MUTED)
	_update_hint()
	get_tree().paused = true


func _resize() -> void:
	var viewport := get_viewport_rect().size
	position = (viewport - size) / 2
	scale = Vector2.ONE * minf(viewport.x / size.x, viewport.y / size.y)


func _caption(text: String, y: int, font_size: int, tint: Color) -> Label:
	var label := UiKit.label(text, font_size, tint)
	label.position = Vector2(0, y)
	label.size.x = 1280
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(label)
	return label


func _point(p: Vector2i) -> Vector2:
	return ORIGIN + Vector2(p) * CELL + Vector2.ONE * CELL / 2.0


func _blocked(tile: Vector2i) -> bool:
	return not trip.floor_tiles.has(tile)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		walk.walk_to((event.position - ORIGIN) / CELL)
		queue_redraw()


func _process(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var had_target := not walk.path.is_empty()
	walk.advance(delta, input)
	if had_target and walk.path.is_empty():
		queue_redraw()
	actor.position = ORIGIN + walk.position * CELL + Vector2(0, 11)
	if feet != walk.tile():
		feet = walk.tile()
		feedback.text = ""
		_update_hint()
	if walk.velocity.length() > 0.15:
		facing = walk.velocity.normalized()
	actor.animate(walk.velocity * 16, facing, delta)


func _update_hint() -> void:
	var claimed: bool = trip.record.get("cache", false)
	if trip.island:
		var remaining := trip.beacons.values().count(false)
		hint.text = "Return to the skiff." if claimed else "Both fires are burning. Open the chest."
		if remaining:
			hint.text = "Light both shore beacons in one visit to unlock the chest.    /    %d left" % remaining
	elif not claimed:
		hint.text = "Open the brass chest to release the hidden door." if not trip.other.is_empty() else "Find the lost chest."
	else:
		hint.text = "Follow the blue arch to another tower." if not trip.other.is_empty() else "Return to the entrance."
	if feet == trip.start:
		feedback.text = "E   /   Return to the wreck" if trip.island else "E   /   Return to the tower"
	elif feet == Expedition.CACHE:
		feedback.text = "Empty chest" if claimed else "E   /   Open chest"
		if trip.beacons.values().has(false):
			feedback.text = "Locked until both beacons burn"
	elif trip.beacons.has(feet):
		feedback.text = "Beacon lit" if trip.beacons[feet] else "E   /   Light beacon"
	elif feet == trip.gate and not trip.other.is_empty() and claimed:
		feedback.text = "E   /   Follow the passage"


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		leave.emit({})
	elif event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		walk.stop()
		queue_redraw()
		if feet == trip.start:
			leave.emit({})
			return
		if trip.light(feet):
			_update_hint()
			queue_redraw()
			return
		var reward := trip.claim(feet)
		if reward > 0:
			_update_hint()
			feedback.text = "Recovered %d gold" % reward
			queue_redraw()
			return
		var destination := trip.passage(feet)
		if not destination.is_empty():
			leave.emit(destination)


func _draw() -> void:
	draw_rect(Rect2(-size * 2, size * 5), Color("060d16e8"))
	draw_rect(Rect2(ORIGIN - Vector2(3, 3), Vector2(Expedition.SIZE * CELL) + Vector2(6, 6)), Color("a28756"))
	for y in Expedition.SIZE.y:
		for x in Expedition.SIZE.x:
			var p := Vector2i(x, y)
			var corner := ORIGIN + Vector2(p * CELL)
			var open := trip.floor_tiles.has(p)
			var n := absi(hash(p)) % 11
			var tint := Color("443840") if open else Color("161926")
			if trip.island:
				tint = Color("e5b778") if open else Color("175171")
				if open and Vector2(p).distance_to(Vector2(11, 6)) < 4.0:
					tint = Color("679556")
			draw_rect(Rect2(corner, Vector2.ONE * CELL), tint.lightened(n * 0.005))
			if not open and not trip.island:
				draw_rect(Rect2(corner + Vector2(1, 0), Vector2(34, 27)), Color("2e3448"))
				draw_rect(Rect2(corner + Vector2(2, 0), Vector2(31, 3)), Color("475069"))
			else:
				draw_rect(Rect2(corner + Vector2(4 + n, 8 + n), Vector2(4 + n, 2)), tint.lightened(0.15))
				if trip.island and not open and trip.floor_tiles.has(p + Vector2i.UP):
					draw_rect(Rect2(corner, Vector2(CELL, 5)), Color("94ded1"))
	if trip.island:
		_skiff(_point(trip.start))
		for p in trip.beacons:
			_beacon(_point(p), trip.beacons[p])
		for p in [Vector2i(6, 5), Vector2i(16, 6), Vector2i(8, 8), Vector2i(14, 5)]:
			_palm(_point(p))
	else:
		_mark(trip.start, Color("95e8ae"))
	if not trip.other.is_empty() and trip.record.get("cache", false):
		_mark(trip.gate, Color("64dbff"))
	var c := _point(Expedition.CACHE)
	draw_rect(Rect2(c - Vector2(13, 9), Vector2(26, 20)), Color("291925"))
	draw_rect(Rect2(c - Vector2(11, 7), Vector2(22, 16)), Color("985436"))
	if not trip.record.get("cache", false):
		draw_rect(Rect2(c - Vector2(11, 7), Vector2(22, 5)), UiKit.GOLD)
		draw_rect(Rect2(c - Vector2(3, 2), Vector2(6, 7)), UiKit.GOLD)
	walk.draw_target(self, ORIGIN, CELL)


func _skiff(c: Vector2) -> void:
	draw_rect(Rect2(c + Vector2(-16, 3), Vector2(32, 6)), Color("884328"))
	draw_rect(Rect2(c + Vector2(-12, 9), Vector2(24, 4)), Color("522939"))
	draw_rect(Rect2(c + Vector2(-3, -18), Vector2(3, 22)), Color("57353a"))
	for i in 5:
		draw_rect(Rect2(c + Vector2(0, -17 + i * 4), Vector2(3 + i * 3, 4)), Color("fff2c7"))


func _beacon(c: Vector2, lit: bool) -> void:
	draw_rect(Rect2(c + Vector2(-11, 9), Vector2(22, 6)), Color("344255"))
	draw_rect(Rect2(c + Vector2(-6, -6), Vector2(12, 15)), Color("76524a"))
	draw_rect(Rect2(c + Vector2(-10, -10), Vector2(20, 6)), Color("312534"))
	if lit:
		draw_rect(Rect2(c + Vector2(-7, -22), Vector2(14, 13)), Color("ed642c"))
		draw_rect(Rect2(c + Vector2(-3, -26), Vector2(6, 15)), Color("ffdc66"))
	else:
		draw_rect(Rect2(c + Vector2(-2, -24), Vector2(4, 9)), Color("fff4b5"))
		draw_rect(Rect2(c + Vector2(-2, -14), Vector2(4, 3)), Color("fff4b5"))


func _palm(c: Vector2) -> void:
	draw_rect(Rect2(c + Vector2(-10, 10), Vector2(22, 4)), Color("49362d55"))
	for i in 5:
		draw_rect(Rect2(c + Vector2(i - 4, 7 - i * 5), Vector2(6, 5)), Color("945134"))
	for side in [-1, 1]:
		for i in 4:
			draw_rect(Rect2(c + Vector2(side * i * 5 - 3, -19 + i * i), Vector2(8, 7)), Color("195649"))
			draw_rect(Rect2(c + Vector2(side * i * 4 - 3, -23 + i * i), Vector2(7, 5)), Color("329354"))


func _mark(p: Vector2i, tint: Color) -> void:
	var c := _point(p)
	draw_rect(Rect2(c - Vector2(14, 11), Vector2(28, 26)), tint)
	draw_rect(Rect2(c - Vector2(10, 7), Vector2(20, 22)), Color("182231"))
	draw_rect(Rect2(c - Vector2(10, 15), Vector2(20, 5)), tint)
