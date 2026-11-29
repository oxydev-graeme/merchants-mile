class_name TerrainBlend
extends RefCounted
## Soft biome edges. Each ground tile in data/tiles.json can have a "blend" priority; where a
## higher-priority terrain touches a lower one, it spills a few pixels over the border as an
## overlay tile (edges, rounded outer corners, filleted inner corners), drawn on blend layers
## between the ground and the objects. It is purely visual: walkability stays per tile.
##
## The overlays are cut from the terrain's own texture with masks generated here, so any ground
## art (or placeholder) blends with no extra art. Masks come from the 8-neighbour pattern
## reduced to the 47 shapes that look different, times 4 for the cell's x/y parity (the edge
## wobble runs over two tiles so it doesn't repeat every tile, and parity also picks the texture
## variant). Tuning lives in config.json "blend".
##
## Atlas source 1 in the shared TileSet: column = shape * 4 + parity, row = blend terrain.

const SOURCE_ID := 1
const N := 1
const NE := 2
const E := 4
const SE := 8
const S := 16
const SW := 32
const W := 64
const NW := 128
## Neighbour offsets in bit order (N, NE, E, SE, S, SW, W, NW).
const DIRS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1),
		Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1)]

static var _tables_ready := false
static var _prio := PackedInt32Array()      ## per tile index; -1 = takes no part in blending
static var _row := PackedInt32Array()       ## per tile index: atlas row, or -1
static var _shape := PackedInt32Array()     ## raw 8-bit mask -> shape index (0..46)
static var _shape_masks := PackedInt32Array()  ## shape index -> canonical 8-bit mask


static func _init_tables() -> void:
	if _tables_ready:
		return
	_tables_ready = true
	_prio.clear()
	_row.clear()
	var rows := 0
	for id in Content.ids("tiles"):
		var te := Content.get_entry("tiles", id)
		var p := -1
		if str(te.get("layer", "ground")) == "ground" and te.has("blend"):
			p = int(te.get("blend"))
		_prio.append(p)
		_row.append(rows if p >= 0 else -1)
		if p >= 0:
			rows += 1
	_shape.resize(256)
	_shape_masks.clear()
	var seen := {}
	for m in 256:
		var c := canonical(m)
		if not seen.has(c):
			seen[c] = _shape_masks.size()
			_shape_masks.append(c)
	for m in 256:
		_shape[m] = seen[canonical(m)]


## A diagonal only matters when neither of its two edges is set (otherwise the edge covers it).
static func canonical(m: int) -> int:
	if m & (N | E):
		m &= ~NE
	if m & (E | S):
		m &= ~SE
	if m & (S | W):
		m &= ~SW
	if m & (W | N):
		m &= ~NW
	return m


static func shape_count() -> int:
	_init_tables()
	return _shape_masks.size()


static func priority(tile_index: int) -> int:
	_init_tables()
	return _prio[tile_index]


# --- Atlas -------------------------------------------------------------------

## Adds the overlay atlas to the TileSet as source SOURCE_ID (no collision).
static func add_source(tileset: TileSet) -> void:
	_init_tables()
	var ts := tileset.tile_size.x
	var cols := _shape_masks.size() * 4
	var blend_rows: Array[int] = []
	for i in _row.size():
		if _row[i] >= 0:
			blend_rows.append(i)
	if blend_rows.is_empty():
		return
	var masks: Array[Image] = []
	for shape in _shape_masks.size():
		for parity in 4:
			masks.append(mask_image(_shape_masks[shape], parity, ts))
	var atlas := Image.create_empty(ts * cols, ts * blend_rows.size(), false, Image.FORMAT_RGBA8)
	for tile_index in blend_rows:
		var strip := TilePalette.strip(tile_index)
		var tiles: Array[Image] = []
		for v in 4:
			tiles.append(strip.get_region(Rect2i((v % TilePalette.VARIANTS) * ts, 0, ts, ts)))
		var y := _row[tile_index] * ts
		for col in cols:
			atlas.blit_rect_mask(tiles[col % 4], masks[col], Rect2i(0, 0, ts, ts), Vector2i(col * ts, y))
	var src := TileSetAtlasSource.new()
	src.texture = ImageTexture.create_from_image(atlas)
	src.texture_region_size = Vector2i(ts, ts)
	tileset.add_source(src, SOURCE_ID)
	for r in blend_rows.size():
		for col in cols:
			src.create_tile(Vector2i(col, r))


## Edge wobble along a border, in px (positive = reaches further). Periodic over two tiles and
## zero at every tile corner, so neighbouring cells and corner pieces always meet up.
static func _wobble(u: float, ts: float, amp: float, a: float, b: float) -> float:
	var second := fposmod(u, ts * 2.0) >= ts
	var t := fposmod(u, ts) / ts
	var hump := (b if second else a) * sin(PI * t)
	var ripple := 0.55 * sin(TAU * t) * (-1.0 if second else 1.0)
	return amp * (hump + ripple)


## Polynomial smooth minimum: rounds the inside of an L where two edges meet.
static func _smin(a: float, b: float, k: float) -> float:
	if k <= 0.0:
		return minf(a, b)
	var h := maxf(k - absf(a - b), 0.0) / k
	return minf(a, b) - h * h * k * 0.25


## Alpha mask (white = overlay) for one canonical neighbour mask and parity (bit0 = odd x,
## bit1 = odd y). Public so tests and tools can inspect shapes.
static func mask_image(m: int, parity: int, ts: int) -> Image:
	var depth := Content.cfg_f("blend.depth", 5.0)
	var amp := Content.cfg_f("blend.wobble", 1.6)
	var fillet := Content.cfg_f("blend.fillet", 5.0)
	var dither := bool(Content.cfg("blend.dither", true))
	var f := float(ts)
	var img := Image.create_empty(ts, ts, false, Image.FORMAT_RGBA8)
	var ox := f if parity & 1 else 0.0
	var oy := f if parity & 2 else 0.0
	for y in ts:
		for x in ts:
			var px := x + 0.5
			var py := y + 0.5
			var wh := _wobble(ox + px, f, amp, 1.0, -0.7)
			var wv := _wobble(oy + py, f, amp, -0.8, 1.0)
			var e := INF
			if m & N: e = _smin(e, py - wh, fillet)
			if m & S: e = _smin(e, f - py - wh, fillet)
			if m & W: e = _smin(e, px - wv, fillet)
			if m & E: e = _smin(e, f - px - wv, fillet)
			if m & NW: e = minf(e, Vector2(px, py).length())
			if m & NE: e = minf(e, Vector2(f - px, py).length())
			if m & SW: e = minf(e, Vector2(px, f - py).length())
			if m & SE: e = minf(e, Vector2(f - px, f - py).length())
			var on := e < depth or (dither and e < depth + 1.0 and (x + y) % 2 == 0)
			img.set_pixel(x, y, Color(1, 1, 1, 1) if on else Color(0, 0, 0, 0))
	return img


# --- Placement ---------------------------------------------------------------

## Overlay cells for one chunk as a flat PackedInt32Array of [x, y, layer, atlas_col, atlas_row]
## groups. Pure (reads the world only), so it can move to a worker thread with chunk_tiles().
static func chunk_overlays(world: WorldModel, c: Vector2i, max_layers: int = -1) -> PackedInt32Array:
	_init_tables()
	if max_layers < 0:
		max_layers = Content.cfg_i("blend.layers", 3)
	var out := PackedInt32Array()
	if not bool(Content.cfg("blend.enabled", true)):
		return out
	var cs := world.chunk_size
	var pw := cs + 2
	var ox := c.x * cs - 1
	var oy := c.y * cs - 1
	var g := PackedInt32Array()
	g.resize(pw * pw)
	for y in pw:
		for x in pw:
			g[y * pw + x] = world.ground_at(ox + x, oy + y)
	var prios: Array[int] = []
	for ly in cs:
		for lx in cs:
			var i := (ly + 1) * pw + lx + 1
			var pg := _prio[g[i]]
			if pg < 0:
				continue
			# Distinct higher-priority neighbours, lowest first.
			prios.clear()
			for d in 8:
				var n := g[i + DIRS[d].y * pw + DIRS[d].x]
				var pn := _prio[n]
				if pn > pg and not prios.has(pn):
					prios.append(pn)
			if prios.is_empty():
				continue
			prios.sort()
			var start := maxi(0, prios.size() - max_layers)
			var x := ox + lx + 1
			var y := oy + ly + 1
			var parity := (x & 1) | ((y & 1) << 1)
			for k in range(start, prios.size()):
				var p := prios[k]
				var m := 0
				var terrain := -1
				for d in 8:
					var n := g[i + DIRS[d].y * pw + DIRS[d].x]
					if _prio[n] >= p:
						m |= 1 << d
					if _prio[n] == p:
						terrain = n
				out.append_array([x, y, k - start, _shape[m] * 4 + parity, _row[terrain]])
	return out
