extends Control
signal interact(station: String)
signal place(tile: Vector2i)
const Home := preload("res://src/world/home.gd")
var room: Dictionary
var feet := Vector2i(7, 8)
var actor: SpriteAnimator
var pet: Node2D
var facing := Vector2.DOWN
var brush := ""
var clock := 0.0
var hover := Vector2i(-1, -1)
const DARK := Color("2b1c27")
const OAK := Color("b87746")
const HONEY := Color("edb86f")


func _ready() -> void:
	custom_minimum_size = Vector2(480, 352)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	actor = SpriteAnimator.new()
	actor.setup("player")
	actor.scale = Vector2(2, 2)
	actor.position = _at(feet)
	add_child(actor)
	pet = preload("res://src/entities/companion.gd").new()
	pet.set_physics_process(false)
	pet.scale = Vector2(2, 2)
	pet.position = Vector2(312, 260)
	add_child(pet)


func _at(tile: Vector2i) -> Vector2:
	return Vector2(tile) * 32 + Vector2(16, 27)


func _process(delta: float) -> void:
	var goal := _at(feet)
	var walking := actor.position != goal
	if walking:
		actor.position = actor.position.move_toward(goal, delta * 190)
	else:
		var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if v.length() > 0.5:
			facing = Vector2(signf(v.x), 0) if absf(v.x) > absf(v.y) else Vector2(0, signf(v.y))
			var next := feet + Vector2i(facing)
			if not Home.blocked(room, next):
				feet = next
	actor.animate(facing * 80 if walking else Vector2.ZERO, facing, delta)
	pet.visible = GameState.player.get("dog", "") != "" and GameState.player.get("dog_home", false)
	if pet.visible:
		pet.set("step", clock * 4.0)
		pet.queue_redraw()
	clock += delta
	queue_redraw()


func nearby() -> String:
	if feet == Home.DOOR:
		return "exit"
	for key in Home.FIXTURES:
		if feet.distance_to(Home.FIXTURES[key]) <= 2.1:
			return key
	return ""


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		hover = Vector2i(event.position / 32)
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if brush != "":
			place.emit(hover)
		else:
			for key in Home.FIXTURES:
				if hover.distance_to(Home.FIXTURES[key]) < 1.5:
					interact.emit(key)
					return
			if hover == Home.DOOR:
				interact.emit("exit")


func box(x: int, y: int, w: int, h: int, color: Color) -> void:
	draw_rect(Rect2(x, y, w, h), color)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, Vector2(2, 2))
	box(0, 0, 240, 176, DARK)
	for j in 16:
		for i in 8:
			var x := i * 30 - (j % 2) * 15
			x = maxi(10, x)
			var width := mini(29, 229 - x)
			var y := 31 + 8 * j
			box(x, y, width, 7, Color("90503a").lightened(WorldModel.hash2(i, j, 77) * 0.13))
			box(x + 1, y, width - 1, 1, OAK)
			box(x + 3, y + 2, 1, 1, DARK)
	for i in 15:
		box(i * 15 + 8, 3, 14, 27, Color("704035"))
		box(i * 15 + 8, 5, 2, 22, Color("885239"))
	for x in [6, 60, 96, 142, 178, 227]:
		box(x, 1, 6, 32, DARK)
		box(x + 1, 1, 3, 30, OAK)
	for x in [71, 149]:
		box(x - 2, 6, 24, 22, DARK)
		box(x, 8, 20, 17, Color("34486d" if GameClock.is_night() else "9ddbdd"))
		box(x, 20, 20, 5, Color("38615a"))
		box(x + 9, 7, 2, 18, DARK)
		box(x, 15, 20, 2, DARK)
		box(x - 3, 26, 26, 2, HONEY)
	for x in [5, 229]:
		box(x, 2, 6, 163, Color("472732"))
		box(x + 1, 3, 2, 160, OAK)
	for x in [7, 133]:
		box(x, 159, 100, 7, DARK)
		box(x, 160, 100, 2, OAK)
	box(106, 158, 27, 7, HONEY)
	box(110, 165, 19, 3, OAK)
	var level := int(room.get("level", 0))
	var fabric := [Color("277071"), Color("a03e43"), Color("563c80")][level] as Color
	box(79, 65, 82, 58, DARK)
	box(80, 66, 80, 56, fabric)
	draw_rect(Rect2(83, 69, 74, 50), HONEY, false)
	draw_rect(Rect2(86, 72, 68, 44), fabric.lightened(0.3), false)
	for i in 11:
		box(78, 68 + i * 5, 3, 2, HONEY)
		box(159, 68 + i * 5, 3, 2, HONEY)
	for dy in range(-12, 13):
		var edge := 12 - absi(dy)
		box(120 - edge, 94 + dy, 2, 1, HONEY)
		box(120 + edge, 94 + dy, 2, 1, HONEY)
	# Brass wall lights and textile borders.
	for x in [62, 179]:
		draw_circle(Vector2(x, 20), 15, Color("ffb43b16"))
		draw_circle(Vector2(x, 20), 9, Color("ffba5038"))
		box(x - 3, 21, 7, 2, DARK)
		box(x - 1, 17, 3, 5, HONEY)
		box(x, 15 + roundi(sin(clock * 4)), 1, 5, Color("fff2ae"))
	for i in 8:
		for y in [69, 117]:
			box(88 + 9 * i, y, 2, 2, HONEY)
	for x in [87, 151]:
		for y in [74, 111]:
			box(x, y, 3, 3, HONEY)
	if level > 0:
		for x in [69, 90, 147, 168]:
			box(x, 6, 4, 21, fabric)
			box(x, 17, 4, 2, HONEY)
	if level > 1:
		for x in [10, 221]:
			box(x, 30, 6, 128, Color("6d3c27"))
			for y in range(36, 155, 14):
				box(x + 2, y, 2, 2, HONEY)
	# Bed, linen, quilt and footboard.
	box(18, 23, 29, 41, DARK)
	box(20, 26, 25, 34, Color("ebd4ae"))
	box(23, 27, 19, 6, Color("fff3cd"))
	box(20, 37, 25, 20, fabric.lightened(0.15))
	for x in [22, 40]:
		box(x, 37, 2, 20, HONEY)
	box(18, 56, 29, 5, OAK)
	box(18, 56, 29, 1, HONEY)
	# Masonry range and animated coals.
	box(180, 4, 28, 45, Color("453c43"))
	for j in 5:
		box(181, 5 + j * 5, 26, 4, Color("766069"))
		box(190 + j % 2 * 7, 5 + j * 5, 1, 4, DARK)
	box(176, 28, 36, 4, OAK)
	box(184, 34, 19, 14, DARK)
	for i in 8:
		var h := 6 + roundi(3 * sin(clock * 10 + i * 2))
		box(186 + i * 2, 47 - h, 2, h, Color("ff7631"))
		box(186 + i * 2, 44, 2, 3, HONEY)
	for r in 3:
		draw_circle(Vector2(194, 41), 10 + r * 6 + sin(clock * 5), Color("ffae4110"))
	for x in [211, 215, 219]:
		box(x, 40, 3, 8, DARK)
		box(x, 40, 2, 6, OAK)
		box(x, 40, 2, 2, HONEY)
	# Strongbox and the trophy cabinet.
	box(29, 111, 23, 16, DARK)
	box(30, 112, 21, 12, OAK)
	box(30, 116, 21, 2, DARK)
	box(38, 115, 5, 5, HONEY)
	box(103, 13, 34, 32, DARK)
	box(105, 15, 30, 25, Color("432f37"))
	box(101, 39, 38, 4, OAK)
	var relic: Dictionary = GameState.player.relics.get(room.get("display", ""), {})
	if not relic.is_empty():
		var jewel := Color(Content.single("travel").rarities[int(relic.rank)].color)
		for i in range(-7, 8):
			var r := 7 - absi(i)
			box(120 - r, 26 + i, 2 * r + 1, 1, jewel)
		box(118, 22, 2, 4, Color.WHITE)
	if relic.is_empty():
		for x in [107, 129]:
			box(x, 29, 4, 10, OAK)
			box(x + 1, 27, 2, 3, HONEY)
		box(115, 34, 10, 5, DARK)
		box(116, 33, 8, 1, HONEY)
	for j in range(2, 10):
		for i in range(1, 14):
			var item: String = room.get("decor", {}).get(str(Vector2i(i, j)), "")
			if item != "":
				_furnish(item, i * 16, j * 16)
	if brush != "" and hover.x >= 0 and hover.x < 15 and hover.y >= 0 and hover.y < 11:
		draw_rect(Rect2(Vector2(hover) * 16, Vector2(16, 16)), Color("ffde85"), false)


func _furnish(item: String, x: int, y: int) -> void:
	box(x + 1, y + 11, 14, 4, Color("39243199"))
	match item:
		"rug":
			box(x, y + 1, 16, 14, HONEY)
			box(x + 1, y + 2, 14, 12, Color("933f49"))
		"stool", "table":
			var pad := 2 if item == "stool" else 0
			box(x + pad + 1, y + 5, 2, 8, DARK)
			box(x + 13 - pad, y + 5, 2, 8, DARK)
			box(x + pad, y + pad, 16 - 2 * pad, 7, OAK)
			box(x + pad, y + pad, 16 - 2 * pad, 1, HONEY)
		"fern":
			box(x + 4, y + 6, 8, 7, Color("a84632"))
			for i in 5:
				box(x + 1 + i * 3, y - 2 + absi(2 - i) * 2, 3, 7, Color("76af52"))
		"lamp":
			box(x + 7, y + 2, 2, 11, DARK)
			box(x + 4, y - 4, 8, 7, HONEY)
			box(x + 5, y - 4, 5, 5, Color("fff8bf"))
		"bookcase":
			box(x, y - 7, 16, 21, DARK)
			for row in 2:
				for i in 4:
					box(x + 2 + i * 3, y - 5 + row * 9, 2, 6, [HONEY, Color("449493"), Color("b45041")][(i + row) % 3])
				box(x, y + 1 + row * 9, 16, 2, OAK)
