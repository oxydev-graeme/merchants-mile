extends Node2D
const C := preload("res://src/world/country.gd")
const Animals := preload("res://art/interiors/critters.png")
const Wings := preload("res://art/interiors/wings.png")
var bank_tile := Vector2i.MAX
var seen_tile := Vector2i.MAX
var sites := {}
var pools := {}
var place := ""
var water := ""
var clock := 0.0
var tick := 0.0
var rain_until := -1.0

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
		if GameClock.day()%8==0 and GameClock.is_night() and GameState.player_px.distance_to(w.town_position(GameState.current_town_id))<66:
			place = "Trader"
	else:
		for p: Vector2i in sites:
			if (tile-p).length_squared()<=6 and sites[p]!="Caps":
				place = sites[p]
				break
	queue_redraw()

func _scan(tile: Vector2i) -> void:
	seen_tile = tile
	var w := GameState.world
	sites.clear()
	pools.clear()
	var waters := [Content.index_of("tiles","water"),Content.index_of("tiles","bog_water"),Content.index_of("tiles","deep_water")]
	for y in range(tile.y-18,tile.y+19):
		for x in range(tile.x-24,tile.x+25):
			var n := hash([w.world_seed,x,y])
			if n%11!=0 or not w.in_bounds(x,y):
				continue
			var p := Vector2i(x,y)
			if w.ground_at(x,y) in waters:
				pools[p] = n%5
			elif w.biome_id(w.biome_at(x,y))=="forest" and w.is_walkable(p) and not w.is_override(p):
				var kind: String = ["Stones","Manor","Fox"][n%3] if n%23==0 else "Caps"
				if kind!="Caps":
					var clear := 0
					for dir in [Vector2i.LEFT,Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN]:
						if w.is_walkable(p+dir):
							clear += 1
					if clear<3:
						continue
				if kind!="Caps" or n%4==0:
					sites[p] = kind

func _animal(i: int,p: Vector2) -> void:
	draw_texture_rect_region(Animals,Rect2(p.round(),Vector2(16,24)),Rect2(i*16,0,16,24))

func _draw() -> void:
	var w := GameState.world
	var b: Dictionary = GameState.player.get("country",{})
	if b.get("town","")!="":
		var home := w.tile_center(Vector2i(b.x,b.y))
		draw_rect(Rect2(home-Vector2(8,14),Vector2(16,12)),Color("905331"))
		draw_rect(Rect2(home-Vector2(4,10),Vector2(8,9)),Color("ffdf87"))
		for i in b.rooms.size():
			var x: int = (i+1)/2*17*(1 if i%2==0 else -1)
			draw_texture_rect_region(Wings,Rect2(home+Vector2(x-12,-40),Vector2(24,48)),Rect2(C.ROOMS.keys().find(b.rooms.keys()[i])*40,0,40,80))
	if GameClock.day()%8==0 and GameClock.is_night() and GameState.current_town_id!="":
		var square := w.town_position(GameState.current_town_id)
		draw_texture_rect(Visuals.sprite("hired_trader"),Rect2(square-Vector2(10,26),Vector2(20,26)),false)
		draw_circle(square-Vector2(0,32),4,Color("fff8c3"))
	for p: Vector2i in sites:
		var center := w.tile_center(p)
		match sites[p]:
			"Caps":
				if GameClock.total_hours<=rain_until:
					for i in 4:
						draw_texture_rect(Visuals.item("glowcap"),Rect2(center+Vector2(i*4,-i%2*3),Vector2(7,8)),false)
			_:
				draw_circle(center,13,Color("b4cd594e"))
				if sites[p]=="Fox":
					_animal(5,center-Vector2(8,20))
				elif sites[p]=="Manor":
					draw_texture_rect_region(Wings,Rect2(center-Vector2(20,58),Vector2(40,80)),Rect2(120,0,40,80),Color("857c98"))
				else:
					for i in 3:
						draw_rect(Rect2(center+Vector2(i*9-11,-16+i%2*6),Vector2(6,17)),Color("5a505f"))
						draw_rect(Rect2(center+Vector2(i*9-10,-16+i%2*6),Vector2(4,12)),Color("ada79f"))
				for i in 12:
					var q := center+Vector2(i*5,8+i*3+sin(i)*3)
					draw_circle(q,4,Color(0.3,1,1,0.23+0.1*sin(clock+i)))
					draw_line(q,q+Vector2(0,4),Color("bac2c9"))
					draw_circle(q,1.8,Color("8bf9e9"))
	for p: Vector2i in pools:
		var center := w.tile_center(p)
		var t := clock+p.x+p.y
		draw_rect(Rect2(center+Vector2(sin(t)*4,cos(t)*2),Vector2(6,2)),Color("12354990"))
		if pools[p]==0:
			for i in [-1,1]:
				draw_circle(center+Vector2(i*6,0),5,Color("69904a"))
			var jump := clampf(sin(t)*3,-1,1)
			_animal(6,center+Vector2(jump*6-8,-21-7*(1-absf(jump))))
			var q := center+Vector2(sin(t*2)*9,-9+cos(t*3)*3)
			draw_rect(Rect2(q,Vector2(5,1)),Color("1d554d"))
			draw_rect(Rect2(q+Vector2(1,-2),Vector2(2,5)),Color("c8fff3"))
		elif pools[p]==1 and w.is_walkable(p+Vector2i.LEFT):
			_animal(4,center+Vector2(-21,-19+maxf(0,sin(t))*4))
