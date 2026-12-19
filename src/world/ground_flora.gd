extends TileMapLayer
## One cached atlas of little plant communities. The map chooses species in
## drifts and individual silhouettes by cell, without rolling the gameplay RNG.
const SIZE := 24
const FORMS := 10
const GROUPS := {
	"grass": ["buttercup", "poppy", "lupin", "oats"],
	"forest_floor": ["fern", "foxglove", "woodruff", "fern"],
	"hills": ["heather", "oats", "thistle"],
	"swamp": ["rush", "fern"], "bog_water": ["lily"],
	"sand": ["shell", "dune"], "desert_sand": ["aloe", "dune"],
	"water": ["wave"], "deep_water": ["wave"]}
const BLOOMS := {"buttercup": "ffcf58", "poppy": "ed6851", "lupin": "a499ef",
	"foxglove": "db83a7", "woodruff": "f4ecd0", "heather": "c584b3",
	"oats": "ddbd78", "thistle": "a48ac2", "rush": "9b633b", "dune": "e3c282"}
static var atlas: TileSet
static var kinds: Array = []
var _rows := {}
var _noise := FastNoiseLite.new()
var _seed: int


func setup(w: WorldModel) -> void:
	_seed = w.world_seed
	_noise.seed = _seed
	_noise.frequency = 0.076
	_noise.fractal_octaves = 2
	if atlas == null:
		_build()
	tile_set = atlas
	var breeze := ShaderMaterial.new()
	breeze.shader = preload("res://src/shaders/sway_tiles.gdshader")
	var moving := PackedFloat32Array()
	moving.resize(96)
	for i in kinds.size():
		moving[i] = 1.0 if BLOOMS.has(kinds[i]) or kinds[i] == "fern" else 0.0
	breeze.set_shader_parameter("sway_rows", moving)
	breeze.set_shader_parameter("cell", float(SIZE))
	breeze.set_shader_parameter("wave_row", kinds.find("wave"))
	material = breeze
	scale = Vector2.ONE * w.tile_size / float(SIZE)
	var density: Dictionary = Content.cfg("scenery.density", {})
	for ground in GROUPS:
		var choices := PackedInt32Array()
		for species in GROUPS[ground]:
			choices.append(kinds.find(species))
		_rows[Content.index_of("tiles", ground)] = [float(density.get(ground, 0)), choices]


func sample(x: int, y: int, ground: int) -> Vector2i:
	if not _rows.has(ground):
		return Vector2i(-1, -1)
	var data: Array = _rows[ground]
	var roll := WorldModel.hash2(x, y, _seed + 341)
	if roll >= float(data[0]) * 2.1:
		return Vector2i(-1, -1)
	var patch := _noise.get_noise_2d(x, y)
	if roll >= float(data[0]) * clampf(0.85 + 2.2 * patch, 0.12, 2.1):
		return Vector2i(-1, -1)
	var choices: PackedInt32Array = data[1]
	var mix := _noise.get_noise_2d(x + 738, y - 432) * 0.85 + 0.5
	var row := choices[clampi(floori(mix * choices.size()), 0, choices.size() - 1)]
	return Vector2i(int(WorldModel.hash2(x, y, _seed + 345) * FORMS), row)


static func _build() -> void:
	for group in GROUPS.values():
		for kind in group:
			if not kinds.has(kind):
				kinds.append(kind)
	var image := Image.create_empty(SIZE * FORMS, SIZE * kinds.size(), false, Image.FORMAT_RGBA8)
	for row in kinds.size():
		for col in FORMS:
			var stamp := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
			var rng := RandomNumberGenerator.new()
			rng.seed = hash([kinds[row], col, 839])
			_paint(stamp, kinds[row], rng)
			image.blit_rect(stamp, Rect2i(0, 0, SIZE, SIZE), Vector2i(col, row) * SIZE)
	var source := TileSetAtlasSource.new()
	# The sway shader addresses the atlas by unpadded texel row.
	source.use_texture_padding = false
	source.texture = ImageTexture.create_from_image(image)
	source.texture_region_size = Vector2i.ONE * SIZE
	atlas = TileSet.new()
	atlas.tile_size = source.texture_region_size
	atlas.add_source(source, 0)
	for row in kinds.size():
		for col in FORMS:
			source.create_tile(Vector2i(col, row))


static func _paint(im: Image, kind: String, rng: RandomNumberGenerator) -> void:
	var dry := kind in ["aloe", "dune", "oats"]
	var shade := Color("80613b") if dry else Color("264b39")
	var leaf := Color("b79f5c") if dry else Color("558547")
	var light := Color("e4ce84") if dry else Color("98b758")
	var count := rng.randi_range(2, 5)
	if kind in ["fern", "heather", "aloe"]:
		count += 3
	if kind == "shell":
		count = rng.randi_range(1, 3)
	for i in count:
		var x := rng.randi_range(5, 18)
		var y := rng.randi_range(10, 21)
		if kind == "wave":
			im.fill_rect(Rect2i(x - 3, y, 6, 1), Color("98ddd765"))
			im.fill_rect(Rect2i(x + 3, y - 1, 2, 1), Color("d7f7e780"))
			continue
		im.fill_rect(Rect2i(x - 4, y, 9, 2), Color("30263744"))
		if kind == "shell" and i == 0 and rng.randf() < 0.38:
			var coral := Color("d27244")
			im.fill_rect(Rect2i(x - 3, y - 2, 7, 1), coral)
			im.fill_rect(Rect2i(x, y - 5, 1, 4), coral)
			for j in 3:
				im.set_pixel(x - j, y - 1 + j, coral)
				im.set_pixel(x + j, y - 1 + j, coral)
			im.set_pixel(x, y - 2, Color("ffd594"))
			continue
		if kind == "shell":
			im.fill_rect(Rect2i(x - 2, y - 2, 4, 3), Color("b47758"))
			im.fill_rect(Rect2i(x - 2, y - 2, 4, 2), Color("f1b996"))
			im.fill_rect(Rect2i(x - 1, y - 3, 2, 3), Color("fff0cb"))
			continue
		if kind == "lily":
			im.fill_rect(Rect2i(x - 4, y - 3, 8, 4), shade)
			im.fill_rect(Rect2i(x - 3, y - 4, 6, 4), leaf)
			im.fill_rect(Rect2i(x - 2, y - 4, 3, 1), light)
			if i == 0:
				im.fill_rect(Rect2i(x, y - 6, 3, 3), Color("edb3c4"))
				im.set_pixel(x + 1, y - 6, Color.WHITE)
			continue
		if kind == "fern":
			# A single fan of arcing fronds, each with a shaded lower edge.
			for side: int in [-1, 1]:
				for frond in 3:
					var height := rng.randi_range(5, 8) + 2 * frond
					for j in 9:
						var u := j / 8.0
						var px := 11 + side * roundi(u * (9 - frond * 3))
						var py := 20 - roundi(height * u * (2.4 - 1.5 * u))
						im.fill_rect(Rect2i(px - 1, py, 3, 2), shade)
						im.fill_rect(Rect2i(px - 1, py, 2, 1), Color("55864b"))
						if j % 2 == 0:
							im.set_pixel(px + side, py - 1, Color("85a553"))
			return
		for dir: int in [-1, 1]:
			var h := rng.randi_range(2, 4)
			for j in h:
				var px: int = x + dir * j
				im.fill_rect(Rect2i(px - 1, y - j, 3, 1), shade)
				im.set_pixel(px, y - j - 1, light if j == h - 1 else leaf)
		if not BLOOMS.has(kind):
			continue
		var top := y - rng.randi_range(4, 8)
		im.fill_rect(Rect2i(x, top, 1, y - top), leaf)
		var flower := Color(BLOOMS[kind])
		if kind in ["lupin", "foxglove", "oats", "rush", "dune"]:
			im.fill_rect(Rect2i(x - 1, top, 2, 4), flower.darkened(0.26))
			for j in 3:
				im.set_pixel(x - j % 2, top + j, flower)
		else:
			im.fill_rect(Rect2i(x - 1, top, 3, 2), flower)
			im.set_pixel(x, top + 1, Color("e59a44"))
		im.set_pixel(x, top - 1, flower.lightened(0.45))
