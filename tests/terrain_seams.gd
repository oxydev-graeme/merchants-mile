extends Node2D
## Render the grass/sand atlas boundary with subpixel camera movement.
func _ready() -> void:
	var layer := TileMapLayer.new()
	layer.tile_set = TilePalette.build()
	add_child(layer)
	var grass := Content.index_of("tiles","grass")
	var atlas := layer.tile_set.get_source(0) as TileSetAtlasSource
	var cell := layer.tile_set.tile_size.x
	var rect := atlas.get_runtime_tile_texture_region(Vector2i(0,grass),0)
	assert(rect.position == Vector2i(1,grass*(cell+2)+1))
	for y in 28:
		for x in 48:
			layer.set_cell(Vector2i(x,y),0,Vector2i((x+y)%4,grass))
	var colors := {}
	var strip := TilePalette.strip(grass)
	for y in strip.get_height():
		for x in strip.get_width():
			colors[strip.get_pixel(x,y).to_rgba32()] = true
	for zoom in [2.125,2.5,2.8125,3.0,3.375,4.125]:
		layer.scale = Vector2.ONE * zoom / Visuals.density()
		layer.position = Vector2(-10.5,-15.5)
		await RenderingServer.frame_post_draw
		var frame := get_viewport().get_texture().get_image()
		for y in frame.get_height():
			for x in range(0,frame.get_width(),17):
				assert(colors.has(frame.get_pixel(x,y).to_rgba32()),"Unexpected terrain pixel at %d,%d zoom %f" % [x,y,zoom])
		print("Grass seams checked at ",zoom)
	get_tree().quit()
