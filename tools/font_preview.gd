extends SceneTree
## Renders the UI font at every size to check pixel crispness.
## godot --path . -s res://tools/font_preview.gd -- --out=/abs/path.png

func _initialize() -> void:
	var out := "/tmp/font_preview.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	var f := FontFile.new()
	f.load_dynamic_font("res://fonts/ark-pixel-12px-proportional-latin.ttf")
	f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	f.hinting = TextServer.HINTING_NONE
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	f.fixed_size = 12
	f.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY
	var bg := ColorRect.new()
	bg.color = Color("#161a22")
	bg.size = Vector2(1280, 720)
	root.add_child(bg)
	var y := 4.0
	for s in [12, 14, 16, 18, 20, 22, 24, 30, 36]:
		var l := Label.new()
		l.add_theme_font_override("font", f)
		l.add_theme_font_size_override("font_size", s)
		l.text = "%d: Grain (wt 1) wanted · Buy 15 Sell 11 · Cargo 12.5 / 60 · BbSs5 0O 69 Quit, Save?" % s
		l.position = Vector2(8, y)
		root.add_child(l)
		y += s * 1.6 + 4
	for i in 6:
		await process_frame
	root.get_texture().get_image().save_png(out)
	quit()
