class_name TownNode
extends Node2D
## Visual and physical presence of a town: market stall, inn, houses and lamps. (Its name tag
## is drawn by the Hud in screen space.)
## Town logic (market, quests) lives in GameState; this node is only what you see and bump into.
## Placement is relative to the plaza centre; the plaza floor itself comes from WorldGen.

## Buildings relative to the plaza centre (anchor = bottom-centre of the sprite).
const BUILDINGS := [
	["market_stall", Vector2(0, -14)], ["notice_board", Vector2(30, -10)], ["inn", Vector2(-46, -34)],
	["house", Vector2(46, -38)], ["house", Vector2(-50, 62)], ["house", Vector2(50, 62)], ["well", Vector2(0, 58)],
]

var town: Dictionary
var _lamps: Array[PointLight2D] = []


func setup(t: Dictionary, world: WorldModel) -> void:
	town = t
	name = "Town_" + str(t.id)
	position = world.tile_center(t.tile)
	y_sort_enabled = true


func _ready() -> void:
	for b in BUILDINGS:
		_add_building(str(b[0]), b[1])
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


## The solid base of building `id` standing at `at` (world or local), as a rect.
static func footprint(id: String, at: Vector2) -> Rect2:
	var w := float(Visuals.sprite(id).get_width() - 2)
	return Rect2(at + Vector2(-w / 2.0, -6.0), Vector2(w, 6.0))


## Solid building bases of a town whose plaza centre is `center` (world space).
static func footprints(center: Vector2) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for b in BUILDINGS:
		out.append(footprint(str(b[0]), center + b[1]))
	return out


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
	var fp := footprint(id, Vector2.ZERO)
	rect.size = fp.size
	shape.shape = rect
	shape.position = fp.get_center()
	body.add_child(shape)
	add_child(body)


func _process(_delta: float) -> void:
	var e := GameClock.darkness() * 1.1
	for l in _lamps:
		l.energy = e
