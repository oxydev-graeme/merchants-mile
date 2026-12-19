extends Node
var failures := 0

func press(key: Key) -> void:
	for down in [true,false]:
		var e := InputEventKey.new()
		e.keycode = key
		e.physical_keycode = key
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame

func check(ok: bool, why: String) -> void:
	if not ok:
		failures+=1
		push_error(why)

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	GameState.new_game(777)
	var main = load("res://scenes/main.tscn").instantiate()
	main.process_mode = PROCESS_MODE_PAUSABLE
	add_child(main)
	for i in 10:
		await get_tree().process_frame
	var ui = main.country_window
	await press(KEY_H)
	check(ui.visible and get_tree().paused,"Field book shortcut")
	await press(KEY_ESCAPE)
	check(not ui.visible and not get_tree().paused,"Close book")
	var w := GameState.world
	var p := w.tile_of(main.player.global_position)
	w.set_override(p+Vector2i.RIGHT,Content.index_of("tiles","water"))
	await press(KEY_F)
	check(ui.visible and ui.page in ["Sea","River"],"Fishing shortcut")
	if ui.visible:
		await press(KEY_F)
		check(ui.scene.cast>=0,"Cast")
		ui.scene.cast = ui.scene.bite
		await press(KEY_F)
		check(ui.b.fish.size()==1,"Reel")
		await press(KEY_ESCAPE)
	check(not get_tree().paused,"Resume")
	print("COUNTRY CONTROLS failures ",failures)
	get_tree().quit(1 if failures else 0)
