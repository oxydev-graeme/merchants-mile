class_name StructureNode
extends Node2D
## What you see and bump into for one player-built structure. State lives in
## GameState.structures; this node only reads it (fire light follows the fuel).
## Art: art/sprites/<id>.png (and optional <id>_out.png for an unlit fire), placeholder otherwise.

var tile: Vector2i
var def: Dictionary
var _sign: Label
var _sprite: Sprite2D
var _light: PointLight2D
const Flame = preload("res://src/building/campfire_flame.gd")
var _flame: Flame
var _crackle: AudioStreamPlayer2D
var _window: Sprite2D
var _chimneys: Array[Vector2] = []
var _puff := 0.0
var _was_lit := false
var _t := 0.0


func setup(t: Vector2i, world: WorldModel) -> void:
	tile = t
	def = Content.get_entry("structures", str(GameState.structure_at(t).id))
	name = "Structure_%d_%d" % [t.x, t.y]
	# Anchor at the tile's bottom edge so y-sorting puts the player in front when below it.
	position = world.tile_center(t) + Vector2(0, world.tile_size / 2.0)


func _market_sign(changed: Vector2i) -> void:
	if changed != tile or tile != Legacies.village_tile():
		return
	var village: Dictionary = GameState.player.village
	if _sign == null:
		_sign = UiKit.label("", 12, UiKit.GOLD)
		_sign.add_theme_color_override("font_outline_color", Color.BLACK)
		_sign.add_theme_constant_override("outline_size", 4)
		add_child(_sign)
	_sign.text = "Market Square" if not village.has("family") else str(village.family) + "'s " + ("market" if int(village.days) >= 4 else "camp")
	if village.has("name") or not GameState.Settlement.homes().is_empty():
		_sign.text = GameState.Settlement.title()
	if GameState.Community.protected_tile(tile):
		_sign.text += " / Waystation"
	_sign.position = Vector2(-_sign.get_combined_minimum_size().x / 2, -_sprite.texture.get_height() - 18)


func _ready() -> void:
	_sprite = Sprite2D.new()
	var art := GameState.Settlement.art(def, tile)
	_sprite.texture = Visuals.sprite(art, def)
	_sprite.offset = Vector2(0, -_sprite.texture.get_height() / 2.0)
	add_child(_sprite)
	if def.id == "chest":
		Events.storage_changed.connect(_market_sign)
		_market_sign(tile)
	if def.id == "cottage":
		for home in GameState.Settlement.homes():
			if Vector2i(int(home.x), int(home.y)) == tile:
				var sign := UiKit.label(str(home.family) + " / " + str(home.trade).capitalize(), 11, UiKit.GOLD)
				sign.add_theme_color_override("font_outline_color", Color.BLACK)
				sign.add_theme_constant_override("outline_size", 3)
				sign.scale = Vector2.ONE * 0.65
				sign.position = Vector2(-sign.get_combined_minimum_size().x * sign.scale.x / 2, -_sprite.texture.get_height() - 10)
				add_child(sign)
				_sprite.material = Visuals.swap_material(art, hash([home.family, home.trade]))
				break
	var night := Visuals.sprite_or_null(art + "_night")
	if night:  # workshop windows and hearths glow after dark
		_window = Sprite2D.new()
		_window.texture = night
		_window.offset = _sprite.offset
		var m := CanvasItemMaterial.new()
		m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		_window.material = m
		_window.modulate.a = 0.0
		add_child(_window)
	_chimneys = Visuals.chimneys(art)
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
		if def.id == "campfire":
			_flame = Flame.new()
			_flame.setup(tile)
			add_child(_flame)
			var bed := Visuals.sprite_or_null("campfire_out")
			if bed:
				_sprite.texture = bed
		_was_lit = not GameState.is_lit(tile)
		if def.has("fuel_good"):
			if Sfx.fire_loading():
				Sfx.fire_audio_ready.connect(_start_crackle, CONNECT_ONE_SHOT)
			else:
				_start_crackle()
		_update_fire()
	set_process(_light != null or _window != null or not _chimneys.is_empty())


func _process(delta: float) -> void:
	_t += delta
	if _window:
		_window.modulate.a = smoothstep(0.3, 0.75, GameClock.darkness()) * (0.92 + 0.08 * sin(_t * 5.0))
	if not _chimneys.is_empty():
		_puff -= delta
		if _puff <= 0.0:
			_puff = randf_range(0.8, 1.4)
			for c in _chimneys:
				FxLayer.smoke(to_global(c), Wind.strength())
	if _light:
		_update_fire()


func _start_crackle() -> void:
	_crackle = Sfx.positional_loop("fire_loop")
	if _crackle:
		add_child(_crackle)
		_crackle.stream_paused = not GameState.is_lit(tile)


func _update_fire() -> void:
	var lit := GameState.is_lit(tile)
	if lit != _was_lit:
		_was_lit = lit
		var out_tex := Visuals.sprite_or_null(str(def.id) + "_out")
		if not _flame:
			_sprite.texture = Visuals.sprite(str(def.id), def) if lit or out_tex == null else out_tex
		_sprite.modulate = Color.WHITE if lit or out_tex != null else Color(0.45, 0.42, 0.4)
		if _flame:
			_flame.visible = lit
		if _crackle:
			_crackle.stream_paused = not lit
	var flicker := 0.85 + 0.1 * sin(_t * 11.0) + 0.05 * sin(_t * 23.0)
	_light.energy = (0.1 + GameClock.darkness() * 0.7) * flicker if lit else 0.0
	if _flame and lit:
		_flame.advance(_t)
