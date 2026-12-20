extends Node2D
## Visual trim only. Local coordinates use the building's feet as their origin.
const WOOD := Color("694332")
const DARK := Color("412d29")
const OAK := Color("b67a49")
const LINEN := Color("f3d9a0")
const SHADOW := Color("30212c64")
var _density := Visuals.density()
var frame := 0
var _flag_tick := -1
const FLAGS := ["market_stall", "inn", "tavern", "trading_house", "harbour_master"]
var door_time := 0.0


func open_door() -> void:
	if not DOORS.has(kind):
		return
	door_time = 1.2 - minf(door_time, 1.2 - door_time)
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
	set_process(id in ["windmill", "square","smithy", "workshop_hall", "market_stall", "inn", "tavern", "trading_house", "harbour_master"])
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
	var flutter := int(Time.get_ticks_msec() / 50) if kind in FLAGS else 0
	if frame == tick and kind != "windmill" and flutter == _flag_tick:
		return
	_flag_tick = flutter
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
	if door_time > 0:
		_draw_door()
	if kind == "windmill":
		_windmill()
		return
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
		if kind == "workshop_hall":
			_workbench(-half + 1)


func _workbench(x: int) -> void:
	draw_texture_rect(preload("res://art/hd/woodland/joinery.png"), Rect2(x-2,-15,20,16), false)
	draw_texture_rect(Visuals.item("timber"), Rect2(x,-14,10,8), false)


func _planter(x: int, y: int, rng: RandomNumberGenerator) -> void:
	var slot := rng.randi_range(0,3)
	draw_texture_rect_region(preload("res://art/hd/woodland/flower_boxes.png"), Rect2(x-1,y-9,13,10), Rect2(slot*26,0,26,20))


func _hedge(x: int, y: int, _rng: RandomNumberGenerator) -> void:
	draw_texture_rect(preload("res://art/hd/woodland/hawthorn.png"), Rect2(x-4, y-11, 22, 12), false)


func _windmill() -> void:
	draw_texture_rect(preload("res://art/hd/woodland/post_mill.png"), Rect2(-20,-64,40,64), false)
	var hub := Vector2(0,-41)
	var angle := Time.get_ticks_msec() * 0.00035 + seed_value % 31
	for i in 4:
		draw_set_transform(hub, angle + i * PI / 2, Vector2.ONE * 0.5)
		draw_texture(preload("res://art/hd/woodland/flax_sail.png"), Vector2(-14,-46))
	draw_set_transform(hub, 0, Vector2.ONE * 0.5)
	draw_rect(Rect2(-4,-3,8,6), DARK)
	draw_rect(Rect2(-3,-4,6,8), DARK)
	draw_rect(Rect2(-3,-3,6,5), WOOD)
	draw_rect(Rect2(-2,-2,4,4), OAK)
	draw_rect(Rect2(-1,-1,2,2), LINEN)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)


# Interior bounds in source texels, left/right arch insets per row, hinge style.
const DOORS := {
	"inn": [Rect2i(28,44,9,14), [Vector2i(3,2),Vector2i(2,1),Vector2i(0,1)], "left"],
	"tavern": [Rect2i(35,50,10,14), [Vector2i(3,2),Vector2i(2,1)], "left"],
	"trading_house": [Rect2i(26,34,7,12), [Vector2i(3,2),Vector2i(2,1)], "left"],
	"harbour_master": [Rect2i(16,33,6,12), [], "left"],
	"customs_house": [Rect2i(26,34,9,15), [], "right"],
	"warehouse": [Rect2i(27,29,14,17), [], "pair"],
	"stable": [Rect2i(14,38,28,18), [], "pair"],
}


func _draw_door() -> void:
	var tex := Visuals.sprite(kind) as HdTexture
	if not tex:
		return
	var spec: Array = DOORS[kind]
	var door: Rect2i = spec[0]
	var swing := smoothstep(0, 0.32, 1.2 - door_time) * smoothstep(0, 0.45, door_time)
	draw_set_transform(Vector2(-half,-height), 0, Vector2.ONE / tex.k)
	for row in door.size.y:
		var inset: Vector2i = spec[1][row] if row < spec[1].size() else Vector2i.ZERO
		if kind == "stable" and row >= 12:
			inset.y = 3
		var strip := Rect2(door.position.x + inset.x, door.position.y + row, door.size.x - inset.x - inset.y, 1)
		var light := pow(float(row + 1) / door.size.y, 4)
		draw_rect(strip, Color("241925").lerp(Color("cc8849"), light))
		# Fold the painted planks and ironwork toward their hinges.
		if spec[2] == "pair":
			strip.size.x = door.size.x / 2
			_leaf(tex.inner, strip, swing, false)
			strip.position.x += strip.size.x
			strip.size.x -= inset.y
		_leaf(tex.inner, strip, swing, spec[2] != "left")
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)


func _leaf(texture: Texture2D, source: Rect2, swing: float, right: bool) -> void:
	var dest := source
	dest.size.x = roundf(source.size.x * (1.0 - swing * 0.87))
	if right:
		dest.position.x = source.end.x - dest.size.x
	if dest.size.x > 0:
		draw_texture_rect_region(texture, dest, source, Color.WHITE.darkened(swing * 0.42))


func _banner(x: int, y: int) -> void:
	const SILK := preload("res://art/hd/woodland/silk_banner.png")
	_box(x-1,y-2,2,9,DARK)
	_box(x,y,12,2,DARK)
	_box(x,y,11,1,OAK)
	_box(x+11,y-1,1,2,LINEN)
	var t := Time.get_ticks_msec() * 0.001 + seed_value % 17
	var gust := 0.55 + 0.45 * sin(t * 1.27)
	var origin := Vector2(x+3, y+1)
	for row in 28:
		var f := row / 27.0
		var wave := t * 4.1 - f * 5.3
		var drift := gust * f * f * (3.6 + sin(wave) * 2.5) + f * sin(wave * 1.7)
		var shade := 0.13 * f * (1.0 + cos(wave))
		var dest := Rect2(origin + Vector2(roundf(drift),row) * 0.5,Vector2(8,0.5))
		draw_texture_rect_region(SILK,dest,Rect2(0,row,16,1),cloth.lightened(0.12).darkened(shade))
		draw_texture_rect_region(SILK,dest,Rect2(16,row,16,1),Color.WHITE.darkened(shade))


func _washing(x: int, y: int) -> void:
	_box(x + 14, y - 9, 2, 16, WOOD)
	_box(x, y - 7, 16, 1, DARK)
	for i in 3:
		var c := [LINEN, cloth, Color("8db8b5")][i] as Color
		_box(x + 1 + 4 * i, y - 7, 3, 6 + i % 2, c)
		_box(x + 3 + 4 * i, y - 7, 1, 6, c.darkened(0.22))


func _crate(x: int, y: int, goods: Color) -> void:
	var slot := 1
	if goods == Color("778491"):
		slot = 2
	elif goods == Color("bd4b37"):
		slot = 0
	elif goods == LINEN:
		slot = 3
	draw_texture_rect_region(preload("res://art/hd/woodland/goods_crates.png"), Rect2(x,y-9,11,10),Rect2(slot*22,0,22,20))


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
	# Let the regional material colour the actual roof and plaster. Keep windows clear.
	if district == 0 or (district == 4 and seed_value % 3 == 0):
		_moss()


func _moss() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var eave := 28 if kind == "house_c" else 21
	draw_set_transform(Vector2(-half,-height), 0, Vector2.ONE / _density)
	for tuft in rng.randi_range(2, 5):
		var x := rng.randi_range(7, 19)
		var y := eave - rng.randi_range(0, 2)
		for dx in rng.randi_range(2, 5):
			var h := rng.randi_range(1, 3)
			draw_rect(Rect2(x+dx,y-h+2,1,h), Color("364032"))
			draw_rect(Rect2(x+dx,y-h+1,1,h), Color("69743b"))
			if rng.randf() < 0.55:
				draw_rect(Rect2(x+dx,y-h+1,1,1), Color("a4a453"))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)


func _fair() -> void:
	var t := frame*0.1
	var x := radius-18
	if district == 3:
		var well := Visuals.sprite("well")
		draw_texture(well,Vector2(x-12-well.get_width()*0.5,-well.get_height()))
	if not GameState.Almanac.fair(GameClock.day()):
		return
	var ribbon := Color(["ef9790","f2ce61","e57a3c","8cc3e8"][floori((GameClock.day()-1.0)/GameState.Almanac.length())%4])
	for i in 8:
		var p := Vector2.from_angle(TAU*i/8)*minf(45,radius*0.6)
		p.y += sin(t*3+i)*2
		draw_texture(Visuals.sprite("villager_a" if i%2 else "villager_c"),p-Vector2(6,16))
		_box(int(p.x)-3,int(p.y)-16,6,2,ribbon)

func _square() -> void:
	# A low-contrast stone inlay below the market. Town colours repeat on the flags.
	var r := radius - 16
	var count := maxi(16,roundi(TAU*r/4.0))
	for i in count:
		var angle := i * TAU / count
		var p := (Vector2.from_angle(angle) * r * 2).round() / 2
		var stone := Color("ccb58e88") if i%4 else Color(cloth,0.55)
		draw_rect(Rect2(p-Vector2(1.5,1),Vector2(3,2.5)),Color("493b3966"))
		draw_rect(Rect2(p-Vector2(1,1),Vector2(2,2)),stone)
		draw_rect(Rect2(p-Vector2(1,1),Vector2(1.5,0.5)),Color("ffebc877"))
	draw_texture_rect(preload("res://art/hd/woodland/compass_rose.png"),Rect2(-22,-2,44,44),false,Color(1,1,1,0.79))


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
	draw_texture_rect(preload("res://art/hd/woodland/sack_cart.png"),Rect2(x,-18,24,19),false)
