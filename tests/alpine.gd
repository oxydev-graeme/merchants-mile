extends Node
## Render a repeatable high pass and verify the mountain tile collision mask.
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	GameState.new_game(777)
	GameClock.set_time(12)
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var world := GameState.world
	var mountain := Content.index_of("tiles", "mountain")
	var summit := Vector2i.ZERO
	var best := 0.0
	var mid := world.size_tiles()/2
	for y in range(mid-320,mid+320,4):
		for x in range(mid-320,mid+320,4):
			var high := world.elevation(x,y)
			if high > best and world.ground_at(x,y)==mountain:
				best = high
				summit = Vector2i(x,y)
	print("Alpine summit ",summit," elevation ",best)
	var edge := summit
	for distance in range(1,200):
		var cell := summit - Vector2i(distance,0)
		if world.is_walkable(cell):
			edge = cell
			break
	main.hud.hide()
	for cell in [edge,summit]:
		main.teleport(world.tile_center(cell))
		main.player.visible = cell == edge
		main.world_node.focus = main.player if cell == edge else null
		main.cam.reset_smoothing()
		for frame in 10:
			await get_tree().process_frame
		if main.pause_menu.visible:
			main.pause_menu.close()
			await get_tree().process_frame
		if "--capture" in OS.get_cmdline_user_args():
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://screenshots/alpine-%s.png" % ("pass" if cell==edge else "summit"))
	var layer: TileMapLayer = main.world_node.layer
	assert(layer.get_cell_source_id(summit)==TilePalette.ALPINE_SOURCE)
	assert(layer.get_cell_tile_data(summit).get_collision_polygon_points(0,0).size()==4)
	print("Alpine checks passed")
	get_tree().quit()
