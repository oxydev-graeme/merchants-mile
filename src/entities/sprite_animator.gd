class_name SpriteAnimator
extends Sprite2D
## A Sprite2D that shows a 3x4 walk sheet if one exists (art/sprites/<id>_walk.png), else the
## static sprite or placeholder. Rows: down, left, right, up. Columns: step frames.
## Without a sheet it flips horizontally for left/right and bobs slightly when moving.

const STEP_TIME := 0.15
var _sheet := false
var _t := 0.0
var _base_offset := Vector2.ZERO


func setup(id: String, fallback: Dictionary = {}) -> void:
	var sheet := Visuals.walk_sheet(id)
	if sheet:
		texture = sheet
		hframes = 3
		vframes = 4
		_sheet = true
		_base_offset = Vector2(0, -sheet.get_height() / 8.0)
	else:
		texture = Visuals.sprite(id, fallback)
		_base_offset = Vector2(0, -texture.get_height() / 2.0)
	offset = _base_offset


func animate(velocity: Vector2, facing: Vector2, delta: float) -> void:
	var moving := velocity.length() > 1.0
	_t = _t + delta if moving else 0.0
	var step := int(_t / STEP_TIME) % 4  # 0,1,2,1 pattern
	var col: int = [1, 0, 1, 2][step] if moving else 1
	if _sheet:
		var row := 0
		if absf(facing.x) > absf(facing.y):
			row = 1 if facing.x < 0 else 2
		else:
			row = 3 if facing.y < 0 else 0
		frame = row * 3 + col
	else:
		if absf(facing.x) > 0.1:
			flip_h = facing.x < 0
		offset = _base_offset + (Vector2(0, -1) if moving and col != 1 else Vector2.ZERO)
