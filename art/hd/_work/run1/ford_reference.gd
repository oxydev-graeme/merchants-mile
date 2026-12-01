extends SceneTree

# Capture the old 16 px ford placeholder. There was no art/tiles/ford.png.
func _initialize() -> void:
	var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("../../../../data/tiles.json"))
	var ids := content.get("tiles", content.get("entries", [])) as Array
	var row := 0
	for entry in ids:
		if entry.get("id") == "ford":
			break
		row += 1
	assert(row < ids.size())
	var strip := Image.create_empty(64, 16, false, Image.FORMAT_RGBA8)
	for variant in 4:
		paint(strip, variant * 16, row * 13 + variant)
	var result := strip.save_png("ford_legacy.png")
	quit(result)

func paint(img: Image, ox: int, salt: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = salt * 7919 + 17
	var base := Color("#5a8fae")
	for y in 16:
		for x in 16:
			var c := base
			var r := rng.randf()
			if r < 0.12:
				c = base.lightened(0.06)
			elif r < 0.24:
				c = base.darkened(0.06)
			img.set_pixel(ox + x, y, c)
	for i in 2:
		var y := rng.randi_range(2, 13)
		var x0 := rng.randi_range(0, 10)
		for x in range(x0, x0 + 4):
			img.set_pixel(ox + x, y, base.lightened(0.22))
	for i in 3:
		var sx := rng.randi_range(1, 12)
		var sy := rng.randi_range(1, 12)
		img.fill_rect(Rect2i(ox + sx, sy, 2 + rng.randi() % 2, 2), Color("#9aa3a0").darkened(rng.randf() * 0.2))

