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

	var town_id := GameState.current_town_id
	GameState.record_prices(town_id)
	main.journal.open(player.global_position)
	main.journal._show_ledger()
	check(main.journal._list.get_child(-1) is GridContainer, "journal has remembered price table")
	main.journal._good_id = "cloth"
	main.journal._show_ledger()
	check(main.journal._list.get_child(-1).get_child_count() >= 10, "cloth comparison lists known quotes")
	main.journal.close()
	var energy := player.stamina
	player.dodge(Vector2.RIGHT)
	player.dodge(Vector2.RIGHT)
	check(player.stamina == energy - 25 and player._invuln > 0, "dodge has stamina cost and cooldown")
	player._dodge_left = 0.0
	player.stamina = energy

	# Night on the open road: mobs should appear.
	GameClock.set_time(23.0)
	# Well clear of the town's safe zone (its streets can reach 25+ tiles out).
	var away := w.tile_of(player.global_position + Vector2(0, w.town_radius_px(w.town_by_id[GameState.current_town_id]) + 30 * w.tile_size))
	main.teleport(w.tile_center(Console.nearest_walkable(w, away, 30)))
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
	var walked_to := player.global_position  # the later checks were tuned for this spot
	# Then the slowest one: it must glide every tick, not stop and lurch.
	GameState.player.transport = "ox_wagon"
	Events.transport_changed.emit("ox_wagon")
	await _seconds(0.5)
	await get_tree().physics_frame
	var stalls := 0
	var last: Vector2 = main.pack.global_position
	for i in 60:
		await get_tree().physics_frame
		if main.pack.global_position.distance_to(last) < 0.01:
			stalls += 1
		last = main.pack.global_position
	Input.action_release("move_down")
	check(stalls == 0, "the ox wagon moves smoothly behind you (%d stalled ticks of 60)" % stalls)
	var gap: float = main.pack.global_position.distance_to(player.global_position)
	check(gap > 6.0 and gap < 30.0, "pack animal trails the player (%.1f px)" % gap)
	player.global_position = walked_to
	GameState.player.transport = ""
	Events.transport_changed.emit("")
	check(not main.pack.visible, "pack animal hidden on foot")

	# Things on the ground fly to you; a felled tree topples instead of vanishing.
	var here_pos: Vector2 = player.global_position
	var grain0 := GameState.cargo_qty("grain")
	GameState.drop_on_ground("grain", 2, here_pos + Vector2(20, 0), here_pos + Vector2(30, 0))
	await _frames(2)
	check(main.ground_items.node_count() == 1, "a dropped item shows on the ground")
	await _seconds(1.0)
	check(GameState.cargo_qty("grain") == grain0 + 2 and GameState.ground.is_empty(), "it flies into your pack")
	check(main.ground_items.node_count() == 0, "and its sprite is gone")
	GameState.drop_on_ground("grain", 1, here_pos + Vector2(400, 0))
	await _seconds(0.6)
	check(GameState.ground.size() == 1, "things far away stay put")
	GameState.ground.clear()
	var felled := false
	for c in main.world_node._props:
		for pn in main.world_node._props[c]:
			if not felled:  # the start is a desert town: any loaded prop will do for the view
				Events.tree_felled.emit(pn.info.anchor, 1.0)
				felled = true
	await _frames(2)
	var falling: Array = main.entities.get_children().filter(func(n): return n is FallingTree)
	check(felled and falling.size() == 1, "a felled tree topples (a FallingTree runs)")
	await _seconds(0.5)
	check(falling[0].rotation_degrees > 20.0 if not falling.is_empty() else false, "and is part way over")
	await _seconds(2.0)
	check(main.entities.get_children().filter(func(n): return n is FallingTree).is_empty(), "then fades away")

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
	# Put the wolf on the side of the fire with open ground to run into (a tree or rock behind it
	# would pin it in place and test the scenery, not the fire).
	var wolf_dir := Vector2(1, 0)
	for dir in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		var open := true
		for k in range(2, 8):
			var tt := fire + Vector2i(dir * k)
			open = open and w.is_walkable(tt) and w.is_walkable(tt + Vector2i(int(dir.y), int(dir.x))) and GameState.structure_at(tt).is_empty()
		if open:
			wolf_dir = dir
			break
	var spot := w.tile_center(fire) + wolf_dir * 40.0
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

	# Eased movement: a fraction of a second after pressing a key you aren't at full speed yet.
	player.global_position = w.tile_center(fire) - Player.FEET_OFFSET
	await _frames(2)
	Input.action_press("move_left")
	await _frames(2)
	var early: float = player.get("_move").length()
	await _seconds(0.5)
	var cruise: float = player.get("_move").length()
	Input.action_release("move_left")
	check(early < cruise * 0.6 and cruise > 40.0, "walking eases up to speed (%.0f -> %.0f px/s)" % [early, cruise])
	await _seconds(0.6)
	check(player.get("_move").length() < 1.0, "and eases to a stop")

	# Click to walk: a few tiles away round any obstacles.
	var dest := Vector2.INF
	var ft := w.tile_of(player.global_position + Player.FEET_OFFSET)
	for r in range(4, 8):
		for d in [Vector2i(r, 0), Vector2i(-r, 0), Vector2i(0, r), Vector2i(0, -r)]:
			if dest == Vector2.INF and not Pathfinder.find_path(player.global_position, w.tile_center(ft + d) - Player.FEET_OFFSET).is_empty():
				dest = w.tile_center(ft + d) - Player.FEET_OFFSET
	check(dest != Vector2.INF, "found somewhere to click")
	player.click_at(dest)
	check(not player.path.is_empty(), "a click plans a path")
	for i in 60:
		for m in get_tree().get_nodes_in_group("mobs"):  # a stray daytime mob can knock us off course
			m.queue_free()
		await _seconds(0.1)
		if player.path.is_empty():
			break
	check(player.global_position.distance_to(dest) < 3.0, "click-walked to the spot (%.1f px off)" % player.global_position.distance_to(dest))
	player.click_at(dest + Vector2(40, 0))
	var planned := not player.path.is_empty()
	Input.action_press("move_up")
	await _seconds(0.1)
	Input.action_release("move_up")
	check(planned and player.path.is_empty(), "a movement key cancels a click path")

	# Clicking a town building or a townsperson walks up to them and opens their window.
	player.god_mode = true
	for m in get_tree().get_nodes_in_group("mobs"):
		m.queue_free()
	var town: Dictionary = w.town_by_id[GameState.player.last_town]
	var stall := {}
	for s in TownNode.services(town):
		if s.tab == "Market":
			stall = s
	check(not stall.is_empty(), "the town has a market stall")
	if not stall.is_empty():
		var sr: Rect2 = stall.rect
		main.teleport(Vector2(sr.get_center().x, sr.end.y + 4.0) + Vector2(0, 40))
		await _frames(2)
		check(not main.use_at(sr.get_center()).is_empty(), "the stall is clickable")
		player.click_at(sr.get_center())
		check(sr.has_point(player._marker.global_position), "building marker stays on its sprite")
		for i in 60:
			for m in get_tree().get_nodes_in_group("mobs"):
				m.queue_free()
			await _seconds(0.1)
			if main.trade.visible:
				break
		check(main.trade.visible, "clicking the market stall walks you there and opens the market")
		# Market buttons never move or change their labels when a trade changes the numbers.
		if main.trade.visible and not main.trade._rows.is_empty():
			await _frames(2)
			check(main.trade._grid.visible and main.trade._cells.cloth[0].visible, "empty search shows goods")
			main.trade._search.text = "CloTh"
			main.trade._filter_market()
			check(main.trade._cells.cloth[0].visible and not main.trade._cells.grain[0].visible, "search matches cloth only")
			main.trade._search.text = "unobtainium"
			main.trade._filter_market()
			check(main.trade._empty.visible, "no results hint")
			main.trade._reset_market()
			main.trade._order.select(2)
			main.trade._filter_market()
			var market: Market = GameState.markets[main.trade.town_id]
			var sorted_ids: Array = main.trade._rows.keys()
			sorted_ids.sort_custom(func(a,b): return main.trade._cells[a][0].get_index() < main.trade._cells[b][0].get_index())
			check(market.buy_price(sorted_ids[0]) < market.buy_price(sorted_ids[-1]), "sort by buy price")
			main.trade._reset_market()
			await _frames(2)
			var snap := func() -> Array:
				var out: Array = []
				for g in main.trade._rows:
					for k in ["buy", "buy_max", "sell", "sell_all"]:
						var b: Button = main.trade._rows[g][k]
						out.append([b.text, b.get_global_rect()])
				return out
			var before: Array = snap.call()
			var g0: String = main.trade._rows.keys()[0]
			GameState.player.gold = 5000
			GameState.buy(main.trade.town_id, g0, 9999)
			await _frames(3)
			var mid: Array = snap.call()
			GameState.sell(main.trade.town_id, g0, 9999)
			await _frames(3)
			check(before == mid and mid == snap.call(), "market buttons keep their place and labels through a trade")
			main.trade._hover = [g0, "max"]
			main.trade._show_quote()
			check(main.trade._hint.text.begins_with("Buy as many"), "hovering Max explains it in the footer: " + main.trade._hint.text)
			main.trade._hover = []
		main.trade.close()
		main.journal.open(player.global_position)
		main.journal._show_accounts()
		var book: Node = main.journal._list.get_child(0)
		check(book._body.get_child_count() >= 4, "accounts rendered")
		book._good = "grain"
		book._draw_page()
		main.journal.close()
		await _frames(2)
	var vil: Villager = null
	for v in get_tree().get_nodes_in_group("villagers"):
		if (v as Villager).town_id == town.id and (v as Villager).available() and vil == null:
			vil = v
	if vil:
		main.teleport(vil.global_position + Vector2(30, 0))
		await _frames(2)
		player.click_at(vil.global_position + Vector2(0, -10))
		for i in 60:
			for m in get_tree().get_nodes_in_group("mobs"):
				m.queue_free()
			await _seconds(0.1)
			if main.talk_window.visible:
				break
		check(main.talk_window.visible, "clicking a townsperson walks up and talks to them")
		Errands._record(vil.town_id, vil.index, "You delivered my letter.")
		main.talk_window._ordinary_talk()
		var buttons: HBoxContainer = main.talk_window._buttons
		for button in buttons.get_children():
			if button.text == "Promise":
				button.pressed.emit()
				break
		check(buttons.get_child(0).text == "I promise", "friend previews promise")
		buttons.get_child(0).pressed.emit()
		await _frames(2)
		var friend := Errands.memory(vil.town_id, vil.index)
		check(GameState.Community.Promises.status(friend) == "open", "accept promise through dialogue")
		main.talk_window.close()
		main.journal._show_public()
		check(main.journal._list.get_children().any(func(row): return row is Label and row.text.contains("by the end of day")), "Community lists promise deadline")
		main.journal.close()
		await _frames(2)
	player.god_mode = false

	# Torch: only with one in your pack; lights up and makes creatures see you from further.
	GameState.player.torch_lit = false
	player.toggle_torch()
	check(not player.torch_held(), "no torch without one in your pack")
	# A leftover mob could kill us mid-check (death is handled deferred and empties the pack).
	player.god_mode = true
	GameState.heal(9999)
	for m in get_tree().get_nodes_in_group("mobs"):
		m.queue_free()
	await _frames(2)
	GameState.player.cargo = {}  # earlier steps can leave the pack too full for even a torch
	GameState.add_cargo("torch", 1)
	player.toggle_torch()
	# Torch visibility is updated on physics ticks, independently of rendering.
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(player.torch_held() and player.get("_torch").visible, "holding a lit torch")
	check(player.get("_torch_light").energy > 0.5, "the torch lights the night")
	GameState.remove_cargo("torch", GameState.cargo_qty("torch"))
	await _seconds(0.1)
	check(not player.torch_held() and not player.get("_torch").visible, "selling your last torch puts it out (held %s, shown %s, have %d)" % [player.torch_held(), player.get("_torch").visible, GameState.cargo_qty("torch")])

	player.god_mode = false

	# Pack window: lists cargo, drops goods, closes on I.
	GameState.add_cargo("grain", 3)
	main.inventory.open()
	await _frames(2)
	check(get_tree().paused and main.inventory.visible, "the Pack opens and pauses the game")
	var slots: int = main.inventory._grid.get_child_count()
	check(slots >= InventoryWindow.MIN_SLOTS, "the Pack shows a grid of slots (%d)" % slots)
	main.inventory._selected = "grain"
	main.inventory._drop(1)
	check(GameState.cargo_qty("grain") == 2, "dropping one grain from the Pack")
	main.inventory._drop_all()
	check(GameState.cargo_qty("grain") == 2, "drop all asks first")
	main.inventory._drop_all()
	check(GameState.cargo_qty("grain") == 0, "then drops them all")
	main.inventory.close()
	check(not get_tree().paused, "closing the Pack unpauses")

	# Pause menu and settings.
	main.pause_menu.open()
	await _frames(2)
	check(get_tree().paused and main.pause_menu.visible, "the menu opens and pauses")
	var outside := InputEventMouseButton.new()
	outside.button_index = MOUSE_BUTTON_LEFT
	var panel_rect: Rect2 = main.pause_menu._panel.get_global_rect()
	outside.position = panel_rect.get_center()
	outside.pressed = true
	main.pause_menu._input(outside)
	check(main.pause_menu.visible and get_tree().paused, "inside click leaves pause menu open")
	# The headless viewport can be smaller than the dialog.
	outside.position = panel_rect.position - Vector2(3, 3)
	main.pause_menu._input(outside)
	check(not main.pause_menu.visible and not get_tree().paused, "click outside resumes")
	main.pause_menu.open()
	main.pause_menu._show_settings()
	var before := float(Settings.get_value("sfx_volume"))
	Settings.set_value("sfx_volume", 0.4)
	check(is_equal_approx(Sfx.sfx_volume, 0.4), "the volume setting reaches Sfx")
	Settings.load_and_apply()
	check(is_equal_approx(float(Settings.get_value("sfx_volume")), 0.4), "settings persist to disk")
	Settings.set_value("sfx_volume", before)
	main.pause_menu.close()
	check(not get_tree().paused, "resuming unpauses")
	check(UiKit.font() is FontFile and (UiKit.font() as FontFile).fixed_size == UiKit.FONT_PX, "the pixel font loaded")

	# Debug console.
	main.console.open()
	check(get_tree().paused and main.console.visible, "the console opens and pauses")
	var w2: WorldModel = GameState.world
	var far: Dictionary = w2.towns[w2.towns.size() - 1]
	var out: String = main.console.run("tp " + str(far.name).to_lower())
	check(out.begins_with("Teleported"), "tp by town name (any case): " + out)
	check(player.global_position.distance_to(w2.town_position(far.id)) < 64.0, "tp lands at the town")
	var tp_from := w2.tile_of(player.global_position)
	main.console.run("tp +20 +0")
	var moved := w2.tile_of(player.global_position)
	check(moved.distance_to(Vector2(tp_from + Vector2i(20, 0))) < 10.0, "tp relative moves ~20 tiles (%s -> %s)" % [tp_from, moved])
	main.console.run("tp 1 1")
	check(w2.is_walkable(w2.tile_of(player.global_position)), "tp into the sea finds dry land or refuses")
	main.console.run("give salt 3")
	check(GameState.cargo_qty("salt") >= 3, "console give")
	check(main.console.run("nonsense").begins_with("Unknown"), "unknown commands say so")
	# A place in the wild: walk up, search it with E.
	out = main.console.run("find abandoned_camp")
	check(out.begins_with("Teleported"), "find a site: " + out)
	var site: Dictionary = {}
	for s in w2.sites:
		if site.is_empty() or Sites.base_of(s).distance_to(player.global_position) < Sites.base_of(site).distance_to(player.global_position):
			site = s
	main.console.close()
	main.teleport(Sites.base_of(site) + Vector2(0, 8))
	await _frames(3)
	check(main.entities.has_node("Site_" + str(site.id)), "the site is in the world")
	check(main.hud.context_prompt.begins_with("[E] Search"), "standing at it offers a search: " + main.hud.context_prompt)
	var ev := InputEventAction.new()
	ev.action = "interact"
	ev.pressed = true
	Input.parse_input_event(ev)
	await _frames(3)
	check(Sites.is_spent(site), "E searched it")
	main.console.open()
	main.console.run("weather storm")
	main.console.close()
	await _frames(3)
	check(main.hud._time.text.ends_with("Storm"), "the HUD shows the weather: " + main.hud._time.text)
	Weather.forced = ""
	# A smuggler comes to your fire after dark.
	main.console.open()
	out = main.console.run("smuggler")
	main.console.close()
	check(out.contains("sits by your fire"), "summoned a smuggler: " + out)
	await _frames(3)
	check(main._smuggler_node != null and main.entities.has_node("Smuggler"), "the smuggler is in the world")
	if main._smuggler_node:
		main.teleport(main._smuggler_node.global_position + Vector2(12, 0))
		await _frames(3)
		check(main.hud.priority_prompt.begins_with("[E] Deal with"), "standing by them offers a deal: " + main.hud.priority_prompt)
		Input.parse_input_event(ev)
		await _frames(3)
		check(main.pedlar_window.visible and not main.pedlar_window._sm.is_empty(), "E opens the smuggler's goods")
		main.pedlar_window.close()
	Smugglers.forced = false
	# A toll bridge: stepping onto the deck with a load costs gold; broke, you're turned back.
	main.console.open()
	out = main.console.run("find toll")
	main.console.close()
	check(out.contains("toll bridge"), "find toll: " + out)
	var tb: Dictionary = {}
	for b in w2.bridges:
		if tb.is_empty() or w2.tile_center(b.from).distance_to(player.global_position) < w2.tile_center(tb.from).distance_to(player.global_position):
			tb = b
	var step: Vector2i = (Vector2i(tb.mid) - Vector2i(tb.from)).sign()
	var dk: Vector2i = tb.mid
	while w2.bridge_at(dk - step) >= 0:
		dk -= step
	var ap := dk - step
	GameState.add_cargo("stone", 10)
	GameState.player.gold = 500
	main.teleport(w2.tile_center(ap))
	await _frames(2)
	player.global_position = w2.tile_center(dk)
	await _frames(2)
	check(GameState.gold() < 500, "stepping onto the bridge with a load pays the toll (%d left)" % GameState.gold())
	main.teleport(w2.tile_center(ap) - Vector2(step) * 40.0 * w2.tile_size)
	await _frames(2)
	main.teleport(w2.tile_center(ap))
	await _frames(2)
	GameState.player.gold = 0
	player.global_position = w2.tile_center(dk)
	await _frames(2)
	check(w2.bridge_at(w2.tile_of(player.global_position)) < 0, "with no gold the keeper turns you back")
	GameState.remove_cargo("stone", 10)
	GameState.player.gold = 500
	# The map is fogged where you haven't been.
	main.map_window.open(player.global_position)
	await _frames(2)
	check(main.map_window._canvas._fog != null and Fog.explored_fraction() < 1.0, "the map opens with fog over unexplored land")
	main.map_window._canvas.zoom_at(2.25, Vector2(280, 280))
	await _frames(2)
	check(main.map_window._canvas._detail != null, "zoom prepares detailed terrain")
	main.map_window._canvas.reset_view()
	main.map_window.show_atlas()
	var tower: Dictionary = w2.sites.filter(func(s): return s.type == "ruin")[0]
	main.map_window._locate(tower)
	check(main.map_window._canvas.pin == tower.tile, "Atlas centres on discovery")
	main.map_window.close()
	main.teleport(Sites.base_of(tower) + Vector2(0, 8))
	Sites.state(tower.id).looted = true
	await _frames(3)
	Input.parse_input_event(ev)
	await _frames(3)
	var view = main.ui.get_child(-1)
	check(get_tree().paused and view.get("trip") != null, "E enters a searched tower")
	if view.get("trip") != null:
		_walk_inside(view, view.trip.CACHE)
		Input.parse_input_event(ev)
		await _frames(2)
		check(view.trip.record.get("cache", false), "E opens shared chest")
		var exit_tower: Dictionary = view.trip.other
		_walk_inside(view, view.trip.gate)
		Input.parse_input_event(ev)
		await _frames(3)
		check(not get_tree().paused and Sites.near(player.global_position) == exit_tower, "passage exits at paired tower")
	main.console.open()
	main.console.run("tp 0")
	main.console.close()
	check(not get_tree().paused, "closing the console unpauses")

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


func _walk_inside(view: Control, destination: Vector2i) -> void:
	# Only the test knows the route. Drive the same click handler as the player.
	var grid := AStarGrid2D.new()
	grid.region = view.walk.bounds
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	for y in grid.region.size.y:
		for x in grid.region.size.x:
			var cell := Vector2i(x,y)
			grid.set_point_solid(cell, view._blocked(cell))
	var route := grid.get_id_path(view.feet, destination)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	for i in range(1, route.size()-1):
		if route[i]-route[i-1] != route[i+1]-route[i]:
			click.position = view._point(route[i+1])
			view._gui_input(click)
			check(view.walk.path.is_empty(), "tower clicks cannot round a corner")
			break
	for i in range(1, route.size()):
		if i+1 < route.size() and route[i]-route[i-1] == route[i+1]-route[i]:
			continue
		click.position = view._point(route[i])
		view._gui_input(click)
		for frame in 300:
			view._process(1.0 / 30.0)
			if view.walk.path.is_empty():
				break
		if view.feet != route[i]:
			break
	check(view.feet == destination, "walked through tower to %s" % destination)
