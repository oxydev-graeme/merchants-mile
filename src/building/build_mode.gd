class_name BuildMode
extends Node2D
## Placement controller for base building. While active it shows a ghost of the chosen
## structure on a target tile: the tile in front of the player, or the tile under the mouse
## (within RANGE tiles) once the mouse moves. Space/click builds, X takes down whatever is
## on the target tile, B or Esc stops. The world keeps running: building at dusk is a risk.

signal finished

const RANGE := 3

var player: Player
var structure_id := ""
var target := Vector2i.ZERO
var blocker := ""           ## why the target tile can't take the structure ("" = it can)
var _ghost: Sprite2D
var _watch_frames := 0
var _watch_time := 0
var _watch_id := ""
var _use_mouse := false


func _ready() -> void:
	z_index = 50
	visible = false
	_ghost = Sprite2D.new()
	add_child(_ghost)


func is_active() -> bool:
	return structure_id != ""


func start(id: String) -> void:
	structure_id = id
	var def := Content.get_entry("structures", id)
	_ghost.texture = Visuals.sprite(GameState.Settlement.art(def), def)
	_ghost.offset = Vector2(0, -_ghost.texture.get_height() / 2.0)
	visible = true
	player.can_attack = false
	player.cancel_path()
	_update_target()


func stop() -> void:
	if not is_active():
		return
	structure_id = ""
	visible = false
	player.can_attack = true
	finished.emit()


func _process(_delta: float) -> void:
	if _watch_frames > 0:
		var now := Time.get_ticks_usec()
		if now - _watch_time > 50000:
			print("Slow frame after placing %s: %.1f ms" % [_watch_id, (now - _watch_time) / 1000.0])
		_watch_time = now
		_watch_frames -= 1
	if is_active():
		_update_target()


func player_tile() -> Vector2i:
	return GameState.world.tile_of(player.global_position + Player.FEET_OFFSET)  # centre of the feet box


func _update_target() -> void:
	var w := GameState.world
	var pt := player_tile()
	if _use_mouse:
		var mt := w.tile_of(get_global_mouse_position())
		target = Vector2i(clampi(mt.x, pt.x - RANGE, pt.x + RANGE), clampi(mt.y, pt.y - RANGE, pt.y + RANGE))
	else:
		var f := player.facing
		var dir := Vector2i(roundi(f.x), roundi(f.y))
		target = pt + (dir if dir != Vector2i.ZERO else Vector2i.DOWN)
	blocker = placement_blocker(structure_id, target)
	_ghost.position = w.tile_center(target) + Vector2(0, w.tile_size / 2.0)
	_ghost.modulate = Color(0.6, 1.0, 0.6, 0.7) if blocker == "" else Color(1.0, 0.45, 0.4, 0.6)
	queue_redraw()


## GameState's rules plus "not on top of the player".
func placement_blocker(id: String, t: Vector2i) -> String:
	var why := GameState.build_blocker(id, t)
	if why != "":
		return why
	if Content.get_entry("structures", id).get("solid", false):
		var ts := float(GameState.world.tile_size)
		var feet_center := player.global_position + Player.FEET_OFFSET
		var feet := Rect2(feet_center - Player.FEET_SIZE / 2.0, Player.FEET_SIZE)
		if feet.intersects(Rect2(Vector2(t) * ts, Vector2(ts, ts))):
			return "You're standing there."
	return ""


func _draw() -> void:
	if not is_active():
		return
	var ts := float(GameState.world.tile_size)
	var col := Color(0.6, 1.0, 0.6, 0.9) if blocker == "" else Color(1.0, 0.45, 0.4, 0.9)
	draw_rect(Rect2(Vector2(target) * ts, Vector2(ts, ts)), col, false, 1.0)


func _unhandled_input(event: InputEvent) -> void:
	if not is_active():
		return
	if event is InputEventMouseMotion:
		_use_mouse = true
		return
	for a in ["move_up", "move_down", "move_left", "move_right"]:
		if event.is_action_pressed(a):
			_use_mouse = false
			return
	if event.is_action_pressed("attack") or event.is_action_pressed("click"):
		place()
	elif event.is_action_pressed("dismantle"):
		take_down()
	elif event.is_action_pressed("build") or event.is_action_pressed("ui_cancel"):
		stop()
	else:
		return
	get_viewport().set_input_as_handled()


func place() -> void:
	_update_target()
	if blocker != "":
		Events.message.emit(blocker)
		return
	var start := Time.get_ticks_usec()
	var why := GameState.build(structure_id, target)
	_watch_id = structure_id
	_watch_time = Time.get_ticks_usec()
	_watch_frames = 3
	if _watch_time - start > 50000:
		print("Slow placement of %s: %.1f ms" % [structure_id, (_watch_time - start) / 1000.0])
	if why != "":
		Events.message.emit(why)
		return
	if structure_id == "cottage":
		stop()
		return
	if not GameState.can_afford_structure(structure_id):
		Events.message.emit("You're out of materials for another %s." % str(Content.get_entry("structures", structure_id).name).to_lower())
		stop()


func take_down() -> void:
	_update_target()
	var def := GameState.structure_def(target)
	if def.is_empty():
		Events.message.emit("There's nothing built there.")
		return
	var why := GameState.dismantle(target)
	Events.message.emit(why if why != "" else "You take down the %s." % str(def.name).to_lower())


## One line for the HUD while placing.
func prompt() -> String:
	var def := Content.get_entry("structures", structure_id)
	var head := "Placing %s (%s)" % [str(def.name).to_lower(), GameState.cost_text(def.get("cost", {}))]
	var keys := "Space/click build · R scythe · X take down · B/Esc done"
	return "%s · %s\n%s" % [head, keys, blocker] if blocker != "" else "%s · %s" % [head, keys]
