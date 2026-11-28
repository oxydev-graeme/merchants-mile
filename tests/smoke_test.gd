extends Node
## Runs the real main scene headless for a few seconds of simulated play and checks the
## systems hold together: chunk streaming, night spawning, chasing, death/respawn, save/load.
## Run: tools/test.sh (runs this after the unit tests) or
##      godot --headless --path . res://tests/smoke_test.tscn

var _fail := 0


func check(cond: bool, msg: String) -> void:
	if not cond:
		_fail += 1
		printerr("  FAIL: " + msg)
	else:
		print("  ok: " + msg)


func _ready() -> void:
	SaveSystem.save_path = "user://test_save.json"
	GameState.new_game(777)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _frames(5)
	var player: Player = main.player
	var w := GameState.world
	check(main.world_node.loaded_count() >= 49, "chunks loaded around player (%d)" % main.world_node.loaded_count())
	check(GameState.current_town_id != "", "player starts inside a town")
	var here := Vector2(w.town_by_id[GameState.current_town_id].tile)
	var unheard := GameState.market_events.active.filter(func(e):
		return Vector2(w.town_by_id[e.town_id].tile).distance_to(here) <= Content.cfg_f("market_events.news_radius_tiles", 700.0) and not GameState.market_events.is_heard(e))
	check(unheard.is_empty(), "news from nearby towns is heard on arrival (%d of %d unheard)" % [unheard.size(), GameState.market_events.active.size()])

	# Night on the open road: mobs should appear.
	GameClock.set_time(23.0)
	player.global_position += Vector2(0, 20 * w.tile_size)
	var spawned := 0
	for i in 40:
		if main.spawner.try_spawn(4.0, 8.0):
			spawned += 1
	check(spawned > 0, "night mobs spawn away from town (%d)" % spawned)
	Input.action_press("move_right")
	await _seconds(2.0)
	Input.action_release("move_right")
	check(GameState.current_town_id == "", "player left town")
	var chasing := 0
	for m in get_tree().get_nodes_in_group("mobs"):
		if m.state == Mob.State.CHASE:
			chasing += 1
	check(chasing > 0, "some mobs chase the player at night (%d)" % chasing)

	# Death: cargo lost, back in last town, morning.
	for m in get_tree().get_nodes_in_group("mobs"):
		m.queue_free()
	player.set("_invuln", 0.0)
	GameState.add_cargo("grain", 5)
	player.take_damage(9999, Vector2.RIGHT)
	await _frames(3)
	check(GameState.cargo_qty("grain") == 0, "cargo lost on death")
	check(GameState.health() == GameState.health_max(), "health restored after death")
	check(not GameClock.is_night(), "wakes up in daylight")
	await _frames(3)
	check(GameState.current_town_id != "", "respawned in a town")

	# Pack animal: appears, follows the player, keeps its distance.
	GameState.player.transport = "pack_mule"
	Events.transport_changed.emit("pack_mule")
	check(main.pack.visible, "pack animal shown after buying one")
	player.global_position += Vector2(0, 14 * w.tile_size)  # out of town
	main.pack.snap()
	Input.action_press("move_down")
	await _seconds(1.5)
	Input.action_release("move_down")
	var gap: float = main.pack.global_position.distance_to(player.global_position)
	check(gap > 6.0 and gap < 30.0, "pack animal trails the player (%.1f px)" % gap)
	GameState.player.transport = ""
	Events.transport_changed.emit("")
	check(not main.pack.visible, "pack animal hidden on foot")

	# Base building: a fire out in the wild keeps a mob out; a palisade is solid.
	GameClock.set_time(GameClock.total_hours + GameState.hours_until_wake() + 15.0)  # 22:00
	for m in get_tree().get_nodes_in_group("mobs"):
		m.queue_free()
	player.global_position += Vector2(0, 10 * w.tile_size)
	await _frames(2)
	var pt := w.tile_of(player.global_position)
	var fire := Vector2i.MAX
	for r in range(1, 6):
		for d in [Vector2i(r, 0), Vector2i(-r, 0), Vector2i(0, r), Vector2i(0, -r)]:
			if fire == Vector2i.MAX and GameState.build_blocker("campfire", pt + d).begins_with("You need"):
				fire = pt + d
	check(fire != Vector2i.MAX, "found a tile for a campfire")
	GameState.add_cargo("timber", 2)
	GameState.build("campfire", fire)
	await _frames(2)
	check(main.structure_layer.node_count() == 1, "structure node created")
	player.global_position = w.tile_center(fire) + Vector2(0, 20)
	var mob: Mob = null
	for i in 200:
		mob = main.spawner.try_spawn(2.0, 2.5)
		if mob:
			break
	check(mob == null, "nothing spawns beside a lit fire")
	var spot := w.tile_center(fire) + Vector2(40, 0)
	mob = Mob.new()
	mob.setup("wolf")
	mob.position = spot
	main.entities.add_child(mob)
	await _seconds(1.0)
	check(mob.global_position.distance_to(w.tile_center(fire)) > 80.0, "a wolf is driven out of the firelight (%.0f px)" % mob.global_position.distance_to(w.tile_center(fire)))
	check(GameState.health() == GameState.health_max(), "safe by the fire")
	mob.queue_free()
	GameState.dismantle(fire)
	await _frames(2)
	check(main.structure_layer.node_count() == 0, "structure node removed")

	# Save and load round trip through the real scene.
	GameState.add_gold(123)
	var gold := GameState.gold()
	check(SaveSystem.save_game(player.global_position), "saved")
	GameState.add_gold(-50)
	check(SaveSystem.load_game(), "loaded")
	check(GameState.gold() == gold, "gold restored from save file")

	print("smoke: %d failures" % _fail)
	get_tree().quit(1 if _fail > 0 else 0)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _seconds(s: float) -> void:
	await get_tree().create_timer(s).timeout
