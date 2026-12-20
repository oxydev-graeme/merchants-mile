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

func capture(id: String) -> void:
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://screenshots/manor-"+id+".png")

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	GameState.new_game(777)
	var main = load("res://scenes/main.tscn").instantiate()
	main.process_mode = PROCESS_MODE_PAUSABLE
	add_child(main)
	for i in 10:
		await get_tree().process_frame
	var ui = main.country_window
	# A graphical test window can lose focus while the world is loading.
	if main.pause_menu.visible:
		main.pause_menu.close()
	await press(KEY_H)
	check(ui.visible and get_tree().paused,"Field book shortcut")
	await press(KEY_ESCAPE)
	check(not ui.visible and not get_tree().paused,"Close book")
	var w := GameState.world
	var start_time := GameClock.total_hours
	GameClock.set_time(7*24+22)
	main.teleport(w.town_position(GameState.current_town_id))
	await get_tree().create_timer(0.3).timeout
	var purse := GameState.gold()
	await press(KEY_E)
	check(ui.page=="Trader" and ui.visible and GameState.gold()==purse,"Moon trader opens without charging")
	await capture("moon-trader")
	await press(KEY_ESCAPE)
	GameClock.set_time(start_time)
	await get_tree().create_timer(0.25).timeout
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
	print("Manors in seed 777 ",w.manor_doors.size())
	for a in w.manor_doors:
		for b in w.manor_doors:
			check(a==b or a.distance_to(b)>=160,"manor spacing")
	check(not w.manor_doors.is_empty(),"generated forest manor")
	if not w.manor_doors.is_empty():
		var door: Vector2i = w.manor_doors.keys()[0]
		main.teleport(w.tile_center(door+Vector2i(3,1)))
		await get_tree().create_timer(0.3).timeout
		for y in range(-3,4):
			for x in range(-2,3):
				var cell := door+Vector2i(x,y)
				check(w.prop_covering(cell).is_empty() and w.base_object_at(cell.x,cell.y)<0,"clear manor canopy")
		var wall := w.manor_rect(door)
		check(main.player.test_move(Transform2D(0.0,w.tile_center(door)+Vector2(0,12)-Player.FEET_OFFSET),Vector2(0,-24)),"solid manor front")
		check(not wall.has_point(Pathfinder.restore_position(wall.get_center()-Player.FEET_OFFSET)+Player.FEET_OFFSET),"safe spawn")
		check(Pathfinder.blocked(door+Vector2i.UP),"click path avoids manor")
		check(main.countryside.sites.get(door)=="Manor","manor visible")
		check(main.hud.priority_prompt.contains("[E] Investigate"),"manor prompt")
		await capture("outside")
		if "--capture" in OS.get_cmdline_user_args():
			# Stage both animals under identical light for the art comparison.
			main.countryside.sites[door + Vector2i(-2,1)] = "Fox"
			main.countryside.queue_redraw()
			for child in main.get_children():
				if child is AmbientLife:
					child._rabbits.append({"tile":door,"from":w.tile_center(door),"pos":w.tile_center(door+Vector2i(-1,2)),"hop":1.0,"wait":1.1,"face":1})
					child.low.queue_redraw()
			await capture("wildlife")
		await press(KEY_H)
		check(ui.page=="Book","H still opens field book")
		await press(KEY_ESCAPE)
		await press(KEY_E)
		check(ui.visible and ui.page=="Manor" and int(ui.b.story)==0,"sealed manor")
		await capture("door")
		if "--capture" in OS.get_cmdline_user_args():
			for style in 3:
				ui.manor_type = style
				ui._show("Manor")
				await capture("hall%d" % style)
		await press(KEY_ESCAPE)
		var here := w.tile_of(main.player.global_position)
		main.countryside.sites[here] = "Fox"
		await get_tree().create_timer(0.25).timeout
		var berries := GameState.cargo_qty("berries")
		await press(KEY_E)
		check(ui.visible and ui.page=="Fox" and GameState.cargo_qty("berries")==berries,"Fox opens without feeding")
		await capture("fox")
		await press(KEY_ESCAPE)
		main.countryside.sites[here] = "Stones"
		await get_tree().create_timer(0.25).timeout
		check(main.hud.priority_prompt=="[E] Examine standing stones","Stone prompt")
		await press(KEY_H)
		check(ui.page=="Book" and int(ui.b.story)==0,"Book does not trigger stones")
		await press(KEY_ESCAPE)
		await press(KEY_E)
		check(ui.visible and ui.page=="Stones" and int(ui.b.story)==1,"E lifts the seal")
		check(ui.b.has("direction") and ui.note.text==ui.b.get("direction",""),"Stone clue recorded automatically")
		await capture("stones")
		await press(KEY_H)
		check(ui.page=="Book" and ui.b.has("direction"),"Read clue later")
		await press(KEY_ESCAPE)
		main.countryside.sites.erase(here)
		await get_tree().create_timer(0.25).timeout
		for visit in 2:
			await press(KEY_E)
			check(ui.visible and ui.page=="Manor" and ui.b.relics.count("Heron pin")==1,"manor reward once")
			await press(KEY_ESCAPE)
		if "--capture" in OS.get_cmdline_user_args():
			var shown := {}
			for site in w.manor_doors:
				var style: int = w.manor_doors[site]
				if shown.has(style):
					continue
				shown[style] = true
				main.teleport(w.tile_center(site+Vector2i(0,2)))
				await get_tree().create_timer(0.25).timeout
				await capture("style%d" % style)
			for river in w.rivers:
				if river.points.is_empty():
					continue
				var mid := Vector2i(river.points[river.points.size()/2])
				main.countryside._scan(mid)
				var pool: Vector2i = main.countryside.pools.find_key(0) if main.countryside.pools.values().has(0) else Vector2i.MAX
				if pool!=Vector2i.MAX:
					main.teleport(w.tile_center(pool+Vector2i(1,1)))
					await get_tree().create_timer(0.3).timeout
					await capture("pond")
					break
	print("COUNTRY CONTROLS failures ",failures)
	get_tree().quit(1 if failures else 0)
