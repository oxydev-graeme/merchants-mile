extends Node2D
const C := preload("res://src/world/country.gd")
const Animals := preload("res://art/hd/woodland/estate_animals.png")
const Wings := preload("res://art/hd/woodland/estate_detail.png")
var bank_tile := Vector2i.MAX
var seen_tile := Vector2i.MAX
var sites := {}
var pools := {}
var place := ""
const MANOR_REACH := 4.5
const MANORS := [preload("res://art/hd/woodland/manor.png"), preload("res://art/hd/woodland/manor_clock.png"), preload("res://art/hd/woodland/manor_glass.png")]
var manor_type := 0

func place_manors(entities: Node2D) -> void:
	var w := GameState.world
	for door: Vector2i in w.manor_doors:
		var body := StaticBody2D.new()
		body.position = w.tile_center(door)
		var rect := w.manor_rect(door)
		var collider := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = rect.size
		collider.shape = shape
		collider.position = rect.get_center() - body.position
		body.add_child(collider)
		var sprite := Sprite2D.new()
		sprite.texture = MANORS[w.manor_doors[door]]
		sprite.scale = Vector2.ONE / 3.0
		sprite.position.y = -18
		body.add_child(sprite)
		entities.add_child(body)

var water := ""
var clock := 0.0
var tick := 0.0
var rain_until := -1.0

func near_manor(pos: Vector2) -> bool:
	var w := GameState.world
	var reach := MANOR_REACH * w.tile_size
	for door: Vector2i in sites:
		if sites[door] == "Manor" and pos.distance_squared_to(w.tile_center(door)) <= reach * reach:
			manor_type = w.manor_doors[door]
			return true
	return false

func _process(delta: float) -> void:
	clock += delta
	if tick>clock or not GameState.player_px.is_finite():
		return
	tick = clock+0.1
	var w := GameState.world
	var tile := w.tile_of(GameState.player_px)
	if float(Weather.now().rain)>0:
		rain_until = GameClock.total_hours+18
	if tile!=bank_tile:
		bank_tile = tile
		water = C.bank(tile)
	if seen_tile==Vector2i.MAX or (seen_tile-tile).length_squared()>9:
		_scan(tile)
	place = ""
	var b: Dictionary = GameState.player.get("country",{})
	if b.get("town","")!="" and (Vector2i(b.x,b.y)-tile).length_squared()<=6:
		place = "Gate"
	elif GameState.current_town_id!="":
		if GameClock.day()%8==0 and GameClock.is_night() and GameState.player_px.distance_to(w.town_position(GameState.current_town_id)) < 26:
			place = "Trader"
	else:
		var nearest := 7
		for p: Vector2i in sites:
			var distance := (tile-p).length_squared()
			if distance < nearest and sites[p] in ["Stones","Fox"]:
				nearest = distance
				place = sites[p]
	queue_redraw()

func _scan(tile: Vector2i) -> void:
	seen_tile = tile
	var w := GameState.world
	sites.clear()
	pools.clear()
	for door: Vector2i in w.manor_doors:
		if tile.distance_squared_to(door) < 32*32:
			sites[door] = "Manor"
	var waters := [Content.index_of("tiles","water"),Content.index_of("tiles","bog_water"),Content.index_of("tiles","deep_water")]
	for y in range(tile.y-18,tile.y+19):
		for x in range(tile.x-24,tile.x+25):
			var n := hash([w.world_seed,x,y])
			if n%11!=0 or not w.in_bounds(x,y):
				continue
			var p := Vector2i(x,y)
			if w.manor_doors.has(p):
				continue
			elif w.ground_at(x,y) in waters:
				var activity := n%5
				if activity==0:
					# Two pads span more than one tile. Keep their edges in water.
					var freshwater := w.biome_id(w.biome_at(x,y)) not in ["ocean","deep_ocean","beach"]
					if n%15!=0 or not freshwater or w.ground_at(x-1,y) not in waters or w.ground_at(x+1,y) not in waters:
						activity = 2
				pools[p] = activity
			elif w.biome_id(w.biome_at(x,y))=="forest" and w.is_walkable(p) and not w.is_override(p):
				var kind := WorldModel.woodland_kind(n)
				if kind == "":
					continue
				if kind!="Caps":
					var clear := 0
					for dir in [Vector2i.LEFT,Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN]:
						if w.is_walkable(p+dir):
							clear += 1
					if clear<3:
						continue
				sites[p] = kind

func _animal(i: int,p: Vector2) -> void:
	var pose := 1 if sin(clock * 1.8 + p.x) > 0.4 else 0
	draw_texture_rect_region(Animals, Rect2(p.snapped(Vector2.ONE / 3), Vector2(16,24)), Rect2(i*48,pose*72,48,72))

func _glowcap(at: Vector2, phase: float) -> void:
	draw_circle(at, 4.0, Color(0.25,0.94,0.88,0.08+0.035*sin(clock+phase)))
	draw_circle(at, 2.4, Color("65ffda2a"))
	draw_set_transform(at.snapped(Vector2.ONE/3), 0, Vector2.ONE/3)
	draw_rect(Rect2(-4,7,10,3),Color("15283270"))
	draw_rect(Rect2(-1,1,3,7),Color("577d7b"))
	draw_rect(Rect2(-1,1,1,6),Color("b9eee3"))
	draw_rect(Rect2(-5,0,11,3),Color("316568"))
	draw_rect(Rect2(-5,-1,11,2),Color("48b6ad"))
	draw_rect(Rect2(-4,-3,9,3),Color("74e1c7"))
	draw_rect(Rect2(-2,-4,5,2),Color("bbf7cc"))
	draw_rect(Rect2(-3,-2,2,1),Color.WHITE)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	var w := GameState.world
	var b: Dictionary = GameState.player.get("country",{})
	if b.get("town","")!="":
		var home := w.tile_center(Vector2i(b.x,b.y))
		draw_rect(Rect2(home-Vector2(8,14),Vector2(16,12)),Color("905331"))
		draw_rect(Rect2(home-Vector2(4,10),Vector2(8,9)),Color("ffdf87"))
		for i in b.rooms.size():
			var x: int = (i+1)/2*17*(1 if i%2==0 else -1)
			draw_texture_rect_region(Wings,Rect2(home+Vector2(x-12,-40),Vector2(24,48)),Rect2(C.ROOMS.keys().find(b.rooms.keys()[i])*120,0,120,240))
	if GameClock.day()%8==0 and GameClock.is_night() and GameState.current_town_id!="":
		var square := w.town_position(GameState.current_town_id)
		draw_texture(Visuals.sprite("hired_trader"),square-Vector2(6,16))
		draw_circle(square-Vector2(0,20),2,Color("fff8c3"))
	for p: Vector2i in sites:
		var center := w.tile_center(p)
		match sites[p]:
			"Caps":
				if GameClock.total_hours<=rain_until:
					for i in 4:
						draw_texture_rect(Visuals.item("glowcap"),Rect2(center+Vector2(i*4,-i%2*3),Vector2(7,8)),false)
			_:
				if sites[p]=="Fox":
					_animal(5,center-Vector2(8,20))
				elif sites[p]=="Stones":
					draw_texture_rect(preload("res://art/hd/woodland/standing_stones.png"),Rect2(center-Vector2(16,21),Vector2(32,24)),false)
				for offset in [Vector2(-13,6),Vector2(-8,8),Vector2(12,5)]:
					_glowcap(center+offset,offset.x)
	for p: Vector2i in pools:
		var center := w.tile_center(p)
		var t := clock+p.x+p.y
		var fish := center+Vector2(sin(t)*4,cos(t)*2)
		draw_set_transform(fish.snapped(Vector2.ONE/3),0,Vector2(1 if cos(t)>0 else -1,1)/3)
		draw_colored_polygon(PackedVector2Array([Vector2(-10,-4),Vector2(-5,-1),Vector2(1,-4),Vector2(7,-2),Vector2(9,1),Vector2(3,3),Vector2(-4,2),Vector2(-10,4)]),Color("12354991"))
		draw_rect(Rect2(0,-3,5,1),Color("8ac9c666"))
		draw_rect(Rect2(5,-1,2,2),Color("10304199"))
		draw_set_transform(Vector2.ZERO)
		if pools[p]==0:
			for i in [-1,1]:
				draw_texture_rect_region(preload("res://art/hd/woodland/waterlilies.png"),Rect2(center+Vector2(i*5-6,-4),Vector2(12,8)),Rect2(24*(i+1),0,48,32))
			var jump := clampf(sin(t)*3,-1,1)
			var feet := center+Vector2(jump*5,-5*(1-absf(jump)))
			draw_texture_rect_region(Animals,Rect2(feet-Vector2(5,13),Vector2(10,15)),Rect2(288,0,48,72))
			var q := center+Vector2(sin(t*2)*9,-9+cos(t*3)*3)
			draw_set_transform(q,0,Vector2.ONE/3)
			for side in [-1,1]:
				var span := 4+sin(t*24)*2
				draw_line(Vector2(2,0),Vector2(-3,side*span),Color("92e0d5bf"),2)
				draw_line(Vector2(4,0),Vector2(7,side*span),Color("d0f9e2bf"),2)
			draw_rect(Rect2(-8,-1,14,2),Color("174455"))
			draw_rect(Rect2(0,-1,5,1),Color("3ef1de"))
			draw_set_transform(Vector2.ZERO)
		elif pools[p]==1 and w.is_walkable(p+Vector2i.LEFT):
			_animal(4,center+Vector2(-21,-21))
