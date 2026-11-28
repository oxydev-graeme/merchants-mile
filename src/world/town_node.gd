class_name TownNode
extends Node2D
## Visual and physical presence of a town: market stall, inn, houses, lamps and a name sign.
## Town logic (market, quests) lives in GameState; this node is only what you see and bump into.
## Placement is relative to the plaza centre; the plaza floor itself comes from WorldGen.

var town: Dictionary
var _lamps: Array[PointLight2D] = []


func setup(t: Dictionary, world: WorldModel) -> void:
	town = t
	name = "Town_" + str(t.id)
	position = world.tile_center(t.tile)
	y_sort_enabled = true


func _ready() -> void:
	_add_building("market_stall", Vector2(0, -14))
	_add_building("notice_board", Vector2(30, -10))
	_add_building("inn", Vector2(-46, -34))
	_add_building("house", Vector2(46, -38))
	_add_building("house", Vector2(-50, 62))
	_add_building("house", Vector2(50, 62))
	_add_building("well", Vector2(0, 58))
	for p in [Vector2(-30, 6), Vector2(30, 14), Vector2(-14, 40)]:
		var post := Sprite2D.new()
		post.texture = Visuals.sprite("lamp_post")
		post.offset = Vector2(0, -post.texture.get_height() / 2.0)
		post.position = p
		add_child(post)
		var l := Lights.make(80.0, Color("#ffcf7a"))
		l.position = p + Vector2(0, -10)
		add_child(l)
		_lamps.append(l)
	var sign := Label.new()
	sign.text = str(town.name)
	sign.add_theme_font_size_override("font_size", 8)
	sign.add_theme_color_override("font_color", Color.WHITE)
	sign.add_theme_color_override("font_outline_color", Color.BLACK)
	sign.add_theme_constant_override("outline_size", 3)
	sign.position = Vector2(-40, -84)
	sign.size = Vector2(80, 12)
	sign.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sign.z_index = 10
	add_child(sign)


func _add_building(id: String, at: Vector2) -> void:
	var tex := Visuals.sprite(id)
	var s := Sprite2D.new()
	s.texture = tex
	s.offset = Vector2(0, -tex.get_height() / 2.0)
	s.position = at
	add_child(s)
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = at
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(tex.get_width() - 2, 6)
	shape.shape = rect
	shape.position = Vector2(0, -3)
	body.add_child(shape)
	add_child(body)


func _process(_delta: float) -> void:
	var e := GameClock.darkness() * 1.1
	for l in _lamps:
		l.energy = e
