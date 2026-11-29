class_name Visuals
extends RefCounted
## The single place that turns ids into textures. Art is found by convention:
##   art/sprites/<id>.png       static sprite (falls back to a coloured placeholder)
##   art/sprites/<id>_walk.png  optional 3x4 walk sheet (cols = steps, rows = down/left/right/up)
##   art/icons/<good_id>.png    trade icons (16x16)
##   art/items/<good_id>.png    inventory sprites (32x32); fall back to the icon at 2x
##   art/tiles/<tile_id>.png    64x16 (4 variants) or 16x16 tiles, used by TilePalette
## Dropping a file in is enough; see docs/ART_SPEC.md.

const ART_DIR := "res://art/"

static var _cache: Dictionary = {}


## Load a PNG whether or not the editor has imported it yet. Returns null if missing.
static func load_image(path: String) -> Image:
	if ResourceLoader.exists(path):
		var tex: Texture2D = load(path)
		if tex:
			return tex.get_image()
	if FileAccess.file_exists(path):
		var img := Image.load_from_file(path)
		if img and not img.is_empty():
			return img
	return null


static func _texture_from(path: String) -> Texture2D:
	if _cache.has(path):
		return _cache[path]
	var img := load_image(path)
	var tex: Texture2D = ImageTexture.create_from_image(img) if img else null
	_cache[path] = tex
	return tex


## Static sprite for an entity id. `fallback` supplies "color" and "size" for the placeholder.
## A visuals.json entry with "stand_in" borrows that sprite until its own art exists (new town
## buildings look like a house rather than a grey box).
static func sprite(id: String, fallback: Dictionary = {}) -> Texture2D:
	var tex := _texture_from(ART_DIR + "sprites/" + id + ".png")
	if tex:
		return tex
	var entry := fallback if not fallback.is_empty() else Content.get_entry("visuals", id)
	if entry.has("stand_in") and str(entry.stand_in) != id:
		return sprite(str(entry.stand_in))
	return placeholder("ph_" + id, Color.html(str(entry.get("color", "#ff00ff"))), entry.get("size", [12, 12]))


## True if art/sprites/<id>.png exists (so callers can skip greybox extras).
static func has_sprite(id: String) -> bool:
	return _texture_from(ART_DIR + "sprites/" + id + ".png") != null


## The sprite's PNG if there is one, else null (no placeholder).
static func sprite_or_null(id: String) -> Texture2D:
	return _texture_from(ART_DIR + "sprites/" + id + ".png")


## Optional walk sheet, or null.
static func walk_sheet(id: String) -> Texture2D:
	return _texture_from(ART_DIR + "sprites/" + id + "_walk.png")


static func icon(good_id: String) -> Texture2D:
	var tex := _texture_from(ART_DIR + "icons/" + good_id + ".png")
	if tex:
		return tex
	var good := Content.get_entry("goods", good_id)
	return placeholder("icon_" + good_id, Color.html(str(good.get("color", "#ff00ff"))), [12, 12])


## 32x32 inventory sprite for a good, or null (callers then show the 16x16 icon at 2x).
static func item(good_id: String) -> Texture2D:
	return _texture_from(ART_DIR + "items/" + good_id + ".png")


static func tile_image(tile_id: String) -> Image:
	return load_image(ART_DIR + "tiles/" + tile_id + ".png")


## One variant of a big prop (data/props.json). art/sprites/<id>.png is a horizontal strip of
## `variants` frames, each `size` px; without it, a painted greybox silhouette.
static func prop(id: String, variant: int) -> Texture2D:
	var key := "prop_%s_%d" % [id, variant]
	if _cache.has(key):
		return _cache[key]
	var e := Content.get_entry("props", id)
	var sz: Array = e.get("size", [16, 16])
	var w := int(sz[0])
	var h := int(sz[1])
	var sheet := _texture_from(ART_DIR + "sprites/" + id + ".png")
	var tex: Texture2D
	if sheet:
		var n := maxi(1, sheet.get_width() / w)
		var at := AtlasTexture.new()
		at.atlas = sheet
		at.region = Rect2((variant % n) * w, 0, w, mini(h, sheet.get_height()))
		tex = at
	else:
		tex = ImageTexture.create_from_image(_paint_prop(str(e.get("shape", "")), w, h, Color.html(str(e.get("color", "#ff00ff"))), variant))
	_cache[key] = tex
	return tex


## Greybox silhouettes for props: tree (round canopy on a trunk), pine (tiers), boulder, crag.
static func _paint_prop(shape: String, w: int, h: int, base: Color, variant: int) -> Image:
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(shape) + variant * 101
	var dark := base.darkened(0.35)
	var lite := base.lightened(0.18)
	var shadow := Color(0, 0, 0, 0.28)
	for x in w:  # soft ground shadow
		var dx := (x - w / 2.0) / (w * 0.42)
		if absf(dx) < 1.0:
			img.set_pixel(x, h - 1, shadow)
			img.set_pixel(x, h - 2, shadow)
	match shape:
		"tree", "pine":
			var trunk := Color("#4a3020")
			img.fill_rect(Rect2i(w / 2 - 2, h - 10, 4, 9), trunk)
			if shape == "tree":
				var c := Vector2(w / 2.0 + rng.randf_range(-1.5, 1.5), h * 0.42)
				var r := w * rng.randf_range(0.42, 0.48)
				for y in h - 6:
					for x in w:
						var p := Vector2(x + 0.5, y + 0.5)
						var d := p.distance_to(c) + sin(atan2(p.y - c.y, p.x - c.x) * 5.0 + variant) * 1.6
						if d < r:
							var lit := (p - c).dot(Vector2(-0.7, -0.7)) / r
							img.set_pixel(x, y, lite if lit > 0.35 else (dark if lit < -0.45 or d > r - 1.5 else base))
			else:
				for tier in 4:
					var ty := 2 + tier * (h - 12) / 4
					var half := 3.0 + tier * (w / 2.0 - 3.0) / 3.0
					for y in range(ty, ty + (h - 12) / 3):
						var k := float(y - ty) / ((h - 12) / 3.0)
						for x in w:
							var dx := absf(x + 0.5 - w / 2.0)
							if dx < half * (0.35 + 0.65 * k):
								img.set_pixel(x, y, lite if x < w / 2 - 1 and k < 0.5 else (dark if dx > half * (0.35 + 0.65 * k) - 1.2 else base))
		"boulder", "crag":
			var pts := PackedVector2Array()
			var n := 9
			for i in n:
				var a := TAU * i / n
				var rx := w * 0.46 * rng.randf_range(0.8, 1.0)
				var ry := (h * 0.5 if shape == "boulder" else h * 0.5) * rng.randf_range(0.75, 1.0)
				pts.append(Vector2(w / 2.0 + cos(a) * rx, h * 0.52 + sin(a) * ry * (1.0 if shape == "boulder" else 1.0)))
			if shape == "crag":  # a peaked spire
				pts = PackedVector2Array([Vector2(w * 0.08, h - 2), Vector2(w * 0.3, h * 0.35), Vector2(w * (0.45 + 0.1 * variant), 1),
					Vector2(w * 0.66, h * 0.3), Vector2(w * 0.92, h - 2)])
			for y in h - 1:
				for x in w:
					var p := Vector2(x + 0.5, y + 0.5)
					if Geometry2D.is_point_in_polygon(p, pts):
						var side := (x < w * (0.5 if shape == "boulder" else 0.48 + 0.1 * variant))
						img.set_pixel(x, y, lite if side and y < h * 0.6 else (dark if not side else base))
	return img


## A filled rectangle with a darker 1px border: the greybox look.
static func placeholder(key: String, color: Color, size: Array) -> Texture2D:
	if _cache.has(key):
		return _cache[key]
	var w := int(size[0])
	var h := int(size[1])
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(color)
	var edge := color.darkened(0.45)
	for x in w:
		img.set_pixel(x, 0, edge)
		img.set_pixel(x, h - 1, edge)
	for y in h:
		img.set_pixel(0, y, edge)
		img.set_pixel(w - 1, y, edge)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex
