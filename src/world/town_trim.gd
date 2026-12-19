extends Node2D
## Visual trim only. Local coordinates use the building's feet as their origin.
const WOOD := Color("694332")
const DARK := Color("412d29")
const OAK := Color("b67a49")
const LINEN := Color("f3d9a0")
const SHADOW := Color("30212c64")
var _density := Visuals.density()
var frame := 0
var door_time := 0.0


func open_door() -> void:
	door_time = 1.2
	set_process(true)
	queue_redraw()

var district := 4
var yard := ""
var kind: String
var cloth: Color
var seed_value: int
var half: int
var height: int
var radius: int


func setup(town: Dictionary, id: String, at: Vector2, extent: Vector2) -> void:
	district = preload("res://src/world/country.gd").region(town)
	kind = id
	set_process(id in ["square","smithy", "workshop_hall", "market_stall", "inn", "tavern", "trading_house", "harbour_master"])
	if id == "market_stall" and town.id == GameState.legacy.get("port", ""):
		yard = GameState.legacy.get("yard", "")
	var key := hash([GameState.world.world_seed, str(town.id)])
	var palette: Array = Content.cfg("scenery.town_colours", ["#a9433d"])
	cloth = Color(palette[key % palette.size()])
	seed_value = hash([key, id, int(at.x), int(at.y)])
	half = int(extent.x * 0.5)
	height = int(extent.y)
	radius = int(town.layout.get("plaza_radius", 5)) * GameState.world.tile_size


func _process(_delta: float) -> void:
	if door_time > 0:
		door_time = maxf(door_time - _delta, 0)
		queue_redraw()
	var tick := int(Time.get_ticks_msec() / 100) + seed_value % 17
	if frame == tick:
		return
	frame = tick
	if get_viewport_rect().grow(180).has_point(get_global_transform_with_canvas().origin):
		queue_redraw()


func _box(x: int, y: int, w: int, h: int, colour: Color) -> void:
	var density := _density
	var origin := (Vector2(x, y) * density).round()
	var end := (Vector2(x + w, y + h) * density).round()
	draw_rect(Rect2(origin / density, (end - origin) / density), colour)


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var side := 1 if rng.randf() > 0.5 else -1
	if kind == "square":
		_square()
		_fair()
		return
	if kind.begins_with("house") or kind=="inn":
		_facade()
	if door_time > 0 and kind != "market_stall":
		var gap := roundi(9 * sin(PI * door_time / 1.2))
		_box(-5, -14, gap + 1, 14, Color("392431"))
		_box(-5, -12, maxi(1, gap), 11, Color("efae50"))
		_box(-5, 0, gap, 3, Color("ffe29477"))
	# Keep the front path clear. The mirrored trim belongs to the same y-sort item.
	draw_set_transform(Vector2.ZERO, 0, Vector2(side, 1))
	if kind == "market_stall":
		draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		_bunting()
		if yard == "smokehouse":
			_smoking_rack(-half - 23)
		elif yard == "depot":
			_freight_cart(-half - 30)
		else:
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
		if kind in ["smithy", "workshop_hall"]:
			_workbench(-half + 1)


func _workbench(x: int) -> void:
	var working := GameClock.hour_f() >= 7 and GameClock.hour_f() < 18
	_box(x - 1, -1, 18, 2, SHADOW)
	_box(x, -8, 16, 3, DARK)
	for dx in [1, 12]:
		_box(x + dx, -5, 3, 5, WOOD)
		_box(x + dx, -5, 1, 5, OAK)
	if kind == "workshop_hall":
		_box(x - 2, -10, 20, 3, OAK)
		_box(x - 2, -10, 20, 1, LINEN)
		if working:
			var shift := roundi(sin(frame * 0.8) * 3)
			_box(x + 4 + shift, -13, 10, 3, Color("b2c3cc"))
			_box(x + 2 + shift, -14, 3, 4, WOOD)
		return
	_box(x + 4, -12, 8, 4, Color("414759"))
	_box(x + 1, -13, 14, 2, Color("929ca7"))
	if not working:
		return
	var k := frame % 16
	_box(x + 3, -14, 8, 1, Color("ffb039"))
	var pivot := Vector2(x + 16, -14)
	var head := pivot + Vector2(-9, 0).rotated(0.2 + 1.15 * sin(minf(k / 10.0, 1.0) * PI))
	draw_line(pivot, head, OAK, 2)
	_box(roundi(head.x) - 2, roundi(head.y) - 2, 5, 4, DARK)
	_box(roundi(head.x) - 2, roundi(head.y) - 2, 5, 1, Color("afbeca"))
	if k >= 10 and k < 14:
		for dx in [-2, -1, 1, 2]:
			_box(x + 7 + dx * (k - 9), -15 - (k - 9) * (3 - absi(dx)), 1, 2, Color("ffcf52"))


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
	x += roundi(sin(frame * 0.43) * 1.4)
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


func _facade() -> void:
	var edge := half-5
	var top := -height+5
	match district:
		0:
			for i in 14:
				_box(-edge+i/4,-15+i,2,1,WOOD)
				_box(-edge+i/4+1,-15+i,1,1,OAK)
			for j in 9:
				for i in 2+j%4:
					_box(edge-j*2,-18+i*2+j%3,3,3,Color("385238"))
					_box(edge-j*2,-18+i*2+j%3,2,1,Color("8caa46"))
		1:
			for side in [-1,1]:
				var x: int = side*edge-2
				_box(x,-15,5,14,Color("fff0cf"))
				for i in 5:
					_box(x,-14+i*2,5,1,Color("30609b"))
			for j in 5:
				for i in 5:
					_box(edge+3+i*2,-10+j*2+i%2,1,1,LINEN)
		2:
			_box(edge-7,top-7,8,14,DARK)
			for i in 5:
				_box(edge-6,top-6+i*2,6,1,Color("a69b92"))
			_box(edge-8,top-8,10,3,Color("c67845"))
			for j in 3:
				for i in range(-edge,edge-3,5):
					if absi(i)>6:
						_box(i,-7+j*2,4,2,Color("8a8483" if (i+j)%2 else "665d60"))
			for i in 10:
				_box(-5+i,top+absi(i-5),2,2,Color("d58b50"))
		3:
			for i in range(-edge,edge,4):
				_box(i,-18,4,5,Color("e87547" if i%8<4 else "ffd872"))
				_box(i,-13,3,2,Color("c34b54"))
			for i in [-edge,edge-3]:
				_box(i,-13,4,13,Color("dbab6e"))
				_box(i,-13,1,13,LINEN)
			_box(edge+3,-6,2,7,Color("508356"))
			_box(edge+2,-4,5,2,Color("5b9947"))
		4:
			for i in range(-edge,edge):
				_box(i,-19,1,2+posmod(i*7,3),Color("dfa84b" if i%2 else "bb8039"))
			if seed_value%3==0:
				_box(edge,-11,2,11,WOOD)
				for i in 7:
					_box(edge-5+i,-13+i%3,6,6,Color("65853c"))
					_box(edge-3+i,-11+i%4,2,2,Color("d54a31"))

func _fair() -> void:
	var t := frame*0.1
	var x := radius-18
	if district==4:
		_box(x,-22,8,20,LINEN)
		for i in 4:
			var dir := Vector2.from_angle(t*0.6+i*PI/2)
			draw_line(Vector2(x+4,-20),Vector2(x+4,-20)+dir*14,WOOD,2)
			draw_line(Vector2(x+4,-20)+dir*5,Vector2(x+4,-20)+dir*13,LINEN,3)
	if district==3:
		_box(x-6,-8,19,8,Color("b88055"))
		_box(x-5,-8,17,4,Color("53b6b8"))
		for i in 13:
			_box(x-3+i,-17+roundi(pow(i-6,2)*0.26+sin(t*4)),1,2,Color("9bd9d5"))
	if not GameState.Almanac.fair(GameClock.day()):
		return
	var ribbon := Color(["ef9790","f2ce61","e57a3c","8cc3e8"][floori((GameClock.day()-1.0)/GameState.Almanac.length())%4])
	for i in 8:
		var p := Vector2.from_angle(TAU*i/8)*minf(45,radius*0.6)
		p.y += sin(t*3+i)*2
		draw_texture_rect(Visuals.sprite("villager_a" if i%2 else "villager_c"),Rect2(p-Vector2(8,17),Vector2(16,18)),false)
		_box(int(p.x)-3,int(p.y)-19,6,2,ribbon)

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


func _smoking_rack(x: int) -> void:
	_box(x - 2, -1, 25, 3, SHADOW)
	for dx in [0, 18]:
		_box(x + dx, -23, 3, 24, DARK)
		_box(x + dx, -22, 1, 21, OAK)
	_box(x - 1, -22, 23, 3, WOOD)
	_box(x - 1, -22, 23, 1, LINEN)
	for i in 3:
		var left := x + 4 + i * 5
		_box(left + 1, -19, 1, 4, LINEN)
		_box(left, -16, 3, 2, Color("ad6544"))
		_box(left, -13, 4, 6, DARK)
		_box(left, -13, 3, 5, Color("da8650"))
		_box(left, -12, 1, 3, LINEN)
	_box(x + 3, -5, 15, 5, DARK)
	_box(x + 4, -5, 13, 2, Color("c84e28"))
	for i in 4:
		_box(x + 5 + i * 3, -6 + (i + frame) % 2, 2, 2, Color("ffbc53"))


func _freight_cart(x: int) -> void:
	_box(x - 1, -1, 29, 3, SHADOW)
	_crate(x, -8, LINEN)
	_crate(x + 10, -8, Color("daaa51"))
	_box(x - 1, -10, 23, 7, DARK)
	_box(x + 20, -6, 9, 2, WOOD)
	for i in 2:
		_box(x, -9 + 3 * i, 21, 2, OAK)
	for dx in [4, 17]:
		var hub := Vector2(x + dx, -3)
		draw_circle(hub, 4, DARK)
		draw_circle(hub, 3, WOOD)
		draw_circle(hub, 1, LINEN)
