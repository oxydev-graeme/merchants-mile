class_name StructureNode
extends Node2D
## What you see and bump into for one player-built structure. State lives in
## GameState.structures; this node only reads it (fire light follows the fuel).
## Art: art/sprites/<id>.png (and optional <id>_out.png for an unlit fire), placeholder otherwise.

var tile: Vector2i
var def: Dictionary
var _sprite: Sprite2D
var _light: PointLight2D
var _flame: Polygon2D
var _was_lit := false
var _t := 0.0


func setup(t: Vector2i, world: WorldModel) -> void:
	tile = t
	def = Content.get_entry("structures", str(GameState.structure_at(t).id))
	name = "Structure_%d_%d" % [t.x, t.y]
	# Anchor at the tile's bottom edge so y-sorting puts the player in front when below it.
	position = world.tile_center(t) + Vector2(0, world.tile_size / 2.0)


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = Visuals.sprite(str(def.id), def)
	_sprite.offset = Vector2(0, -_sprite.texture.get_height() / 2.0)
	add_child(_sprite)
	if def.get("solid", false):
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		var ts := float(GameState.world.tile_size)
		rect.size = Vector2(ts, ts)
		shape.shape = rect
		shape.position = Vector2(0, -ts / 2.0)
		body.add_child(shape)
		add_child(body)
	if def.has("light_radius"):
		_light = Lights.make(float(def.light_radius), Color("#ffb060"))
		_light.position = Vector2(0, -6)
		add_child(_light)
		if not Visuals.has_sprite(str(def.id)):
			_flame = Polygon2D.new()  # greybox flame so a lit fire reads as lit
			_flame.polygon = PackedVector2Array([Vector2(-4, -3), Vector2(0, -12), Vector2(4, -3)])
			_flame.color = Color("#ffd24a")
			add_child(_flame)
		_was_lit = not GameState.is_lit(tile)
	set_process(_light != null)


func _process(delta: float) -> void:
	_t += delta
	var lit := GameState.is_lit(tile)
	if lit != _was_lit:
		_was_lit = lit
		var out_tex := Visuals.sprite_or_null(str(def.id) + "_out")
		_sprite.texture = Visuals.sprite(str(def.id), def) if lit or out_tex == null else out_tex
		_sprite.modulate = Color.WHITE if lit or out_tex != null else Color(0.45, 0.42, 0.4)
		if _flame:
			_flame.visible = lit
	var flicker := 0.85 + 0.1 * sin(_t * 11.0) + 0.05 * sin(_t * 23.0)
	_light.energy = (0.1 + GameClock.darkness() * 0.7) * flicker if lit else 0.0
	if _flame and lit:
		_flame.scale = Vector2(1.0, flicker)
