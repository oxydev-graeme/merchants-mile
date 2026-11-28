extends Node2D
## Composition root: builds the scene tree in code from GameState and wires systems together.
##
##   Main
##   ├─ ChunkManager (TileMapLayer terrain)
##   ├─ Entities (y-sorted): TownNodes, Player (+Camera2D), PackFollower, Mobs
##   ├─ MobSpawner
##   ├─ DayNight (CanvasModulate)
##   └─ UI CanvasLayer (always processes): Hud, TradeWindow, MapWindow, JournalWindow
##
## Command-line options (after `--`), used for screenshots and testing:
##   --new (ignore the save and start a new world)  --seed=N  --hour=H  --town=I (start at the I-th town)  --offset=X,Y (tiles from there)
##   --mobs=N (spawn N mobs nearby)  --open=trade|map|journal|notices|stable|inn
##   --give=good:qty,...  --transport=id  --gold=N  --shot=/abs/path.png  --frames=N (wait before shot)

var world_node: ChunkManager
var entities: Node2D
var player: Player
var pack: PackFollower
var spawner: MobSpawner
var ui: CanvasLayer
var hud: Hud
var trade: TradeWindow
var map_window: MapWindow
var journal: JournalWindow
var _args: Dictionary = {}
var cam: Camera2D


func _ready() -> void:
	Controls.ensure()
	_args = _parse_args()
	if not GameState.has_game():
		# Continue the saved game on launch unless told otherwise.
		var fresh_requested := _args.has("seed") or _args.has("new") or _args.has("shot")
		if fresh_requested or not SaveSystem.has_save() or not SaveSystem.load_game():
			GameState.new_game(int(_args.get("seed", "-1")))
		else:
			Events.message.emit.call_deferred("Welcome back. Your game was loaded (start fresh with --new).")
	var w := GameState.world

	world_node = ChunkManager.new()
	add_child(world_node)
	world_node.setup(w)

	entities = Node2D.new()
	entities.name = "Entities"
	entities.y_sort_enabled = true
	add_child(entities)
	for t in w.towns:
		var tn := TownNode.new()
		tn.setup(t, w)
		entities.add_child(tn)

	player = Player.new()
	entities.add_child(player)
	player.global_position = _start_position()
	player.died.connect(_on_player_died, CONNECT_DEFERRED)
	pack = PackFollower.new()
	pack.target = player
	entities.add_child(pack)
	cam = Camera2D.new()
	var z := Content.cfg_f("camera.zoom", 3.0)
	cam.zoom = Vector2(z, z)
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 8.0
	player.add_child(cam)

	spawner = MobSpawner.new()
	add_child(spawner)
	spawner.setup(entities, player)

	add_child(DayNight.new())

	ui = CanvasLayer.new()
	ui.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ui)
	hud = Hud.new()
	hud.player = player
	ui.add_child(hud)
	trade = TradeWindow.new()
	ui.add_child(trade)
	map_window = MapWindow.new()
	ui.add_child(map_window)
	journal = JournalWindow.new()
	ui.add_child(journal)

	world_node.update_center(player.global_position, true)
	var fresh := GameState.visited.is_empty()
	_update_town_presence()
	if fresh:
		Events.message.emit("You arrive in %s with %d gold and an empty pack. Buy low, sell high, and mind the night." % [GameState.town_name(GameState.current_town_id), GameState.gold()])
	if not Content.errors.is_empty():
		Events.message.emit("Content has %d errors; see the debugger output." % Content.errors.size())
	_run_debug_args()


func _start_position() -> Vector2:
	var w := GameState.world
	var pos: Array = GameState.player.get("pos", [])
	if pos.size() == 2:
		return Vector2(float(pos[0]), float(pos[1]))
	var tid := str(GameState.player.get("last_town", w.towns[0].id))
	return w.town_position(tid) + Vector2(0, 24)


func _process(_delta: float) -> void:
	world_node.update_center(player.global_position)
	_update_town_presence()


func _update_town_presence() -> void:
	var w := GameState.world
	var near := w.nearest_town(player.global_position)
	var inside := ""
	if not near.is_empty() and near.distance < Content.cfg_f("world.town_safe_radius", 9.0) * w.tile_size:
		inside = near.town.id
	if inside == GameState.current_town_id:
		return
	var left := GameState.current_town_id
	GameState.current_town_id = inside
	if left != "":
		Events.player_left_town.emit(left)
	if inside != "":
		var first := not GameState.visited.has(inside)
		GameState.visited[inside] = true
		GameState.player.last_town = inside
		Events.player_entered_town.emit(inside)
		if not _args.has("shot"):
			SaveSystem.save_game(player.global_position, false)  # autosave on arrival
		Events.message.emit("%s %s, a %s." % ["You discover" if first else "You enter", GameState.town_name(inside), GameState.town_type_name(inside).to_lower()])


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and GameState.current_town_id != "":
		trade.open(GameState.current_town_id)
	elif event.is_action_pressed("map"):
		map_window.open(player.global_position)
	elif event.is_action_pressed("journal"):
		journal.open()
	elif event.is_action_pressed("save"):
		SaveSystem.save_game(player.global_position)
	elif event.is_action_pressed("mute"):
		Sfx.toggle_mute()
	elif event.is_action_pressed("load"):
		if SaveSystem.load_game():
			get_tree().reload_current_scene()
	else:
		return
	get_viewport().set_input_as_handled()


func _on_player_died() -> void:
	GameState.handle_death()
	for m in get_tree().get_nodes_in_group("mobs"):
		m.queue_free()
	var tid := str(GameState.player.last_town)
	player.global_position = GameState.world.town_position(tid) + Vector2(0, 24)
	player.stamina = Content.cfg_f("player.stamina_max", 100.0)
	cam.reset_smoothing()
	pack.snap()
	GameClock.skip_to_hour(Content.cfg_f("time.wake_hour", 7.0))
	Events.message.emit("You were found unconscious and carried to %s. Your cargo is gone." % GameState.town_name(tid))


# --- Debug / screenshot support ------------------------------------------------------

func _parse_args() -> Dictionary:
	var out := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		out[kv[0]] = kv[1] if kv.size() > 1 else "true"
	return out


func _run_debug_args() -> void:
	if _args.is_empty():
		return
	var w := GameState.world
	if _args.has("town"):
		var t: Dictionary = w.towns[clampi(int(_args.town), 0, w.towns.size() - 1)]
		player.global_position = w.town_position(t.id) + Vector2(0, 24)
	if _args.has("offset"):
		var o: PackedStringArray = str(_args.offset).split(",")
		player.global_position += Vector2(float(o[0]), float(o[1])) * w.tile_size
	if _args.has("hour"):
		GameClock.set_time((GameClock.day() - 1) * 24.0 + float(_args.hour))
	if _args.has("gold"):
		GameState.player.gold = int(_args.gold)
	if _args.has("give"):
		for pair in str(_args.give).split(","):
			var gq := pair.split(":")
			GameState.add_cargo(gq[0], int(gq[1]) if gq.size() > 1 else 1)
	if _args.has("transport"):
		GameState.player.transport = str(_args.transport)
		Events.transport_changed.emit(GameState.transport_id())
	cam.reset_smoothing()
	pack.snap()
	world_node.update_center(player.global_position, true)
	_update_town_presence()
	if _args.has("mobs"):
		var n := int(_args.mobs)
		var tries := 0
		while n > 0 and tries < 500:
			tries += 1
			if spawner.try_spawn(3.0, 7.0):
				n -= 1
	if not _args.has("shot"):
		return
	for i in int(_args.get("frames", "30")):
		await get_tree().process_frame
	match str(_args.get("open", "")):
		"trade", "notices", "inn", "stable":
			var tid := GameState.current_town_id
			if tid == "":
				tid = w.nearest_town(player.global_position).town.id
			trade.open(tid)
			trade._tabs.current_tab = {"trade": 0, "notices": 1, "stable": 2, "inn": 3}[str(_args.open)]
		"map":
			map_window.open(player.global_position)
		"journal":
			journal.open()
	for i in 8:
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(str(_args.shot))
	print("screenshot saved: ", _args.shot)
	get_tree().quit()
