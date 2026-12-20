extends Node
## Run headless or add -- --capture with a renderer for screenshots.
const FloorView := preload("res://src/ui/home_floor.gd")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UiKit.install_theme()
	GameState.new_game(777)
	Controls.ensure()
	var tid := str(GameState.player.last_town)
	GameState.current_town_id = tid
	var trade := TradeWindow.new()
	add_child(trade)
	for tab in FloorView.GOODS:
		var season := FloorView.GOODS.keys().find(tab) % 4
		GameClock.set_time(240 * season + (22 if tab in ["Tavern", "Smithy"] else 10))
		Weather.forced = "rain" if tab == "Harbour" else ""
		trade.visit(tid, tab)
		await _frame(tab)
		assert(trade._interior.visible and not trade._shop.visible)
		assert(Sfx.room_style == tab.to_lower())
		assert(Sfx.has_file("ambience_room_" + Sfx.room_style))
		if Sfx._enabled:
			assert(Sfx._room_player.playing)
			var muted := Sfx.muted
			Sfx.muted = true
			Sfx._process(0.3)
			assert(Sfx._room_player.volume_db == -80.0)
			Sfx.muted = muted
		_check_plan(trade._room_floor)
		_check_routes(trade._room_floor)
		_check_movement(trade._room_floor)
		assert(trade._room_floor.backdrop != null and trade._room_floor.clock > 0)
		assert(trade._room_floor._blocked(Vector2i(7, 3)))
		var use := InputEventAction.new()
		use.action = "interact"
		use.pressed = true
		trade._unhandled_input(use)
		assert(trade._shop.visible and not trade._interior.visible and get_tree().paused)
		trade._back_to_room.pressed.emit()
		assert(trade._interior.visible and not trade._shop.visible)
		_click(trade._room_floor, Vector2(240, 100))
		assert(trade._shop.visible)
		trade._back_to_room.pressed.emit()
		Input.action_press("move_down")
		trade._room_floor._process(0.22)
		Input.action_release("move_down")
		assert(trade._room_floor.feet == GameState.Home.DOOR)
		trade._unhandled_input(use)
		assert(trade._interior == null)
		assert(not get_tree().paused and Sfx.room_style.is_empty())
	trade.visit(tid, "Market")
	assert(trade._shop.visible and trade._interior == null)
	trade.close()
	GameState.player.gold = 2000
	GameState.Almanac.buy_room(tid)
	GameState.player.dog = "Pip"
	GameState.player.dog_home = true
	GameClock.set_time(742)
	trade.visit(tid, "Inn")
	trade._use_room("counter")
	trade.enter_home()
	await _frame("Home")
	assert(Sfx.room_style == "home" and Sfx.has_file("ambience_room_home"))
	var home: FloorView = trade._home.floor_view
	home.room.decor = {str(Vector2i(7, 6)): "bookcase", str(Vector2i(8, 6)): "stool"}
	_check_routes(home)
	_check_movement(home)
	_click(trade._home.floor_view, Vector2(80, 240))
	assert(trade._home.page == "Chest")
	trade._home.leave.emit()
	assert(Sfx.room_style == "inn")
	trade.close()
	_check_expeditions()
	print("Interior checks passed")
	get_tree().quit()


func _check_expeditions() -> void:
	var checked := {}
	for site in GameState.world.sites:
		if not preload("res://src/world/expedition.gd").eligible(site):
			continue
		var island: bool = site.type != "ruin"
		if checked.has(island):
			continue
		var view := preload("res://src/ui/expedition_window.gd").new()
		view.trip.setup(site)
		add_child(view)
		var destinations := [view.trip.CACHE, view.trip.start]
		if island:
			destinations.append_array(view.trip.beacons.keys())
		else:
			destinations.append(view.trip.gate)
		for dest in destinations:
			var steps := [dest]
			if not island:
				# The test chooses the turns. Each actual tower click must stay in one corridor.
				var grid := AStarGrid2D.new()
				grid.region = view.walk.bounds
				grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
				grid.update()
				for y in grid.region.size.y:
					for x in grid.region.size.x:
						var tile := Vector2i(x,y)
						grid.set_point_solid(tile, view._blocked(tile))
				steps = Array(grid.get_id_path(view.feet, dest)).slice(1)
			for step in steps:
				_click(view, view._point(step))
				for i in 600:
					view._process(1.0 / 30.0)
					assert(view.trip.floor_tiles.has(view.feet))
					if view.walk.path.is_empty():
						break
				assert(view.feet == step)
			assert(view.feet == dest and view.walk.path.is_empty())
		checked[island] = true
		remove_child(view)
		view.queue_free()
		get_tree().paused = false
	assert(checked.size() == 2)


func _check_movement(view: FloorView) -> void:
	var start := view.walk.position
	_click(view, Vector2(7.5, 4.5) * 32)
	assert(not view.walk.path.is_empty())
	view._process(0.05)
	var initial := view.walk.velocity.length()
	assert(initial > 0 and initial < view.walk.SPEED)
	Input.action_press("move_right")
	Input.action_press("move_up")
	view._process(0.22)
	Input.action_release("move_right")
	Input.action_release("move_up")
	assert(view.walk.path.is_empty())
	assert(view.walk.position.x > start.x and view.walk.position.y < start.y)
	var speed := view.walk.velocity.length()
	assert(speed > initial and speed <= view.walk.SPEED + 0.001)
	view._process(0.04)
	assert(view.walk.velocity.length() > 0 and view.walk.velocity.length() < speed)
	view._process(0.6)
	assert(view.walk.velocity == Vector2.ZERO)
	_click(view, start * 32)
	for i in 90:
		view._process(1.0 / 60.0)
	assert(view.walk.position.is_equal_approx(start))
	assert(view.feet == Vector2i(7, 8))


func _check_routes(view: FloorView) -> void:
	var walk := view.walk
	var start := walk.position
	for y in range(2, 10):
		for x in range(1, 14):
			var tile := Vector2i(x, y)
			if view._blocked(tile) or tile == GameState.Home.DOOR:
				continue
			var end := Vector2(tile) + Vector2(0.5, 0.5)
			walk.walk_to(end)
			for i in 120:
				walk.advance(1.0 / 20.0, Vector2.ZERO)
				assert(walk._fits(walk.position))
				if walk.path.is_empty():
					break
			assert(walk.position.is_equal_approx(end), "%s stuck %s heading to %s" % [view.service, walk.position, end])
			walk.position = start



func _check_plan(room: FloorView) -> void:
	var queue := [GameState.Home.DOOR]
	var seen := {}
	while not queue.is_empty():
		var tile: Vector2i = queue.pop_back()
		if seen.has(tile) or room._blocked(tile):
			continue
		seen[tile] = true
		for direction in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			queue.append(tile + direction)
	assert(seen.has(room.feet) and seen.has(Vector2i(7, 4)))
	for y in range(2, 10):
		for x in range(1, 14):
			var tile := Vector2i(x, y)
			assert(room._blocked(tile) or seen.has(tile))
	var before := room.clock
	for i in 210:
		room.clock = i * 0.1
		room._browse(0.1)
		for guest in room.visitors:
			assert(seen.has(Vector2i(guest.position / 32)))
	room.clock = before


func _click(view: Control, point: Vector2) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = view.get_global_transform_with_canvas() * point
	click.pressed = true
	get_viewport().push_input(click, true)
	click.pressed = false
	get_viewport().push_input(click, true)


func _frame(tab: String) -> void:
	for i in 5:
		await get_tree().process_frame
	if "--capture" in OS.get_cmdline_user_args():
		await get_tree().create_timer(0.55).timeout
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		image.save_png("res://screenshots/Interior-%s.png" % tab)
