class_name PropNode
extends Node2D
## One big prop (large tree, boulder, crag) in the y-sorted Entities layer, so the player walks
## behind canopies and in front of trunks. Placement comes from WorldModel.prop_in_block (pure
## data); ChunkManager makes and frees these as chunks stream. The base (footprint, or the
## smaller "collider" from props.json) is solid on physics layer 1.

## One material shared by every swaying prop; ChunkManager feeds it the wind each frame.
static var sway_material: ShaderMaterial

var info: Dictionary   ## from WorldModel: prop, anchor, size, variant, nudge
var entry: Dictionary  ## the props.json entry
var fades := false     ## canopy turns see-through when the player is behind it
var _detail := ""
var _detail_side := 1
var _sprite: Sprite2D
var _height := 0.0
var _half_w := 0.0


func setup(p: Dictionary, w: WorldModel) -> void:
	info = p
	entry = Content.entry_at("props", int(p.prop))
	fades = bool(entry.get("fade", false))
	var ts := float(w.tile_size)
	var a: Vector2i = p.anchor
	var fp: Vector2i = p.size
	var nudge: Vector2i = p.nudge
	position = Vector2((a.x + fp.x / 2.0) * ts + nudge.x, (a.y + fp.y) * ts - 3.0 + nudge.y)
	_sprite = Sprite2D.new()
	_sprite.texture = Visuals.prop(str(entry.id), int(p.variant))
	# Vary the silhouette, keeping the foot anchored to the original collider.
	var variation := WorldModel.hash2(a.x, a.y, w.world_seed + 312)
	_sprite.flip_h = variation < 0.5
	# Small decorative groups share a prop's lifetime, not its collision shape.
	var patch := WorldModel.hash2(a.x >> 4, a.y >> 4, w.world_seed + 392)
	if WorldModel.hash2(a.x, a.y, w.world_seed + 391) < 0.12 + patch * 0.25:
		_detail_side = -1 if variation < 0.5 else 1
		if fades:
			_detail = "fern" if patch < 0.5 else "fungi"
		elif entry.id == "boulder":
			_detail = "cairn" if patch > 0.7 else "shale"
	if fades:
		_sprite.scale.y = 0.87 + 0.26 * WorldModel.hash2(a.x, a.y, w.world_seed + 313)
	_height = _sprite.texture.get_height() * _sprite.scale.y
	_half_w = _sprite.texture.get_width() / 2.0
	_sprite.offset = Vector2(0, -_sprite.texture.get_height() / 2.0)
	if bool(entry.get("sway", false)):
		if sway_material == null:
			sway_material = ShaderMaterial.new()
			sway_material.shader = load("res://src/shaders/sway_prop.gdshader")
			sway_material.set_shader_parameter("hd", 1.0 / Visuals.density())
		_sprite.material = sway_material
	# No two trees quite alike: a slight random shade per prop (seeded by its spot, so it's stable).
	var j := Content.cfg_f("props_tint_jitter", 0.07)
	var k := WorldModel.hash2(a.x, a.y, 4242)
	var warm := WorldModel.hash2(a.x, a.y, 4243) - 0.5
	_sprite.self_modulate = Color(1.0 - j * k * (0.5 - warm * 0.6), 1.0 - j * k * 0.5, 1.0 - j * k * (0.5 + warm * 0.8))
	add_child(_sprite)

	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	var col: Array = entry.get("collider", [])
	var foot := Rect2(Vector2(a) * ts - position, Vector2(fp) * ts)  # the footprint, local
	if col.size() == 2:
		rect.size = Vector2(float(col[0]), float(col[1]))
		shape.position = Vector2(0, -rect.size.y / 2.0 + 2.0)
	else:
		rect.size = foot.size - Vector2(2, 2)
		shape.position = foot.get_center()
	shape.shape = rect
	body.add_child(shape)
	add_child(body)


func _draw() -> void:
	if _detail.is_empty():
		return
	var base := Vector2(7 if fades else 12, 1)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(_detail_side, 1))
	draw_rect(Rect2(base + Vector2(-3, 0), Vector2(8, 2)), Color("#20201e55"))
	match _detail:
		"fungi":
			for offset in [Vector2(-1, 0), Vector2(3, 1)]:
				var p: Vector2 = base + offset
				draw_rect(Rect2(p + Vector2(0, -3), Vector2(1, 3)), Color("#e5c999"))
				draw_rect(Rect2(p + Vector2(-1, -4), Vector2(3, 2)), Color("#a44b2b"))
				draw_rect(Rect2(p + Vector2(-1, -4), Vector2(2, 1)), Color("#ec9d58"))
		"fern":
			for tip in [Vector2(-3, -2), Vector2(-1, -5), Vector2(2, -4), Vector2(4, -2)]:
				draw_line(base, base + tip, Color("#355233"), 2)
				draw_rect(Rect2(base + tip, Vector2(2, 1)), Color("#9aae52"))
		"shale", "cairn":
			for i in 3:
				var size := 6 - i * 2
				var p := base + Vector2(-size / 2.0, -2 - 2 * i) if _detail == "cairn" else base + Vector2(i * 3 - 3, i % 2 - 2)
				draw_rect(Rect2(p, Vector2(size, 2)), Color("#554d49"))
				draw_rect(Rect2(p, Vector2(size - 1, 1)), Color("#aba090"))


func texture() -> Texture2D:
	return _sprite.texture


## True if `pos` (the player's feet) is hidden behind this prop's upper part.
func hides(pos: Vector2) -> bool:
	var d := pos - global_position
	return d.y < -4.0 and d.y > -_height + 4.0 and absf(d.x) < _half_w - 2.0


func set_faded(on: bool) -> void:
	var want := 0.45 if on else 1.0
	if not is_equal_approx(_sprite.modulate.a, want):
		_sprite.modulate.a = move_toward(_sprite.modulate.a, want, 0.12)
