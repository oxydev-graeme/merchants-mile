class_name SpriteAnimator
extends Sprite2D
## A Sprite2D that plays a walk sheet if one exists (art/sprites/<id>_walk.png), else the
## static sprite or placeholder. Rows: down, left, right, up. The column count comes from the
## sheet width (sheet width / static sprite width):
##   3 columns: left foot, standing, right foot, played 1-0-1-2 (mobs, transports).
##   4+ columns: a full looping cycle; column 0 doubles as the standing pose (the player, 8).
## Without a sheet it flips horizontally for left/right and bobs slightly when moving.
## The cycle advances with distance walked, not time, so feet don't skate when speed changes
## (easing in and out, sprinting, carts off-road). `stepped` fires on each footfall.

signal stepped

const STEP_TIME := 0.15      ## seconds per frame at REF_SPEED (3-column sheets)
const CYCLE_TIME := 0.8      ## seconds per full cycle at REF_SPEED (4+ column sheets)
const REF_SPEED := 64.0      ## px/s the art's timing was drawn for

var cols := 3
var _sheet := false
var _t := 0.0
var _last_col := -1
var _base_offset := Vector2.ZERO
var _row := 0


func setup(id: String, fallback: Dictionary = {}) -> void:
	var sheet := Visuals.walk_sheet(id)
	if sheet:
		texture = sheet
		var still := Visuals.sprite_or_null(id)
		cols = 3
		if still and still.get_width() > 0 and sheet.get_width() % still.get_width() == 0:
			cols = maxi(3, sheet.get_width() / still.get_width())
		hframes = cols
		vframes = 4
		_sheet = true
		_base_offset = Vector2(0, -sheet.get_height() / 8.0)
	else:
		texture = Visuals.sprite(id, fallback)
		_base_offset = Vector2(0, -texture.get_height() / 2.0)
	offset = _base_offset


## Which way the sheet row faces: 0 down, 1 left, 2 right, 3 up.
func row() -> int:
	return _row


## The current column of the cycle (0 = standing on 4+ column sheets, 1 on 3-column ones).
func column() -> int:
	return _last_col


func animate(velocity: Vector2, facing: Vector2, delta: float) -> void:
	var speed := velocity.length()
	var moving := speed > 4.0
	# Advance by distance: at REF_SPEED one second of walking is one second of animation.
	_t = _t + delta * clampf(speed / REF_SPEED, 0.35, 2.5) if moving else 0.0
	var col := 0
	var contact := false
	if cols > 3:
		var f := int(_t / (CYCLE_TIME / cols)) % cols
		col = f if moving else 0
		contact = moving and col != _last_col and (col == 0 or col == cols / 2)
	else:
		var step := int(_t / STEP_TIME) % 4  # 0,1,2,1 pattern
		col = [1, 0, 1, 2][step] if moving else 1
		contact = moving and col != _last_col and col != 1
	if contact and _last_col != -1:
		stepped.emit()
	_last_col = col
	if absf(facing.x) > absf(facing.y):
		_row = 1 if facing.x < 0 else 2
	else:
		_row = 3 if facing.y < 0 else 0
	if _sheet:
		frame = _row * cols + col
	else:
		if absf(facing.x) > 0.1:
			flip_h = facing.x < 0
		offset = _base_offset + (Vector2(0, -1) if moving and col != 1 else Vector2.ZERO)
