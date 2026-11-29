class_name ClickMarker
extends Node2D
## Where a click sent the player: a small pulsing diamond on the ground, or a red cross that
## fades if there's no way there. Lives under the Player but draws in world space (top_level).

var _ok := true
var _t := 0.0
var _fade: Tween


func _ready() -> void:
	top_level = true
	z_index = 1
	visible = false


func show_at(pos: Vector2, reachable: bool) -> void:
	# A fade from the previous marker may still be running; left alone, its callback would
	# hide this new marker a moment after it appears.
	if _fade and _fade.is_valid():
		_fade.kill()
	_fade = null
	global_position = pos.round()
	_ok = reachable
	_t = 0.0
	visible = true
	modulate.a = 1.0
	queue_redraw()


func hide_marker() -> void:
	if visible and _ok:
		if _fade and _fade.is_valid():
			return
		_fade = create_tween()
		_fade.tween_property(self, "modulate:a", 0.0, 0.15)
		_fade.tween_callback(func(): visible = false)


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	if not _ok:
		modulate.a = clampf(1.0 - (_t - 0.3) / 0.4, 0.0, 1.0)
		if _t > 0.7:
			visible = false
	queue_redraw()


func _draw() -> void:
	if _ok:
		# A 1px diamond that tightens in once, then breathes.
		var r := 3.0 + maxf(0.0, 4.0 - _t * 20.0) + (0.5 if int(_t * 3.0) % 2 == 0 else 0.0)
		var pts := PackedVector2Array([Vector2(0, -r * 0.6), Vector2(r, 0), Vector2(0, r * 0.6), Vector2(-r, 0), Vector2(0, -r * 0.6)])
		draw_polyline(pts, Color(0, 0, 0, 0.45), 1.0)
		draw_polyline(pts + PackedVector2Array([Vector2(0, -1), Vector2(0, -1), Vector2(0, -1), Vector2(0, -1), Vector2(0, -1)]), Color(1.0, 0.93, 0.7, 0.9), 1.0)
	else:
		var c := Color(1.0, 0.4, 0.35, 0.9)
		draw_line(Vector2(-3, -3), Vector2(3, 3), c, 1.0)
		draw_line(Vector2(-3, 3), Vector2(3, -3), c, 1.0)
