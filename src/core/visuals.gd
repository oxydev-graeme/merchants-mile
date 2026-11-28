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
static func sprite(id: String, fallback: Dictionary = {}) -> Texture2D:
	var tex := _texture_from(ART_DIR + "sprites/" + id + ".png")
	if tex:
		return tex
	var entry := fallback if not fallback.is_empty() else Content.get_entry("visuals", id)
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
