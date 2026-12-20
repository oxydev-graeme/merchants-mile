class_name PropNode
extends Node2D
## One big prop (large tree, boulder, crag) in the y-sorted Entities layer, so the player walks
## behind canopies and in front of trunks. Placement comes from WorldModel.prop_in_block (pure
## data); ChunkManager makes and frees these as chunks stream. The base (footprint, or the
## smaller "collider" from props.json) is solid on physics layer 1.

## One material shared by every swaying prop; ChunkManager feeds it the wind each frame.
static var sway_material: ShaderMaterial
static var _crag_mask: BitMap

var info: Dictionary   ## from WorldModel: prop, anchor, size, variant, nudge
var entry: Dictionary  ## the props.json entry
var fades := false     ## canopy turns see-through when the player is behind it
var _detail := ""
var _detail_side := 1
var _sprite: Sprite2D
var _height := 0.0
var _half_w := 0.0


static func canopy_material() -> ShaderMaterial:
	if sway_material == null:
		sway_material = ShaderMaterial.new()
		sway_material.shader = preload("res://src/shaders/sway_prop.gdshader")
		sway_material.set_shader_parameter("density", Visuals.density())
	return sway_material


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
	var variant := int(p.variant)
	var variation := WorldModel.hash2(a.x, a.y, w.world_seed + 312)
	if entry.id == "crag":
		# A shared snowline with local variation for spurs and saddles.
		var high := w.elevation(a.x, a.y) + (variation - 0.5) * 0.15
		var tier := 2 if high >= 0.70 else (1 if high >= 0.61 else 0)
		for offset in [Vector2i(0,-2), Vector2i(-1,0), Vector2i(2,0)]:
			if w.is_walkable(a + offset):
				tier = 0
				break
		variant = tier * 4 + variant % 4
		# Stagger the artwork independently of the saved, solid footprints.
		var drift := WorldModel.hash2(a.x, a.y, w.world_seed + 317)
		_sprite.position = Vector2(roundf((drift - 0.5) * 14), roundf(6 + (variation - 0.5) * 18))
		fades = true
		if _crag_mask == null:
			_crag_mask = BitMap.new()
			_crag_mask.create_from_image_alpha(preload("res://art/hd/woodland/crag.png").get_image(), 0.65)
	_sprite.texture = Visuals.prop(str(entry.id), variant)
	_sprite.flip_h = not fades and variation < 0.5
	# Small decorative groups share a prop's lifetime, not its collision shape.
	var patch := WorldModel.hash2(a.x >> 4, a.y >> 4, w.world_seed + 392)
	if WorldModel.hash2(a.x, a.y, w.world_seed + 391) < 0.12 + patch * 0.25:
		_detail_side = -1 if variation < 0.5 else 1
		if fades and entry.id != "crag":
			_detail = "fern" if patch < 0.5 else "fungi"
		elif entry.id == "boulder":
			_detail = "cairn" if patch > 0.7 else "shale"
	_height = _sprite.texture.get_height()
	_half_w = _sprite.texture.get_width() / 2.0
	_sprite.offset = Vector2(0, -_sprite.texture.get_height() / 2.0)
	if bool(entry.get("sway", false)):
		_sprite.material = canopy_material()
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


const SHADOW := preload("res://art/hd/woodland/shadow.png")
const DETAILS := preload("res://art/hd/woodland/understory.png")
const DETAIL_INDEX := {"fern": 0, "fungi": 1, "cairn": 2, "shale": 3}


func _draw() -> void:
	if entry.id == "crag":
		return  # The alpine sheet includes the cast shadow along the whole ridge.
	var column := 0 if entry.id == "tree_large" else (1 if entry.id == "pine" else 2)
	var unit := 1.0 / Visuals.density()
	draw_texture_rect_region(SHADOW, Rect2(Vector2(-25, -16) * unit, Vector2(72, 30) * unit),
		Rect2(column * 72, 0, 72, 30))
	if not _detail.is_empty():
		var x := (11 if fades else 17) * _detail_side
		draw_texture_rect_region(DETAILS, Rect2(Vector2(x - 9, -8) * unit, Vector2(18, 12) * unit),
			Rect2(int(DETAIL_INDEX[_detail]) * 18, 0, 18, 12))


func texture() -> Texture2D:
	return _sprite.texture


## True if `pos` (the player's feet) is hidden behind this prop's upper part.
func hides(pos: Vector2) -> bool:
	var d := pos - global_position
	if entry.id == "crag":
		if d.y >= 0:
			return false
		var pixel := d - _sprite.position + Vector2(_half_w, _height - 9)
		if not Rect2(Vector2.ZERO, _sprite.texture.get_size()).has_point(pixel):
			return false
		var frame := (_sprite.texture as AtlasTexture).region
		return _crag_mask.get_bitv(Vector2i((frame.position + pixel) * Visuals.density()))
	return d.y < -4.0 and d.y > -_height + 4.0 and absf(d.x) < _half_w - 2.0


func set_faded(on: bool) -> void:
	var want := 0.45 if on else 1.0
	if not is_equal_approx(_sprite.modulate.a, want):
		_sprite.modulate.a = move_toward(_sprite.modulate.a, want, 0.12)
