extends Node2D
## Visual trim only. Local coordinates use the building's feet as their origin.
const WOOD := Color("694332")
const DARK := Color("412d29")
const OAK := Color("b67a49")
const LINEN := Color("f3d9a0")
const SHADOW := Color("30212c64")
var kind: String
var cloth: Color
var seed_value: int
var half: int
var height: int
var radius: int


func setup(town: Dictionary, id: String, at: Vector2, extent: Vector2) -> void:
	kind = id
	var key := hash([GameState.world.world_seed, str(town.id)])
	var palette: Array = Content.cfg("scenery.town_colours", ["#a9433d"])
	cloth = Color(palette[key % palette.size()])
	seed_value = hash([key, id, int(at.x), int(at.y)])
	half = int(extent.x * 0.5)
	height = int(extent.y)
	radius = int(town.layout.get("plaza_radius", 5)) * GameState.world.tile_size


func _box(x: int, y: int, w: int, h: int, colour: Color) -> void:
	draw_rect(Rect2(x, y, w, h), colour)


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var side := 1 if rng.randf() > 0.5 else -1
	if kind == "square":
		_square()
		return
	# Keep the front path clear. The mirrored trim belongs to the same y-sort item.
	draw_set_transform(Vector2.ZERO, 0, Vector2(side, 1))
	if kind == "market_stall":
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		_bunting()
		_crate(-half - 10, -1, Color("bd4b37"))
		_crate(-half - 20, -2, Color("df9b38"))
	elif kind.begins_with("house"):
		var choice := rng.randi_range(0, 5)
		if choice in [1, 2, 4]:
			_planter(half - 10, 1, rng)
		if choice == 2 or choice == 3:
			_planter(-half, 1, rng)
		elif choice == 4:
			_washing(half - 2, -7)
		elif choice in [0, 5]:
			_hedge(half - 6, 0, rng)
	elif kind in ["tavern", "inn", "trading_house", "harbour_master"]:
		_banner(half - 2, -mini(22, height - 5))
		_planter(-half, 1, rng)
	elif kind in ["warehouse", "shipyard", "smithy", "workshop_hall", "stable"]:
		_crate(half - 5, -1, Color("778491") if kind == "smithy" else OAK)


func _planter(x: int, y: int, rng: RandomNumberGenerator) -> void:
	_box(x - 1, y, 13, 2, SHADOW)
	_box(x, y - 4, 11, 5, DARK)
	_box(x + 1, y - 3, 9, 3, WOOD)
	_box(x + 1, y - 3, 8, 1, OAK)
	var petals := [Color("ffd770"), Color("eb7961"), Color("c79ae1"), LINEN]
	var petal: Color = petals[rng.randi() % petals.size()]
	for i in 5:
		var top := y - rng.randi_range(5, 8)
		var xx := x + 2 * i
		_box(xx, top, 3, y - 3 - top, Color("38603d"))
		_box(xx, top, 1, 2, Color("8daa53"))
		if i % 2 == 0:
			_box(xx, top - 1, 3, 2, petal)
			_box(xx + 1, top - 2, 1, 2, petal.lightened(0.4))


func _hedge(x: int, y: int, rng: RandomNumberGenerator) -> void:
	_box(x - 1, y, 16, 2, SHADOW)
	for i in 4:
		var left := x + i * 3
		var top := y - rng.randi_range(6, 10)
		_box(left, top + 2, 6, y - top - 1, Color("304d35"))
		_box(left + 1, top, 4, 6, Color("51733b"))
		_box(left + 1, top, 3, 2, Color("91a751"))
		_box(left + 3, top + 3, 2, 2, Color("b95236"))


func _banner(x: int, y: int) -> void:
	_box(x - 1, y - 2, 2, 10, DARK)
	_box(x, y, 12, 2, DARK)
	_box(x + 1, y, 10, 1, OAK)
	_box(x + 3, y + 2, 8, 11, cloth.darkened(0.38))
	_box(x + 4, y + 2, 6, 10, cloth)
	_box(x + 4, y + 3, 6, 1, LINEN)
	_box(x + 6, y + 5, 2, 5, LINEN)
	_box(x + 5, y + 6, 4, 2, LINEN)
	for i in 3:
		_box(x + 3, y + 13 + i, 3 - i, 1, cloth)
		_box(x + 8 + i, y + 13 + i, 3 - i, 1, cloth)


func _washing(x: int, y: int) -> void:
	_box(x + 14, y - 9, 2, 16, WOOD)
	_box(x, y - 7, 16, 1, DARK)
	for i in 3:
		var c := [LINEN, cloth, Color("8db8b5")][i] as Color
		_box(x + 1 + 4 * i, y - 7, 3, 6 + i % 2, c)
		_box(x + 3 + 4 * i, y - 7, 1, 6, c.darkened(0.22))


func _crate(x: int, y: int, goods: Color) -> void:
	_box(x - 1, y, 12, 2, SHADOW)
	_box(x, y - 8, 10, 9, DARK)
	_box(x + 1, y - 5, 8, 5, WOOD)
	for i in 3:
		_box(x + 1 + 3 * i, y - 9 + i % 2, 2, 3, goods)
		_box(x + 1 + 3 * i, y - 9 + i % 2, 1, 1, goods.lightened(0.5))
	_box(x, y - 6, 10, 1, OAK)
	_box(x + 1, y - 3, 8, 1, OAK)


func _bunting() -> void:
	for dir: int in [-1, 1]:
		var end := mini(50, radius - 15)
		if dir == 1:
			# A short matching standard leaves the notice board and its label visible.
			_banner(end - 3, -20)
			_box(end - 4, -14, 2, 12, DARK)
			continue
		_box(dir * end - 1, -36, 3, 32, DARK)
		_box(dir * end, -35, 1, 30, OAK)
		_box(dir * end - 1, -37, 3, 3, LINEN)
		for i in range(half - 2, end + 1):
			var f := float(i - half + 2) / (end - half + 2)
			var y := roundi(lerpf(-height + 4, -33, f) + 6 * sin(f * PI))
			_box(dir * i, y, 1, 1, DARK)
			if (i - half) % 7 == 2:
				var c := cloth if i % 2 else LINEN
				for j in 6:
					_box(dir * i - 2 + j / 2, y + 1 + j, 5 - 2 * (j / 2), 1, c)


func _square() -> void:
	# A low-contrast stone inlay below the market. Town colours repeat on the flags.
	var ink := Color(cloth.darkened(0.28), 0.63)
	var gold := Color(LINEN, 0.75)
	var dark := Color("473b3866")
	var r := radius - 16
	for i in 96:
		var angle := i * TAU / 96
		var point := (Vector2.from_angle(angle) * r).round()
		_box(int(point.x) - 2, int(point.y) - 2, 5, 5, dark)
		_box(int(point.x) - 1, int(point.y) - 1, 3, 3, gold if i % (2 + seed_value % 3) else ink)
	# Each square has its own pattern of accent stones and compass points.
	var petals := [4, 6, 8][seed_value % 3] as int
	for i in petals:
		var angle := i * TAU / petals
		draw_set_transform(Vector2(0, 20), angle, Vector2.ONE)
		var length := 18 if petals < 8 or i % 2 == 0 else 11
		for j in length:
			var width := 1 + floori(5.0 * (length - j) / length)
			_box(-width, -j, width, 1, ink)
			_box(0, -j, width, 1, gold)
	draw_set_transform(Vector2(0, 20), 0.785398, Vector2.ONE)
	_box(-5, -5, 10, 10, dark)
	_box(-3, -3, 6, 6, gold)
	_box(-2, -2, 4, 4, ink)
