extends Node2D
## Composition root: builds the scene tree in code from GameState and wires systems together.
##
##   Main
##   ├─ ChunkManager (TileMapLayer terrain)
##   ├─ Entities (y-sorted): TownNodes, StructureNodes, Player (+Camera2D), PackFollower, Mobs
##   ├─ StructureLayer (keeps StructureNodes in sync with GameState.structures)
##   ├─ MobSpawner
##   ├─ DayNight (CanvasModulate)
##   ├─ Vignette (CanvasLayer 5: screen darkening, hard at night, eased back by a torch)
##   ├─ UI CanvasLayer 10 (always processes): Hud, TradeWindow, MapWindow, JournalWindow, BuildWindow, StorageWindow,
##   │     InventoryWindow (I), PauseMenu (Esc). The pixel-font theme (UiKit.theme) is merged into Godot's default theme.
##   └─ BuildMode (placement ghost; last child so it sees input before the player)
##
## Command-line options (after `--`), used for screenshots and testing:
##   --new (ignore the save and start a new world)  --seed=N  --hour=H  --town=I (start at the I-th town)  --offset=X,Y (tiles from there)
##   --mobs=N (spawn N mobs nearby)  --open=trade|map|journal|notices|stable|inn|tavern|workshop|traders|build|storage|camp_workshop|pack|menu|settings|controls
##   --build=id@dx,dy+id@dx,dy (place structures, tiles from the player, materials free)  --place=id (enter build mode)
##   --event=id[@I] (start a market event in the start town, or the I-th town, and hear of it)
##   --cmd="tp 100 200;give stone 5" (run console commands)  --zoom=Z (camera zoom; 3 is normal)
##   --torch (give a torch and hold it up)  --walk=left|right|up|down (walking when the shot is taken)  --give=good:qty,...  --transport=id  --gold=N  --shot=/abs/path.png  --frames=N (wait before shot)

var world_node: ChunkManager
var entities: Node2D
var player: Player
var pack: PackFollower
var ground_items: GroundItemLayer
var spawner: MobSpawner
var ui: CanvasLayer
var hud: Hud
var trade: TradeWindow
var map_window: MapWindow
var journal: JournalWindow
var build_window: BuildWindow
var storage_window: StorageWindow
var inventory: InventoryWindow
var pause_menu: PauseMenu
var console: Console
var pedlars: PedlarLayer
var pedlar_window: PedlarWindow
var traders: TraderLayer
var workshop_window: WorkshopWindow
var build_mode: BuildMode
var structure_layer: StructureLayer
var _args: Dictionary = {}
var cam: Camera2D


func _ready() -> void:
	Controls.ensure()
	UiKit.install_theme()
	Settings.load_and_apply()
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
	world_node.prop_parent = entities
	for t in w.towns:
		var tn := TownNode.new()
		tn.setup(t, w)
		entities.add_child(tn)

	player = Player.new()
	entities.add_child(player)
	player.global_position = _start_position()
	player.died.connect(_on_player_died, CONNECT_DEFERRED)
	world_node.focus = player
	pack = PackFollower.new()
	pack.target = player
	entities.add_child(pack)
	cam = Camera2D.new()
	var z := Content.cfg_f("camera.zoom", 3.0)
	cam.zoom = Vector2(z, z)
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 8.0
	player.add_child(cam)

	pedlars = PedlarLayer.new()
	pedlars.entities = entities
	pedlars.player = player
	add_child(pedlars)

	traders = TraderLayer.new()
	traders.entities = entities
	traders.player = player
	add_child(traders)

	ground_items = GroundItemLayer.new()
	add_child(ground_items)
	ground_items.setup(entities, player)

	structure_layer = StructureLayer.new()
	add_child(structure_layer)
	structure_layer.setup(entities)

	spawner = MobSpawner.new()
	add_child(spawner)
	spawner.setup(entities, player)

	add_child(DayNight.new())
	var vignette := Vignette.new()
	vignette.player = player
	add_child(vignette)

	ui = CanvasLayer.new()
	ui.layer = 10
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
	build_window = BuildWindow.new()
	ui.add_child(build_window)
	storage_window = StorageWindow.new()
	ui.add_child(storage_window)
	workshop_window = WorkshopWindow.new()
	ui.add_child(workshop_window)
	inventory = InventoryWindow.new()
	inventory.player = player
	ui.add_child(inventory)
	pause_menu = PauseMenu.new()
	ui.add_child(pause_menu)
	pause_menu.save_requested.connect(func(): SaveSystem.save_game(player.global_position))
	pause_menu.load_requested.connect(_load_game)
	pause_menu.new_game_requested.connect(_new_world)
	pause_menu.quit_requested.connect(_quit)
	pedlar_window = PedlarWindow.new()
	ui.add_child(pedlar_window)
	console = Console.new()
	console.main = self
	ui.add_child(console)
	hud.pack_pressed.connect(func(): if not get_tree().paused: inventory.open())
	hud.menu_pressed.connect(func(): if not get_tree().paused: pause_menu.open())

	build_mode = BuildMode.new()
	build_mode.player = player
	add_child(build_mode)
	build_window.picked.connect(build_mode.start)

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
	hud.context_prompt = build_mode.prompt() if build_mode.is_active() else _structure_prompt()
	if hud.context_prompt == "" and GameState.current_town_id == "":
		hud.context_prompt = Mining.prompt(player.global_position, player.facing)
	var pi := pedlars.near(player.global_position, REACH_PX)
	hud.priority_prompt = "[E] Trade with %s, a travelling pedlar" % Pedlars.name_of(pi) if pi >= 0 else ""


const REACH_PX := 22.0


func _structure_prompt() -> String:
	if GameState.current_town_id != "":
		return ""
	var t := structure_layer.interactable_near(player.global_position, REACH_PX)
	if t == Vector2i.MAX:
		return ""
	var d := GameState.structure_def(t)
	if d.has("storage"):
		return "[E] Open the chest (%d / %d)" % [roundi(GameState.storage_weight(t)), int(GameState.storage_capacity(t))]
	if d.has("workshop"):
		var ws: Dictionary = GameState.structure_at(t).workshop
		Workshops.update(d.workshop, ws)
		return "[E] %s: %s" % [d.name, Workshops.status_text(d.workshop, ws)]
	if d.has("fuel_good"):
		var fuel := str(Content.get_entry("goods", str(d.fuel_good)).get("name", "")).to_lower()
		if GameState.is_lit(t):
			return "[E] Feed the fire (1 %s, %.1f h left; you have %d)" % [fuel, GameState.fuel_hours_left(t), GameState.cargo_qty(str(d.fuel_good))]
		return "[E] Relight the fire (1 %s; you have %d)" % [fuel, GameState.cargo_qty(str(d.fuel_good))]
	if d.get("rest", false):
		return "[E] Sleep in the tent until morning"
	return ""


func _interact_structure() -> bool:
	var t := structure_layer.interactable_near(player.global_position, REACH_PX)
	if t == Vector2i.MAX:
		return false
	var d := GameState.structure_def(t)
	if d.has("storage"):
		storage_window.open(t)
	elif d.has("workshop"):
		workshop_window.open(t)
	elif d.has("fuel_good"):
		var was_lit := GameState.is_lit(t)
		var why := GameState.feed_fire(t)
		Events.message.emit(why if why != "" else ("The fire burns higher: %.1f hours of fuel." % GameState.fuel_hours_left(t) if was_lit else "The fire catches again."))
	elif d.get("rest", false):
		var threatened := false
		for m in get_tree().get_nodes_in_group("mobs"):
			if m.state == Mob.State.CHASE:
				threatened = true
		var why := GameState.rest_in_tent(t, threatened)
		if why != "":
			Events.message.emit(why)
		else:
			for m in get_tree().get_nodes_in_group("mobs"):
				m.queue_free()
			Events.message.emit("You sleep by the fire and wake rested. %s." % GameClock.time_string())
	return true


func _update_town_presence() -> void:
	var w := GameState.world
	var near := w.nearest_town(player.global_position)
	var inside := ""
	if not near.is_empty() and near.distance < w.town_radius_px(near.town):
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
	if event.is_action_pressed("console") and not get_tree().paused:
		console.open()
	elif event.is_action_pressed("interact") and pedlars.near(player.global_position, REACH_PX) >= 0:
		pedlar_window.open(pedlars.near(player.global_position, REACH_PX))
	elif event.is_action_pressed("interact") and GameState.current_town_id != "":
		trade.open(GameState.current_town_id)
	elif event.is_action_pressed("interact") and not build_mode.is_active() and _interact_structure():
		pass
	elif event.is_action_pressed("build"):
		build_window.open()
	elif event.is_action_pressed("map"):
		map_window.open(player.global_position)
	elif event.is_action_pressed("journal"):
		journal.open(player.global_position)
	elif event.is_action_pressed("inventory"):
		inventory.open()
	elif event.is_action_pressed("ui_cancel"):
		pause_menu.open()
	elif event.is_action_pressed("save"):
		SaveSystem.save_game(player.global_position)
	elif event.is_action_pressed("mute"):
		Sfx.toggle_mute()
	elif event.is_action_pressed("load"):
		_load_game()
	else:
		return
	get_viewport().set_input_as_handled()


## Move the player instantly (console tp): drops any click path, snaps camera, pack and terrain.
func teleport(pos: Vector2) -> void:
	player.global_position = pos
	player.cancel_path()
	cam.reset_smoothing()
	pack.snap()
	world_node.update_center(pos, true)
	_update_town_presence()


func _load_game() -> void:
	if SaveSystem.load_game():
		get_tree().paused = false
		get_tree().reload_current_scene()
	else:
		Events.message.emit("There's no save to load yet.")


func _new_world() -> void:
	get_tree().paused = false
	GameState.new_game(-1)
	get_tree().reload_current_scene()


func _quit(save_first: bool) -> void:
	if save_first:
		SaveSystem.save_game(player.global_position, false)
	get_tree().quit()


func _on_player_died() -> void:
	GameState.handle_death()
	for m in get_tree().get_nodes_in_group("mobs"):
		m.queue_free()
	var tid := str(GameState.player.last_town)
	player.global_position = GameState.world.town_position(tid) + Vector2(0, 24)
	player.stamina = Content.cfg_f("player.stamina_max", 100.0)
	player.cancel_path()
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
	if _args.has("cmd"):
		for c in str(_args.cmd).split(";"):
			print("cmd %s: %s" % [c, console.run(c)])
	if _args.has("zoom"):
		cam.zoom = Vector2.ONE * float(_args.zoom)
	if _args.has("hour"):
		GameClock.set_time((GameClock.day() - 1) * 24.0 + float(_args.hour))
	if _args.has("gold"):
		GameState.player.gold = int(_args.gold)
	if _args.has("give"):
		for pair in str(_args.give).split(","):
			var gq := pair.split(":")
			GameState.add_cargo(gq[0], int(gq[1]) if gq.size() > 1 else 1)
	if _args.has("torch"):
		GameState.add_cargo("torch", 1)
		GameState.player.torch_lit = true
	if _args.has("transport"):
		GameState.player.transport = str(_args.transport)
		Events.transport_changed.emit(GameState.transport_id())
	if _args.has("build"):
		var pt := w.tile_of(player.global_position + Vector2(0, -3))
		for spec in str(_args.build).split("+"):
			var parts := spec.split("@")
			var off := parts[1].split(",") if parts.size() > 1 else PackedStringArray(["0", "1"])
			var cost: Dictionary = Content.get_entry("structures", parts[0]).get("cost", {})
			for g in cost:
				GameState.add_cargo(g, int(cost[g]))
			var why := GameState.build(parts[0], pt + Vector2i(int(off[0]), int(off[1])))
			if why != "":
				print("--build %s: %s" % [spec, why])
	if _args.has("event"):
		var parts := str(_args.event).split("@")
		var tid: String = w.nearest_town(player.global_position).town.id if parts.size() < 2 else w.towns[int(parts[1])].id
		var ev := {"uid": str(9000 + GameState.market_events.active.size()), "id": parts[0], "town_id": tid,
			"goods": GameState.market_events._goods_for(Content.get_entry("market_events", parts[0]), GameState.markets[tid]),
			"start_day": GameClock.day(), "end_day": GameClock.day() + 4}
		if not Content.get_entry("market_events", parts[0]).get("all_goods", false):
			ev.goods = ev.goods.slice(0, 1)
		if ev.goods.is_empty():
			print("--event %s: no goods fit %s" % [parts[0], tid])
		else:
			GameState.market_events.start_event(ev)
			GameState.market_events.heard[ev.uid] = true
	if _args.has("place"):
		build_mode.start(str(_args.place))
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
	if _args.has("walk"):
		Input.action_press("move_" + str(_args.walk))
	for i in int(_args.get("frames", "30")):
		await get_tree().process_frame
	match str(_args.get("open", "")):
		"trade", "notices", "inn", "stable", "tavern", "workshop", "traders":
			var tid := GameState.current_town_id
			if tid == "":
				tid = w.nearest_town(player.global_position).town.id
			trade.open(tid)
			trade._tabs.current_tab = {"trade": 0, "notices": 1, "stable": 2, "inn": 3, "tavern": 4, "workshop": 5, "traders": 6}[str(_args.open)]
		"map":
			map_window.open(player.global_position)
		"journal":
			journal.open(player.global_position)
		"build":
			build_window.open()
		"pack":
			inventory.open()
		"menu", "settings", "controls":
			pause_menu.open()
			if str(_args.open) == "settings":
				pause_menu._show_settings()
			elif str(_args.open) == "controls":
				pause_menu._show_controls()
		"pedlar":
			var pi := pedlars.near(player.global_position, 80.0)
			if pi >= 0:
				pedlar_window.open(pi)
		"storage", "camp_workshop":
			var st := structure_layer.interactable_near(player.global_position, 64.0)
			if st != Vector2i.MAX:
				if GameState.structure_at(st).has("workshop"):
					workshop_window.open(st)
				else:
					storage_window.open(st)
	for i in 8:
		await get_tree().process_frame
	print("props shown: %d, chunks: %d, fps: %d" % [world_node.prop_count(), world_node.loaded_count(), Engine.get_frames_per_second()])
	var img := get_viewport().get_texture().get_image()
	img.save_png(str(_args.shot))
	print("screenshot saved: ", _args.shot)
	get_tree().quit()
