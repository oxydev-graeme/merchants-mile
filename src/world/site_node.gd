class_name SiteNode
extends Node2D
## What you see and bump into at a place of interest (Sites): its sprite (art/sprites/<type>.png,
## or a placeholder from data/sites.json), a solid base, and for a shrine a small lamp that
## glows at night. A searched site shows `<type>_searched.png` if there is one, else dims a little.

var site: Dictionary
var def: Dictionary
var _sprite: Sprite2D
var _light: PointLight2D
var _spent := false


func setup(s: Dictionary, world: WorldModel) -> void:
	site = s
	def = Sites.def_of(s)
	name = "Site_" + str(s.id)
	position = world.tile_center(s.tile) + Vector2(0, world.tile_size / 2.0)


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = Visuals.sprite(str(def.id), def)
	_sprite.offset = Vector2(0, -_sprite.texture.get_height() / 2.0)
	add_child(_sprite)
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	var ts := float(GameState.world.tile_size)
	var sz: Array = def.get("size", [16, 16])
	rect.size = Vector2(maxf(ts, float(sz[0]) - 8.0), ts * 0.75)
	shape.shape = rect
	shape.position = Vector2(0, -ts * 0.4)
	body.add_child(shape)
	add_child(body)
	if def.has("light"):
		_light = Lights.make(56.0, Color(str(def.light)))
		_light.position = Vector2(0, -float(sz[1]) * 0.6)
		add_child(_light)
	_refresh()


func _process(_delta: float) -> void:
	if _light:
		_light.energy = GameClock.darkness() * 0.8
	if Sites.is_spent(site) != _spent:
		_refresh()


func _refresh() -> void:
	_spent = Sites.is_spent(site)
	if Sites.is_shrine(site):
		return
	var after := Visuals.sprite_or_null(str(def.id) + "_searched")
	if _spent and after:
		_sprite.texture = after
		_sprite.modulate = Color.WHITE
	else:
		_sprite.texture = Visuals.sprite(str(def.id), def)
		_sprite.modulate = Color(0.8, 0.78, 0.75) if _spent else Color.WHITE
