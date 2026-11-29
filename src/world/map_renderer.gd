class_name MapRenderer
extends RefCounted
## Draws the macro world (one pixel per chunk, times `scale`) into an Image.
## Used by the in-game map window and tools/world_preview.


static func biome_colors() -> Array:
	var out: Array = []
	for b in Content.all("biomes"):
		var col := str(b.get("map_color", ""))
		if col == "":
			col = str(Content.get_entry("tiles", str(b.tile)).get("color", "#ff00ff"))
		out.append(Color.html(col))
	return out


static func render(w: WorldModel, scale: int = 1, with_overlay: bool = true) -> Image:
	var n := w.size_chunks
	var img := Image.create_empty(n * scale, n * scale, false, Image.FORMAT_RGBA8)
	var colors := biome_colors()
	for cy in n:
		for cx in n:
			img.fill_rect(Rect2i(cx * scale, cy * scale, scale, scale), colors[w.macro[cy * n + cx]])
	if with_overlay:
		var road_col := Color("#d9c08a")
		var k := float(scale) / w.chunk_size
		var river_col := Color.html(str(Content.get_entry("tiles", "water").get("color", "#2f6496")))
		for r in w.rivers:
			var rp: Array = r.get("points", [])
			for i in rp.size() - 1:
				_line(img, rp[i] * k, rp[i + 1] * k, river_col)
				if scale >= 3:
					_line(img, rp[i] * k + Vector2(1, 0), rp[i + 1] * k + Vector2(1, 0), river_col)
		for r in w.roads:
			var pts: Array = r.get("points", [])
			for i in pts.size() - 1:
				_line(img, Vector2(pts[i]) * k, Vector2(pts[i + 1]) * k, road_col)
		for t in w.towns:
			var p := Vector2(t.tile) * k
			img.fill_rect(Rect2i(int(p.x) - 2, int(p.y) - 2, 5, 5), Color.BLACK)
			img.fill_rect(Rect2i(int(p.x) - 1, int(p.y) - 1, 3, 3), Color("#ffe066"))
	return img


static func _line(img: Image, a: Vector2, b: Vector2, col: Color) -> void:
	var steps := int(maxf(1.0, a.distance_to(b)))
	for i in steps + 1:
		var p := a.lerp(b, float(i) / steps)
		var x := int(p.x)
		var y := int(p.y)
		if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
			img.set_pixel(x, y, col)
