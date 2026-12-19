extends Control
const Country := preload("res://src/world/country.gd")
const Walk := preload("res://src/ui/indoor_walk.gd")
const Ground := preload("res://art/interiors/grounds.png")
const Wings := preload("res://art/interiors/wings.png")
const Animals := preload("res://art/interiors/critters.png")
signal action(item: String)
var brush := ""
var clock := 0.0
var walk: Walk
var actor: SpriteAnimator
var water := ""
var shore: Texture2D
var cast := -1.0
var bite := 0.0
var b: Dictionary
var hover := Vector2i.ZERO

func _ready() -> void:
	b = Country.book()
	texture_filter = TEXTURE_FILTER_NEAREST
	size = Vector2(240,200)
	scale = Vector2(3,3)
	if water != "":
		shore = load("res://art/interiors/bank_%s.png" % water.to_lower())
	else:
		walk = Walk.new(Vector2i(7,10),Rect2i(1,5,13,6),_blocked)
		actor = SpriteAnimator.new()
		actor.setup("player")
		add_child(actor)

func _blocked(p: Vector2i) -> bool:
	return b.yard.get(str(p),{}).get("kind","") in ["Fence","Pond","Apple"]

func _process(delta: float) -> void:
	clock += delta
	if water == "":
		walk.advance(delta,Input.get_vector("move_left","move_right","move_up","move_down"))
		actor.position = walk.position*16
		actor.animate(walk.velocity*16,walk.velocity.normalized() if walk.velocity.length()>0.15 else Vector2.DOWN,delta)
	elif cast>=0:
		var before := cast
		cast += delta
		if before<bite and cast>=bite:
			Sfx.play("coin",-7)
		if cast>bite+1.35:
			cast = -1
			action.emit("It slipped away. Cast again.")
	queue_redraw()

func reel() -> void:
	if cast<0:
		GameClock.advance(1.0)
		cast = 0
		bite = randf_range(1.3,4.8)
		action.emit("Watch the float. Reel when it dips!")
	else:
		var caught := cast>=bite and cast<=bite+1.35
		cast = -1
		action.emit(Country.land_fish(water) if caught else "Too soon. Wait for the splash.")

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouse:
		hover = Vector2i((e.position/16).floor())
	if not (e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT):
		return
	accept_event()
	if water != "":
		reel()
	elif hover.y<5 and not b.rooms.is_empty():
		for i in b.rooms.size():
			if _wing_rect(i).has_point(e.position):
				action.emit(b.rooms.keys()[i])
				break
	elif brush != "":
		action.emit(_plant())
	elif b.yard.get(str(hover),{}).get("kind","")=="Pond":
		action.emit("Pond")
	else:
		walk.walk_to(e.position/16)

func _plant() -> String:
	var key := str(hover)
	if brush=="Remove":
		b.yard.erase(key)
		return "Cleared."
	if not walk.bounds.has_point(hover) or hover.x==7 or b.yard.has(key) or hover==walk.tile():
		return "Choose open grass beside the path."
	var animals := 0
	var beds := 0
	for plot in b.yard.values():
		if plot.kind in Country.LIVESTOCK:
			animals += 1
		elif plot.kind in ["Herbs","Apple"]:
			beds += 1
	if brush in Country.LIVESTOCK and animals >= Country.LIVE_LIMIT:
		return "The pasture supports %d animals." % Country.LIVE_LIMIT
	if brush in ["Herbs","Apple"] and beds >= Country.CROP_LIMIT:
		return "The garden supports %d productive beds." % Country.CROP_LIMIT
	var cost: int = Country.YARD[brush]
	if not Country.pay(cost,brush):
		return "Not enough gold."
	walk.stop()
	b.yard[key] = {"kind":brush,"day":GameClock.day()}
	return brush+" placed."

func _wing_rect(i: int) -> Rect2:
	var count: int = b.rooms.size()
	var width := 36 if count==6 else 40
	var order := count/2 + (i+1)/2 * (-1 if i%2 else 1)
	return Rect2(120-count*width/2+order*width,16 if i==0 else 20,width,80)

func _draw() -> void:
	if water!="":
		_stream()
		return
	draw_texture(Ground,Vector2.ZERO)
	for i in b.rooms.size():
		var wing: String = b.rooms.keys()[i]
		var rect := _wing_rect(i)
		var x := rect.position.x
		var y := rect.position.y
		draw_texture_rect_region(Wings,rect,Rect2(Country.ROOMS.keys().find(wing)*40,0,40,80))
		for j in 4:
			var age := fmod(clock*6+j*4,16)
			draw_circle(Vector2(x+10+sin(age*0.33),y+5-age),1+age*0.13,Color(1,0.94,0.8,0.55-age*0.03))
	for y in range(5,11):
		for x in range(1,14):
			var p := Vector2i(x,y)
			if b.yard.has(str(p)):
				_plot(b.yard[str(p)],Vector2(p)*16)
	if brush!="" and walk.bounds.has_point(hover):
		draw_rect(Rect2(Vector2(hover)*16,Vector2(16,16)),Color("ffe798"),false)
	walk.draw_target(self,Vector2.ZERO,16)
	if GameState.player.get("dog","")!="":
		_animal(7,Vector2(121,78).lerp(actor.position,minf(clock/2,1))-Vector2(18,23))
	if int(b.trust)>=3:
		_animal(5,Vector2(180,91))
	if float(Weather.now().rain)>0:
		for j in 85:
			draw_line(Vector2(9+j*31%222,fmod(j*47+clock*120,189)),Vector2(8+j*31%222,fmod(j*47+clock*120,189)+5),Color("bfd8ea96"))

func _animal(i: int,p: Vector2) -> void:
	draw_texture_rect_region(Animals,Rect2(p.round(),Vector2(16,24)),Rect2(i*16,0,16,24))

func _plot(item: Dictionary,p: Vector2) -> void:
	var t := clock+p.x+p.y
	var ripe := GameClock.day()-int(item.day)>=int(Country.INTERVAL.get(item.kind,1))
	match item.kind:
		"Path":
			draw_rect(Rect2(p,Vector2(16,16)),Color("dbb778"))
		"Fence":
			for i in [2,11]:
				draw_rect(Rect2(p+Vector2(i,0),Vector2(3,15)),Color("694331"))
			for i in [3,8]:
				draw_rect(Rect2(p+Vector2(0,i),Vector2(16,3)),Color("d39150"))
			for j in 6:
				draw_rect(Rect2(p+Vector2(j*2,minf(14,fmod(t+j*4,18)*2)),Vector2(2,1)),Color("e09637"))
		"Pond":
			draw_circle(p+Vector2(8,8),9,Color("38605a"))
			draw_circle(p+Vector2(8,8),8,Color("4bb3b0"))
			draw_rect(Rect2(p+Vector2(6+sin(t)*4,8),Vector2(5,2)),Color("235374"))
			draw_line(p+Vector2(4,4),p+Vector2(9+sin(t),4),Color("a0e8cf"))
		"Apple","Flowers","Herbs":
			var tree: bool = item.kind=="Apple"
			if tree:
				draw_rect(Rect2(p+Vector2(6,-6),Vector2(4,20)),Color("694331"))
			for j in 7:
				var q := p+Vector2(8+cos(j)*6, (0 if tree else 9)+sin(j*2)*4)
				draw_circle(q,7 if tree else 3,Color("316342"))
				draw_circle(q-Vector2(0,2),6 if tree else 2,Color("569439"))
				if ripe or item.kind=="Flowers":
					draw_circle(q,2 if tree else 1,Color("eb5442" if tree else "ffe896"))
		_:
			_animal(["Chicken","Goat","Sheep","Horse"].find(item.kind),p+Vector2(sin(t)*2,-9+absf(sin(t*3))))

func _stream() -> void:
	draw_texture(shore,Vector2.ZERO)
	for i in 130:
		var p := Vector2(fposmod(i*67+clock*6,240),42+i*47%120)
		draw_line(p,p+Vector2(6+sin(clock+i)*4,0),Color("abe3cd36"))
	for i in 7:
		var p := Vector2(fposmod(clock*(8+i)+i*43,280)-20,49+i*18+sin(clock+i)*5)
		var ink := Color("1025379e")
		for j in 5:
			var pad := absi(j-2)
			draw_rect(Rect2(p+Vector2(pad*2,j),Vector2(14-pad*3,1)),ink)
		draw_rect(Rect2(p+Vector2(-3,sin(clock*5+i)*2),Vector2(3,5)),ink)
		draw_circle(p+Vector2(11,2),0.75,Color("95c0ae"))
	if GameClock.is_night():
		draw_rect(Rect2(0,0,240,200),Color("17133766"))
		for i in 18:
			draw_circle(Vector2(i*47%240,20+sin(clock+i)*8),1,Color(1,1,0.6,0.55+0.4*sin(clock*2+i)))
	draw_line(Vector2(28,200),Vector2(78,130),Color("492e2b"),3)
	draw_line(Vector2(27,200),Vector2(78,130),Color("e2ae66"),1)
	if cast<0:
		return
	var hit := cast>=bite
	var float_at := Vector2(120,98+sin(clock*3)*2+(9 if hit else 0))
	draw_line(Vector2(78,130),float_at,Color("dbe4bf"))
	draw_arc(Vector2(120,100),4+fmod(clock*12,17),0,TAU,30,Color("cefff0"))
	draw_rect(Rect2(float_at-Vector2(2,6),Vector2(5,9)),Color.WHITE)
	draw_rect(Rect2(float_at-Vector2(2,6),Vector2(5,5)),Color("e64931"))
	if hit:
		draw_string(ThemeDB.fallback_font,Vector2(98,68),"REEL!",HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("ffeb87"))
		draw_rect(Rect2(80,75,80*(1-(cast-bite)/1.35),2),Color.WHITE)
