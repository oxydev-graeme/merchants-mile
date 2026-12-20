class_name Visuals
extends RefCounted
## The single place that turns ids into textures. Art is found by convention:
##   art/sprites/<id>.png       static sprite (falls back to a coloured placeholder)
##   art/sprites/<id>_walk.png  optional 3x4 walk sheet (cols = steps, rows = down/left/right/up)
##   art/icons/<good_id>.png    trade icons (16x16)
##   art/items/<good_id>.png    inventory sprites (32x32); fall back to the icon at 2x
##   art/tiles/<tile_id>.png    64x16 (4 variants) or 16x16 tiles, used by TilePalette
## Dropping a file in is enough; see docs/ART_SPEC.md.
##
## HD art: a file at art/hd/<same path> wins over art/<path>. HD art is drawn at
## config "art.density" (1.5: 24 px per 16 px tile) and its textures report their size in world
## units (HdTexture), so game code, layouts and colliders never see the difference.
## Icons and Pack items are UI art and stay at their own sizes.

const ART_DIR := "res://art/"
const HD_DIR := "res://art/hd/"
const WOODLAND := HD_DIR + "woodland/"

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


## Load a PNG as a texture, or null if missing. An imported file is used as it is: going through
## load_image() would read the pixels back from the GPU and upload them again, a stall that showed
## as a hitch the first time each sprite appeared (worst on slower machines).
static func load_texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		var tex: Texture2D = load(path)
		if tex:
			return tex
	if FileAccess.file_exists(path):  # not imported yet (a fresh drop, before the editor runs)
		var img := Image.load_from_file(path)
		if img and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null


static func _texture_from(path: String) -> Texture2D:
	if _cache.has(path):
		return _cache[path]
	var tex := load_texture(path)
	_cache[path] = tex
	return tex


## Art pixels per world pixel for HD art (art/hd/).
static func density() -> float:
	return maxf(1.0, Content.cfg_f("art.density", 1.5))


## World art (sprites, sheets, props): art/hd/<rel> sized to world units, else art/<rel>, else null.
static func _art_texture(rel: String) -> Texture2D:
	var key := "art:" + rel
	if _cache.has(key):
		return _cache[key]
	var tex := load_texture(HD_DIR + rel)
	if tex:
		tex = HdTexture.wrap(tex, density())
	else:
		tex = _texture_from(ART_DIR + rel)
	_cache[key] = tex
	return tex


## Static sprite for an entity id. `fallback` supplies "color" and "size" for the placeholder.
## A visuals.json entry with "stand_in" borrows that sprite until its own art exists (new town
## buildings look like a house rather than a grey box).
static func sprite(id: String, fallback: Dictionary = {}) -> Texture2D:
	var tex := _art_texture("sprites/" + id + ".png")
	if tex:
		return tex
	var entry := fallback if not fallback.is_empty() else Content.get_entry("visuals", id)
	if entry.has("stand_in") and str(entry.stand_in) != id:
		return sprite(str(entry.stand_in))
	return placeholder("ph_" + id, Color.html(str(entry.get("color", "#ff00ff"))), entry.get("size", [12, 12]))


## True if art/sprites/<id>.png exists (so callers can skip greybox extras).
static func has_sprite(id: String) -> bool:
	return _art_texture("sprites/" + id + ".png") != null


## The sprite's PNG if there is one, else null (no placeholder).
static func sprite_or_null(id: String) -> Texture2D:
	return _art_texture("sprites/" + id + ".png")


## Optional walk sheet, or null.
static func walk_sheet(id: String) -> Texture2D:
	return _art_texture("sprites/" + id + "_walk.png")


static func icon(good_id: String) -> Texture2D:
	var tex := _texture_from(ART_DIR + "icons/" + good_id + ".png")
	if tex:
		return tex
	if good_id == "scythe":
		return _scythe_icon()
	var good := Content.get_entry("goods", good_id)
	return placeholder("icon_" + good_id, Color.html(str(good.get("color", "#ff00ff"))), [12, 12])


static func _scythe_icon() -> Texture2D:
	if _cache.has("scythe_icon"):
		return _cache["scythe_icon"]
	var rows := [
		"      #######   ",
		"    ##sssssww#  ",
		"   #sswwww##o#  ",
		"  #sww#### #b#  ",
		" #sw##    #ob#  ",
		" #w#      #b#   ",
		"#w#      #ob#   ",
		"##     ###b#    ",
		"       #oo#     ",
		"       #b#      ",
		"      #ob#      ",
		"      #b#       ",
		"     #ob#       ",
		"     #b#        ",
		"    #ob#        ",
		"     ##         "]
	var colors := {"#": Color("302332"), "s": Color("7890a2"), "w": Color("e5fbf7"), "o": Color("efb657"), "b": Color("a45a33")}
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			img.set_pixel(x, y, colors.get(rows[y][x], Color.TRANSPARENT))
	_cache["scythe_icon"] = ImageTexture.create_from_image(img)
	return _cache["scythe_icon"]


## 32x32 inventory sprite for a good, or null (callers then show the 16x16 icon at 2x).
static func item(good_id: String) -> Texture2D:
	return _texture_from(ART_DIR + "items/" + good_id + ".png")


## A tile's art at `art_ts` px per tile (HD art as drawn; older 16 px art scaled up by nearest
## neighbour so the two can mix while art is being redrawn), or null.
static func tile_image(tile_id: String, art_ts: int = 0) -> Image:
	if tile_id in ["tree", "grass", "forest_floor", "hills", "tall_grass", "mountain"]:
		var painted := load_image(WOODLAND + tile_id + ".png")
		if painted:
			return painted
	var img := load_image(HD_DIR + "tiles/" + tile_id + ".png")
	if img:
		return img
	img = load_image(ART_DIR + "tiles/" + tile_id + ".png")
	var ts := Content.cfg_i("world.tile_size", 16)
	if img and art_ts > 0 and img.get_height() != art_ts:
		img.convert(Image.FORMAT_RGBA8)
		img.resize(img.get_width() * art_ts / ts, img.get_height() * art_ts / ts, Image.INTERPOLATE_NEAREST)
	return img


## A dropped good on the ground: art/hd/pickups/<good>.png (18x18 HD, 12 world px), or null.
static func pickup(good_id: String) -> Texture2D:
	var key := "pickup:" + good_id
	if _cache.has(key):
		return _cache[key]
	var folder := WOODLAND if good_id == "scythe" else HD_DIR + "pickups/"
	var tex := HdTexture.wrap(load_texture(folder + good_id + ".png"), density())
	_cache[key] = tex
	return tex


static var _json: Dictionary = {}

static func _hd_json(name: String) -> Dictionary:
	if not _json.has(name):
		var d: Variant = null
		var path := HD_DIR + name
		if FileAccess.file_exists(path):
			d = JSON.parse_string(FileAccess.get_file_as_string(path))
		_json[name] = d if d is Dictionary else {}
	return _json[name]


## Where smoke leaves a building, in world px from its bottom-centre anchor (art/hd/anchors.json).
static func chimneys(id: String) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var tex := sprite_or_null(id)
	var e: Dictionary = _hd_json("anchors.json").get(id, {})
	if tex == null or e.is_empty():
		return out
	var d := density()
	for c in e.get("chimneys", []):
		out.append(Vector2(float(c[0]) / d - tex.get_width() / 2.0, float(c[1]) / d - tex.get_height()))
	return out


## A random look for a sprite (art/hd/swaps.json: clothes, roofs), or null if it has none.
## Each swappable part keeps its own colours about a third of the time. `seed_value` makes it
## stable per instance (the same house keeps its roof).
static func swap_material(id: String, seed_value: int) -> ShaderMaterial:
	var parts: Dictionary = _hd_json("swaps.json").get(id.trim_suffix("_walk"), {})
	if parts.is_empty():
		return null
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var from: Array[Color] = []
	var to: Array[Color] = []
	for part in parts:
		var e: Dictionary = parts[part]
		var alts: Array = e.get("to", [])
		var pick := rng.randi() % (alts.size() + 1)
		if pick >= alts.size():
			continue  # keeps its own colours
		var src: Array = e.get("from", [])
		var dst: Array = alts[pick]
		for i in mini(src.size(), 12 - from.size()):
			from.append(Color.html(str(src[i])))
			to.append(Color.html(str(dst[mini(i, dst.size() - 1)])))
	if from.is_empty():
		return null
	var m := ShaderMaterial.new()
	m.shader = preload("res://src/shaders/palette_swap.gdshader")
	var fa := PackedColorArray(from)
	var ta := PackedColorArray(to)
	fa.resize(12)
	ta.resize(12)
	m.set_shader_parameter("from_cols", fa)
	m.set_shader_parameter("to_cols", ta)
	m.set_shader_parameter("count", from.size())
	return m


## Pixels per tile in the tile atlas (HD density).
static func art_tile_size() -> int:
	return roundi(Content.cfg_i("world.tile_size", 16) * density())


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
	var sheet: Texture2D
	if id in ["tree_large", "pine", "crag"]:
		sheet = HdTexture.wrap(_texture_from(WOODLAND + id + ".png"), density())
	if sheet == null:
		sheet = _art_texture("sprites/" + id + ".png")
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


## Load every sprite, walk sheet, prop variant and pickup the world can show, so the first sight
## of a forest, a mob or a dropped good doesn't stop the game to read a file. Called once a world
## is set up; everything lands in the cache.
static func warm() -> void:
	for kind: String in ["visuals", "mobs", "sites", "structures", "transports"]:
		for id: String in Content.ids(kind):
			sprite_or_null(id)
			walk_sheet(id)
			sprite_or_null(id + "_night")
			sprite_or_null(id + "_searched")
	for id: String in Content.ids("props"):
		var e := Content.get_entry("props", id)
		for v in int(e.get("variants", 1)):
			prop(id, v)
	for id: String in Content.ids("goods"):
		icon(id)
		item(id)
		pickup(id)
