class_name TilePalette
extends RefCounted
## Builds the TileSet at runtime from data/tiles.json (shared by the ground, blend and object layers).
## Source 0: row = tile index, column = variant. Source 1: terrain edge overlays (TerrainBlend).
## Uses art/tiles/<id>.png when present, otherwise paints a patterned placeholder.
## Solid terrain fills its cell; solid scenery uses smaller collision polygons on layer 1.

const VARIANTS := 4
const ALPINE_SOURCE := 2
const ALPINE_SPAN := 16


static func build() -> TileSet:
	# The TileSet works at HD density (Visuals.art_tile_size(), 24 px); ChunkManager scales its
	# layers back down to world units, so collision polygons are in atlas px too.
	var ats := Visuals.art_tile_size()
	var ts := ats
	var ids := Content.ids("tiles")
	var atlas := Image.create_empty(ats * VARIANTS, ats * ids.size(), false, Image.FORMAT_RGBA8)
	for row in ids.size():
		atlas.blit_rect(strip(row), Rect2i(0, 0, ats * VARIANTS, ats), Vector2i(0, row * ats))

	var tileset := TileSet.new()
	tileset.tile_size = Vector2i(ts, ts)
	tileset.add_physics_layer()
	tileset.set_physics_layer_collision_layer(0, 1)
	tileset.set_physics_layer_collision_mask(0, 0)
	var src := TileSetAtlasSource.new()
	# Sway samples 24px cells directly. Padding would shift rows and leak adjacent art.
	src.use_texture_padding = false
	src.texture = ImageTexture.create_from_image(atlas)
	src.texture_region_size = Vector2i(ts, ts)
	tileset.add_source(src, 0)
	TerrainBlend.add_source(tileset)
	var h := ts / 2.0
	var square := PackedVector2Array([Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)])
	# Leave room for the player's feet between adjacent 16 px scenery cells.
	var k := float(ats) / Content.cfg_i("world.tile_size", 16)
	var inset := Content.cfg_f("world.object_collider_inset", 5.0) * k
	var cut := Content.cfg_f("world.object_collider_cut", 2.0) * k
	var e := h - inset
	var octagon := PackedVector2Array([Vector2(-e + cut, -e), Vector2(e - cut, -e), Vector2(e, -e + cut), Vector2(e, e - cut),
		Vector2(e - cut, e), Vector2(-e + cut, e), Vector2(-e, e - cut), Vector2(-e, -e + cut)])
	for row in ids.size():
		var walkable := bool(Content.get_entry("tiles", ids[row]).get("walkable", true))
		var is_object := str(Content.get_entry("tiles", ids[row]).get("layer", "")) == "object"
		for v in VARIANTS:
			var coords := Vector2i(v, row)
			src.create_tile(coords)
			if not walkable:
				var data := src.get_tile_data(coords, 0)
				data.add_collision_polygon(0)
				data.set_collision_polygon_points(0, 0, octagon if is_object else square)
	# A continuous 16-tile relief replaces independent rock stamps. Retain the
	# same full-tile physics polygons used for impassable mountain ground.
	var relief := TileSetAtlasSource.new()
	relief.texture = preload("res://art/hd/woodland/alpine_bed.png")
	relief.texture_region_size = tileset.tile_size
	relief.use_texture_padding = false
	tileset.add_source(relief, ALPINE_SOURCE)
	for y in ALPINE_SPAN:
		for x in ALPINE_SPAN:
			var cell := Vector2i(x,y)
			relief.create_tile(cell)
			var rock := relief.get_tile_data(cell,0)
			rock.add_collision_polygon(0)
			rock.set_collision_polygon_points(0,0,square)
	return tileset


## One tile's VARIANTS variants side by side (ts*VARIANTS x ts, RGBA8, ts = the atlas density
## Visuals.art_tile_size()): its art, or a placeholder.
static func strip(row: int) -> Image:
	var ts := Visuals.art_tile_size()
	var id := str(Content.ids("tiles")[row])
	var out := Image.create_empty(ts * VARIANTS, ts, false, Image.FORMAT_RGBA8)
	var art := Visuals.tile_image(id, ts)
	var tile_e := Content.get_entry("tiles", id)
	if art == null and tile_e.has("art_as"):  # e.g. a pier borrows the bridge's planks until it has its own
		art = Visuals.tile_image(str(tile_e.art_as), ts)
	if art == null and tile_e.has("art_rotated"):  # e.g. bridge_ew = bridge turned 90 degrees
		var src := Visuals.tile_image(str(tile_e.art_rotated), ts)
		if src:
			src.convert(Image.FORMAT_RGBA8)
			art = Image.create_empty(src.get_width(), src.get_height(), false, Image.FORMAT_RGBA8)
			for v in maxi(1, src.get_width() / ts):
				var cell := src.get_region(Rect2i(v * ts, 0, ts, ts))
				cell.rotate_90(CLOCKWISE)
				art.blit_rect(cell, Rect2i(0, 0, ts, ts), Vector2i(v * ts, 0))
	if art == null and tile_e.has("compose"):  # e.g. both bridge rails on a one-tile-wide bridge
		for part in tile_e.compose:
			var sub := strip(Content.index_of("tiles", str(part)))
			out.blend_rect(sub, Rect2i(0, 0, sub.get_width(), sub.get_height()), Vector2i.ZERO)
		return out
	if art:
		art.convert(Image.FORMAT_RGBA8)
		var variants := maxi(1, art.get_width() / ts)
		for v in VARIANTS:
			out.blit_rect(art, Rect2i((v % variants) * ts, 0, ts, ts), Vector2i(v * ts, 0))
	else:
		var tile := Content.get_entry("tiles", id)
		var is_object := str(tile.get("layer", "ground")) != "ground"  # objects, decals: transparent
		for v in VARIANTS:
			_paint(out, Vector2i(v * ts, 0), ts, Color.html(str(tile.get("color", "#ff00ff"))), str(tile.get("pattern", "")), row * 13 + v, is_object)
	return out


## Greybox tile: base colour, light per-pixel noise, and a simple pattern hint.
## Object tiles (layer "object") leave the background transparent and draw only the pattern.
static func _paint(img: Image, o: Vector2i, ts: int, base: Color, pattern: String, salt: int, is_object: bool = false) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = salt * 7919 + 17
	if is_object:
		img.fill_rect(Rect2i(o.x, o.y, ts, ts), Color(0, 0, 0, 0))
	for y in ts:
		if is_object:
			break
		for x in ts:
			var c := base
			var r := rng.randf()
			if r < 0.12:
				c = base.lightened(0.06)
			elif r < 0.24:
				c = base.darkened(0.06)
			img.set_pixel(o.x + x, o.y + y, c)
	match pattern:
		"ford":  # shallow water over a gravel bed: light ripples and a few pale stones
			for i in 2:
				var y := rng.randi_range(2, ts - 3)
				var x0 := rng.randi_range(0, ts - 6)
				for x in range(x0, x0 + 4):
					img.set_pixel(o.x + x, o.y + y, base.lightened(0.22))
			for i in 3:
				var sx := rng.randi_range(1, ts - 4)
				var sy := rng.randi_range(1, ts - 4)
				img.fill_rect(Rect2i(o.x + sx, o.y + sy, 2 + rng.randi() % 2, 2), Color("#9aa3a0").darkened(rng.randf() * 0.2))
		"waves":
			for i in 3:
				var y := rng.randi_range(2, ts - 3)
				var x0 := rng.randi_range(0, ts - 6)
				for x in range(x0, x0 + 5):
					img.set_pixel(o.x + x, o.y + y, base.lightened(0.18))
		"blades":
			for i in 6:
				var x := rng.randi_range(1, ts - 2)
				var y := rng.randi_range(3, ts - 2)
				img.set_pixel(o.x + x, o.y + y, base.lightened(0.2))
				img.set_pixel(o.x + x, o.y + y - 1, base.lightened(0.2))
		"flowers":
			for i in 4:
				var col: Color = [Color("#f2e66b"), Color("#f08ab0"), Color("#ffffff")][i % 3]
				img.set_pixel(o.x + rng.randi_range(1, ts - 2), o.y + rng.randi_range(1, ts - 2), col)
		"tree":
			var c := Vector2(ts / 2.0, ts / 2.0 - 1)
			for y in ts:
				for x in ts:
					var d := Vector2(x + 0.5, y + 0.5).distance_to(c)
					if d < ts * 0.42:
						img.set_pixel(o.x + x, o.y + y, base.lightened(0.15) if d < ts * 0.2 and x < c.x else base)
			img.fill_rect(Rect2i(o.x + ts / 2 - 1, o.y + ts - 4, 2, 3), Color("#4a3020"))
		"bush", "bush_bare":  # a low round shrub; "bush" has berries on it
			var c := Vector2(ts / 2.0, ts * 0.6)
			for y in ts:
				for x in ts:
					var p := Vector2(x + 0.5, y + 0.5)
					var d := Vector2((p.x - c.x) / 1.15, p.y - c.y).length()
					if d < ts * 0.36:
						var col := base.lightened(0.14) if p.y < c.y - 1 and p.x < c.x else base
						img.set_pixel(o.x + x, o.y + y, col if pattern == "bush" else col.darkened(0.25).lerp(Color("#6b6a4a"), 0.25))
			if pattern == "bush":
				for i in 6:
					var bx := rng.randi_range(4, ts - 5)
					var by := rng.randi_range(int(ts * 0.38), ts - 4)
					img.set_pixel(o.x + bx, o.y + by, Color("#b0386e"))
					img.set_pixel(o.x + bx, o.y + by - 1, Color("#e0709e"))
		"herbs", "herbs_bare":  # a few leafy sprigs; "herbs" has pale flower heads
			for i in 5:
				var hx := rng.randi_range(3, ts - 4)
				var hy := rng.randi_range(6, ts - 3)
				for k in 4:
					img.set_pixel(o.x + hx, o.y + hy - k, base.darkened(0.1) if pattern == "herbs" else base.darkened(0.3))
				img.set_pixel(o.x + hx - 1, o.y + hy - 2, base.lightened(0.15))
				img.set_pixel(o.x + hx + 1, o.y + hy - 1, base.lightened(0.15))
				if pattern == "herbs":
					img.set_pixel(o.x + hx, o.y + hy - 4, Color("#f0f0d0"))
		"mushrooms", "mushrooms_bare":  # a ring of pale caps; picked leaves stalk stubs
			for i in 5:
				var mx := rng.randi_range(3, ts - 4)
				var my := rng.randi_range(6, ts - 3)
				img.fill_rect(Rect2i(o.x + mx, o.y + my - 1, 1, 2), Color("#d8d0b8"))
				if pattern == "mushrooms":
					img.fill_rect(Rect2i(o.x + mx - 1, o.y + my - 3, 3, 2), base)
					img.set_pixel(o.x + mx, o.y + my - 3, Color("#7fe0d0"))
		"crystal":  # a rock with blue crystals sticking out of it
			for y in range(5, ts - 2):
				for x in range(2, ts - 2):
					if absf(x - ts / 2.0) + absf(y - ts / 2.0 - 2) < ts * 0.42:
						img.set_pixel(o.x + x, o.y + y, base.lightened(0.12) if y < ts / 2 + 2 else base.darkened(0.1))
			for k in 3:
				var cx := 5 + k * 3
				for j in 4 + (k % 2) * 2:
					img.set_pixel(o.x + cx, o.y + 9 - j, Color("#5fb8e8") if j > 0 else Color("#bfe8ff"))
					img.set_pixel(o.x + cx + 1, o.y + 9 - j, Color("#3a7ab8"))
		"rock":
			for y in range(3, ts - 2):
				for x in range(2, ts - 2):
					if absf(x - ts / 2.0) + absf(y - ts / 2.0) < ts * 0.45:
						img.set_pixel(o.x + x, o.y + y, base.lightened(0.12) if y < ts / 2 else base.darkened(0.1))
		"rail_w", "rail_e", "rail_n", "rail_s":  # greybox bridge rail along one edge
			var dark := base.darkened(0.3)
			match pattern:
				"rail_w": img.fill_rect(Rect2i(o.x + 1, o.y, 2, ts), dark)
				"rail_e": img.fill_rect(Rect2i(o.x + ts - 3, o.y, 2, ts), dark)
				"rail_n": img.fill_rect(Rect2i(o.x, o.y + 1, ts, 2), dark)
				"rail_s": img.fill_rect(Rect2i(o.x, o.y + ts - 4, ts, 3), dark)
		"planks":
			for y in range(0, ts, 4):
				for x in ts:
					img.set_pixel(o.x + x, o.y + y, base.darkened(0.3))
		"planks_v":
			for x in range(0, ts, 4):
				for y in ts:
					img.set_pixel(o.x + x, o.y + y, base.darkened(0.3))
		"cobble":
			for y in range(0, ts, 5):
				for x in ts:
					img.set_pixel(o.x + x, o.y + y, base.darkened(0.15))
			for x in range(0, ts, 6):
				for y in ts:
					if (y / 5) % 2 == 0:
						img.set_pixel(o.x + x, o.y + y, base.darkened(0.15))
