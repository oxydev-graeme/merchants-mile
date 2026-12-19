extends Control
signal interact(station: String)
signal at_door(at_exit: bool)
signal place(tile: Vector2i)
signal inspect(kind: String, index: int)
var locals: Array[Villager] = []
var tid := ""
var district := 4
var staffed := true
var seat := Vector2i(-1, -1)
var seated := false
var petted := -10.0
var find_visible := false
var find_at := Vector2(119, 137)
var commission := ""
var finish_time := -1.0
const Home := preload("res://src/world/home.gd")
var room: Dictionary
var service := ""
var backdrop: Texture2D
var dry := false
var plan: Dictionary
var visitors: Array[SpriteAnimator] = []
var counter_start := 5
# Keeper, counter stock, left and right display goods.
const GOODS := {
	"Inn": ["villager_a", "letter", "tea", "cloth", "wool", "coffee", "berries"],
	"Tavern": ["villager_b", "ale", "wine", "brandy", "ale", "fish", "wine"],
	"Smithy": ["villager_c", "steel_axe", "iron_ore", "sword", "steel_sword", "pickaxe", "tools"],
	"Stable": ["villager_b", "rope", "grain", "grain", "rope", "pelts", "grain"],
	"Workshop": ["villager_c", "tools", "timber", "axe", "cloth", "timber", "tools"],
	"Traders": ["hired_trader", "letter", "gems", "silk", "spices", "amber", "pearls"],
	"Harbour": ["villager_a", "letter", "rope", "fish", "smoked_fish", "salt", "tea"],
	"Shipyard": ["villager_c", "axe", "rope", "tar", "tools", "timber", "rope"],
	"Warehouse": ["villager_b", "parcel", "grain", "coffee", "salt", "cloth", "parcel"],
	"Customs": ["hired_trader", "letter", "parcel", "letter", "gems", "wine", "brandy"],
}


const IndoorWalk := preload("res://src/ui/indoor_walk.gd")
var walk: IndoorWalk
var feet := Vector2i(7, 8)
var actor: SpriteAnimator
var pet: Node2D
var facing := Vector2.DOWN
var brush := ""
var clock := 0.0
var hover := Vector2i(-1, -1)
const DARK := Color("2b1c27")
const OAK := Color("b87746")
const HONEY := Color("edb86f")


func framed() -> Control:
	# Keep the existing two-pixel tile coordinates for input and furnishing.
	var frame := Control.new()
	frame.custom_minimum_size = Vector2(720, 600)
	frame.add_child(self)
	position = Vector2(0, 72)
	scale = Vector2(1.5, 1.5)
	return frame


func _ready() -> void:
	custom_minimum_size = Vector2(480, 352)
	var style := "home" if service == "" else service.to_lower()
	backdrop = load("res://art/interiors/%s.png" % style)
	var town: Dictionary = GameState.world.town_by_id.get(GameState.current_town_id, {})
	district = preload("res://src/world/country.gd").region(GameState.world.town_by_id.get(tid,town))
	dry = town.get("biome", "") == "desert"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if service != "":
		plan = Content.single("interiors")[service]
		counter_start += int(plan.counter)
		staffed = preload("res://src/world/village_life.gd").staffed(service, GameClock.hour_f())
		find_visible = tid != "" and not GameState.player.get("floor_finds", {}).has(tid) and ["Inn", "Tavern", "Traders"][hash(tid) % 3] == service
		find_at = Vector2(75, 84) if service == "Tavern" else Vector2(142, 77)
		for person in get_tree().get_nodes_in_group("villagers"):
			if person.town_id == tid and person.inside == service:
				locals.append(person)
		for i in mini(4, locals.size() + (2 if locals.is_empty() and service in ["Tavern", "Traders", "Inn"] else 1)):
			var guest := SpriteAnimator.new()
			if i < locals.size():
				guest.setup(locals[i].sprite_id)
				guest.material = locals[i]._anim.material
			else:
				guest.setup("hired_trader" if i == locals.size() else "villager_c")
			guest.scale = Vector2(2, 2)
			add_child(guest)
			visitors.append(guest)
	actor = SpriteAnimator.new()
	actor.setup("player")
	actor.stepped.connect(_footfall)
	actor.scale = Vector2(2, 2)
	walk = IndoorWalk.new(feet, Rect2i(1, 2, 13, 8), _blocked)
	actor.position = walk.position * 32
	add_child(actor)
	pet = preload("res://src/entities/companion.gd").new()
	pet.set_physics_process(false)
	pet.scale = Vector2(2, 2)
	pet.position = Vector2(312, 260)
	add_child(pet)


func _at(tile: Vector2i) -> Vector2:
	return Vector2(tile) * 32 + Vector2(16, 27)


func _process(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input != Vector2.ZERO:
		if seated:
			inspect.emit("stand", 0)
		seat = Vector2i(-1, -1)
		seated = false
	walk.advance(delta, input)
	if not seated and seat == walk.tile() and walk.path.is_empty():
		seated = true
		facing = Vector2.UP
		inspect.emit("table", 0)
	if commission != "" and finish_time > 0 and clock >= finish_time:
		finish_time = -1
		inspect.emit("forged", 0)
		commission = ""
	if service != "" and size.x > 0:
		# The frame has a small border to absorb the camera drift.
		position = position.lerp(Vector2(0, 72) + (Vector2(7.5, 6) - walk.position) * 1.3, 1.0 - exp(-4 * delta))
	actor.position = walk.position * 32
	if seated:
		actor.position += Vector2(-21 if seat.x == 2 else 21, -9)
	if walk.tile() != feet:
		feet = walk.tile()
		at_door.emit(feet == Home.DOOR)
	if walk.velocity.length() > 0.15:
		facing = walk.velocity.normalized()
	actor.animate(walk.velocity * 16, facing, delta)
	_browse(delta)
	if service == "Smithy" and (staffed or commission != "") and clock > 0 and fposmod(clock * 3 - PI, TAU) + delta * 3 >= TAU:
		Sfx.play("chip", -14, 0.05)
	pet.visible = not GameClock.is_night() and service == "" and GameState.player.get("dog", "") != "" and GameState.player.get("dog_home", false)
	if pet.visible:
		pet.set("step", clock * 4.0)
		pet.queue_redraw()
	clock += delta
	queue_redraw()


func _blocked(tile: Vector2i) -> bool:
	if service == "":
		return Home.blocked(room, tile)
	if tile.x < 1 or tile.x > 13 or tile.y < 2 or tile.y > 9:
		return true
	if tile.y <= 3:
		return tile.x <= 3 or tile.x >= 11 or _at_counter(tile)
	var side := 0 if tile.x < 7 else 1
	var distance := tile.x if side == 0 else 14 - tile.x
	var row := int(plan.left if side == 0 else plan.right)
	if tile.y > row and distance <= int(plan.cut[side]):
		return true
	return distance <= 3 and (tile.y == row or (service == "Tavern" and tile.y == row - 1))


func _at_counter(tile: Vector2i) -> bool:
	return tile.x >= counter_start and tile.x < counter_start + 5 and tile.y >= 1 and tile.y <= 3


func nearby() -> String:
	if feet == Home.DOOR:
		return "exit"
	if service != "":
		return "counter"
	for key in Home.FIXTURES:
		if feet.distance_to(Home.FIXTURES[key]) <= 2.1:
			return key
	return ""


func sit(side: int) -> void:
	seat = Vector2i(2 if side == 0 else 12, 8)
	walk.walk_to(Vector2(seat) + Vector2(0.5, 0.5))


func _footfall() -> void:
	if not is_visible_in_tree():
		return
	var surface := "stone" if service == "Smithy" else "wood"
	var soft := service in ["", "Inn", "Tavern", "Traders", "Harbour", "Customs"] and feet.x in range(5, 10) and feet.y in range(4, 8)
	Sfx.play_step("rug" if soft else surface, -15 if soft else -10)


func _object_at(point: Vector2, use: bool) -> String:
	if service == "":
		if pet.visible and point.distance_to(pet.position / 2 - Vector2(0, 7)) < 10:
			if use:
				petted = clock
			return "Pet Pip"
		return ""
	if has_cat() and point.distance_to(Vector2(207, 56)) < 11:
		if use:
			petted = clock
			Sfx.play("cat_purr", -12, 0.025)
			inspect.emit("pet", 0)
		return "Pet the cat"
	if find_visible and point.distance_to(find_at) < 7:
		if use:
			var claims: Dictionary = GameState.player.get("floor_finds", {})
			if not claims.has(tid):
				claims[tid] = true
				GameState.player.floor_finds = claims
				GameState.add_gold(4, "Loose floorboard", tid)
				Sfx.play("coin")
				inspect.emit("find", 0)
			find_visible = false
		return "Check the loose board"
	if service == "Tavern" and (point.x < 64 or point.x > 176) and point.y > 91 and point.y < 133:
		if use:
			sit(0 if point.x < 64 else 1)
		return "Join the table"
	for i in range(visitors.size() - 1, -1, -1):
		if point.distance_to(visitors[i].position / 2 - Vector2(0, 8)) < 8:
			if use:
				inspect.emit("visitor", i)
			return locals[i].display_name if i < locals.size() and is_instance_valid(locals[i]) else "Travelling trader"
	for i in range(2, 6):
		var item := _stock_point(i)
		if Rect2(item - Vector2(0, 15), Vector2(16, 18)).has_point(point):
			if use:
				inspect.emit("shelf", i)
			return str(Content.get_entry("goods", GOODS[service][i + 1]).name)
	return ""


func has_cat() -> bool:
	return service in ["Inn", "Stable", "Warehouse", "Tavern"]


func _stock_point(i: int) -> Vector2:
	var dx := (counter_start - 5) * 16
	var x: int = [84 + dx, 139 + dx, 21, 42, 181, 202][i]
	var y := 45 if i < 2 else int(plan.left if i < 4 else plan.right) * 16 + 4
	return Vector2(x, y)


func _details() -> void:
	if find_visible:
		var size := 1 + roundi(1 + sin(clock * 4))
		box(int(find_at.x) - size, int(find_at.y), size * 2 + 1, 1, HONEY)
		box(int(find_at.x), int(find_at.y) - size, 1, size * 2 + 1, Color.WHITE)
	if clock - petted < 1.6:
		var at := Vector2(207, 42) if service != "" else pet.position / 2 - Vector2(0, 20)
		var y := roundi(at.y - (clock - petted) * 7)
		for row in ["0110110", "1111111", "1111111", "0111110", "0011100", "0001000"]:
			for j in 7:
				if row[j] == "1":
					box(int(at.x) - 3 + j, y, 1, 1, Color("ff7774"))
			y += 1
	if commission != "" and clock < finish_time:
		draw_texture_rect(Visuals.item(commission), Rect2(21, 17, 16, 16), false)
		_glow(Vector2(32, 31), 15)
	if Weather.now().rain > 0 and not dry and GameState.Almanac.season(GameClock.day()).name != "Winter":
		for x in [74, 82, 158, 166]:
			var drop := fposmod(clock * 4 + x, 24)
			box(x, -6 + int(drop), 1, 3, Color("c6f3ff96"))
			box(x, -4 + int(drop), 1, 1, Color("efffffdb"))



func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		hover = Vector2i(event.position / 32)
		if event is InputEventMouseMotion:
			tooltip_text = _object_at(event.position / 2, false) if brush == "" else ""
			mouse_default_cursor_shape = CURSOR_POINTING_HAND if tooltip_text != "" else CURSOR_ARROW
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if brush != "":
			walk.stop()
			place.emit(hover)
		elif hover == Home.DOOR:
			interact.emit("exit")
		elif service != "" and _at_counter(hover):
			interact.emit("counter")
		elif _object_at(event.position / 2, true) != "":
			return
		elif not _blocked(hover):
			if seated:
				inspect.emit("stand", 0)
			seat = Vector2i(-1, -1)
			seated = false
			walk.walk_to(event.position / 32.0)
		elif service == "":
			for key in Home.FIXTURES:
				if hover.distance_to(Home.FIXTURES[key]) < 1.5:
					interact.emit(key)
					return


func box(x: int, y: int, w: int, h: int, color: Color) -> void:
	draw_rect(Rect2(x, y, w, h), color)


func _browse(delta: float) -> void:
	# Visit each display from the aisle, turning toward it while stopped.
	for i in visitors.size():
		var guest := visitors[i]
		var time := fposmod(clock + 21.0 * i / visitors.size(), 21.0)
		var leg := int(time / 3.5)
		var left := Vector2i(maxi(4, int(plan.cut[0]) + 1), mini(7, int(plan.left)))
		var right := Vector2i(mini(10, 13 - int(plan.cut[1])), mini(7, int(plan.right)))
		var desk := counter_start + 2
		var path := [left, Vector2i(left.x, 4), Vector2i(desk, 4),
			Vector2i(right.x, 4), right, Vector2i(left.x, right.y)]
		var start := _at(path[leg])
		var end := _at(path[(leg + 1) % path.size()])
		var destination := start.move_toward(end, 62.0 * fposmod(time, 3.5))
		var direction := start.direction_to(end)
		var moving := destination != end
		if not moving:
			direction = [Vector2.UP, Vector2.UP, Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT][leg]
		guest.position = destination.round()
		guest.animate(direction * 62 if moving else Vector2.ZERO, direction, delta)
		guest.z_index = 1 if guest.position.y > actor.position.y else 0
		guest.modulate.a = 0.45 if guest.position.distance_to(actor.position) < 22 else 1.0


func _seasonal() -> void:
	var season: String = GameState.Almanac.season(GameClock.day()).name
	for x: int in [34, 119, 197]:
		match season:
			"Spring":
				for i in 6:
					var a := x - 13 + i * 5
					var y := -14 + (i * 7 + x) % 5
					for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
						box(a + d.x * 2, y + d.y * 2, 2, 2, Color("f995a0" if i % 2 else "ffe1cb"))
					box(a, y, 2, 2, HONEY)
			"Summer":
				for i: int in [-1, 1]:
					var a := x + i * 11
					box(a, -16, 1, 8, DARK)
					box(a - 3, -10, 7, 8, Color("ce4935"))
					box(a - 2, -9, 5, 6, HONEY)
					box(a, -9, 1, 6, Color("fff6b8"))
					box(a - 1, -2, 3, 3, Color("bc3933"))
					_glow(Vector2(a, -6), 10 + sin(clock * 2 + a))
			"Autumn":
				for i in 15:
					var a := x - 17 + i * 2
					var y := -17 + (i * 13 + x) % 8
					box(a, y, 3, 3, [Color("b23f29"), HONEY, Color("e5842c")][i % 3])
					box(a + 1, y + 3, 1, 2, OAK)
			"Winter":
				for i in 25:
					box(x - 24 + i * 2, -19 + i % 3, 3, 3, Color("d1ebf3"))
				for i in 18:
					var a := Vector2(x, -7) + Vector2.RIGHT.rotated(i * TAU / 18) * 7
					box(roundi(a.x) - 2, roundi(a.y) - 2, 5, 5, Color("20604a"))
					box(roundi(a.x), roundi(a.y), 2, 2, Color("ff6754" if i % 3 == 0 else "59a66d"))
				for i: int in [-1, 1]:
					box(x + i * 3 - 2, -3, 5, 4, Color("d53333"))
				box(x - 1, -3, 3, 3, HONEY)


func _nap(x: int, y: int, dog: bool) -> void:
	var fur := Color("a76542" if dog else "ec923c")
	var cream := Color("ffe2a3")
	var breath := roundi(sin(clock * 2.6))
	box(x - 11, y - 1, 23, 3, DARK)
	box(x - 9, y - 3, 19, 4, Color("973e47"))
	box(x - 7, y - 8 + breath, 14, 7 - breath, DARK)
	box(x - 6, y - 9 + breath, 11, 7 - breath, fur)
	box(x - 8, y - 6, 5, 4, fur)
	box(x - 6, y - 4, 11, 3, cream)
	box(x + 1, y - 9, 9, 7, DARK)
	box(x + 2, y - 8, 7, 6, fur)
	for a in [x + 2, x + 7]:
		box(a, y - 10, 2, 3, fur)
		box(a, y - 6, 2, 1, DARK)
	if dog:
		box(x, y - 9, 3, 6, Color("613937"))
		box(x + 8, y - 9, 3, 6, Color("613937"))
	box(x + 4, y - 5, 3, 3, cream)
	box(x + 5, y - 5, 1, 1, DARK)
	var t := fposmod(clock * 0.46, 1.0)
	var z := y - 12 - roundi(8 * t)
	var mist := Color(1, 0.94, 0.8, sin(t * PI))
	box(x + 8, z, 3, 1, mist)
	box(x + 9, z + 1, 1, 1, mist)
	box(x + 8, z + 2, 3, 1, mist)



func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, Vector2(2, 2))
	var sky := Weather.now()
	var dark := GameClock.darkness()
	_windows(sky, dark)
	draw_texture(backdrop, Vector2(0, -24))
	_regional_details()
	if service == "":
		_home_details()
	else:
		_counter()
	if has_cat():
		_nap(207, 62, false)
	if service == "" and GameClock.is_night() and GameState.player.get("dog", "") != "" and GameState.player.get("dog_home", false):
		for tile in [Vector2i(9, 8), Vector2i(10, 6), Vector2i(5, 8), Vector2i(11, 5)]:
			if not Home.blocked(room, tile):
				_nap(tile.x * 16 + 8, tile.y * 16 + 12, true)
				break
	_seasonal()
	_details()
	_lighting(dark, float(sky.dark))
	walk.draw_target(self, Vector2.ZERO, 16)
	for guest in visitors:
		box(roundi(guest.position.x / 2) - 6, roundi(guest.position.y / 2) - 2, 13, 3, Color("220f2470"))
	var pos := actor.position / 2.0
	box(roundi(pos.x) - 7, roundi(pos.y) - 2, 14, 3, Color("220f2480"))


func _windows(sky: Dictionary, dark: float) -> void:
	var rain := 0.0 if dry else float(sky.rain)
	var snow: bool = rain > 0 and GameState.Almanac.season(GameClock.day()).name == "Winter"
	var daylight := Color("85d6df").lerp(Color("ffb064"), sin(dark * PI))
	var horizon := daylight.lerp(Color("334277"), dark).darkened(float(sky.dark))
	for x in [67, 151]:
		box(x, -8, 22, 29, horizon)
		for i in 7:
			var top := 8 + roundi(3 * sin(i + x))
			box(x + i * 3, top, 4, 21 - top, Color("528a65").lerp(Color("172642"), dark))
			box(x + i * 3, top, 3, 2, Color("9bc853").lerp(Color("326074"), dark))
		if sky.fog > 0:
			box(x, -8, 22, 29, Color(0.84, 0.87, 0.88, 0.6 * sky.fog))
		if rain > 0:
			for i in ceili(18 * rain):
				var fall := fposmod(clock * (8 if snow else 48) + i * 7.4, 26)
				var drift := sin(i + clock) * 3 if snow else -fall * 0.25
				var u := posmod(i * 13 + roundi(drift), 21)
				box(x + u, -8 + int(fall), 1, 1 if snow else 3, Color("ffffffbd"))
		elif dark > 0.5:
			for i in 6:
				box(x + (i * 7) % 20, -6 + (i * 5) % 9, 1, 1, Color(1, 1, 0.8, 0.65 + 0.35 * sin(clock * 2 + i)))
		else:
			for i in 3:
				var u := posmod(roundi(clock * 2) + i * 7, 20)
				box(x + u, -6 + (i * 5) % 9, 2, 1, Color("fffad5"))


func _counter() -> void:
	var stock: Array = GOODS[service]
	var bob := roundi(sin(clock * 2))
	var dx := (counter_start - 5) * 16
	if staffed:
		draw_texture_rect(Visuals.sprite(stock[0]), Rect2(110 + dx, 22 + bob, 20, 20), false)
	else:
		for y in range(20, 42, 4):
			box(99 + dx, y, 42, 4, DARK)
			box(99 + dx, y, 42, 3, OAK)
		box(116 + dx, 41, 9, 5, HONEY)
		box(119 + dx, 39, 3, 3, Color.WHITE)
	for i in 6:
		var point := Vector2i(_stock_point(i))
		var x := point.x
		var y := point.y
		box(x, y - 2, 16, 3, Color("38182988"))
		draw_texture_rect(Visuals.item(stock[i + 1]), Rect2(x, y - 15, 16, 16), false)
	match service:
		"Stable":
			draw_texture_rect(Visuals.sprite("haybale"), Rect2(13, 27, 23, 22), false)
			draw_texture_rect(Visuals.sprite("pack_mule"), Rect2(25, 23 + bob, 33, 29), false)
		"Smithy":
			if not staffed and commission == "":
				return
			draw_texture_rect(Visuals.sprite("villager_b"), Rect2(39, 15 + bob, 23, 24), false)
			var swing := pow(maxf(0.0, sin(clock * 3)), 3.0)
			draw_set_transform(Vector2(90, 54), -0.9 * swing, Vector2(2, 2))
			box(-12, -1, 14, 2, OAK)
			box(-13, -4, 5, 8, Color("657989"))
			box(-13, -4, 5, 1, Color("bad4d8"))
			draw_set_transform(Vector2.ZERO, 0, Vector2(2, 2))
			var phase := fposmod(clock * 3, TAU)
			if phase > PI and phase < PI + 1:
				for i in 9:
					var t := phase - PI
					box(35 + roundi((i - 4) * 5 * t), 31 - roundi((24 + i % 3 * 8) * t - 24 * t * t), 1, 1, HONEY)
		"Workshop":
			draw_texture_rect(Visuals.sprite("loom"), Rect2(17, 24, 38, 37), false)
		"Tavern":
			for x in [14, 36]:
				draw_texture_rect(Visuals.sprite("barrel"), Rect2(x, 32, 24, 24), false)
			for x in [31, 190]:
				var guest := "villager_a" if x == 31 else "villager_c"
				draw_texture_rect(Visuals.sprite(guest), Rect2(x, 85 + roundi(sin(clock * 2 + x)), 21, 23), false)
		"Inn":
			for i in 3:
				var t := fposmod(clock * 0.6 + i / 3.0, 1.0)
				box(147 + roundi(2 * sin(6 * t)), 34 - roundi(t * 12), 2, 2, Color(1, 1, 0.9, 0.7 - t * 0.7))
		_:
			for x in [14, 36]:
				var prop := "barrel" if service == "Harbour" else "crates"
				draw_texture_rect(Visuals.sprite(prop), Rect2(x, 32, 24, 24), false)
	if _at_counter(hover):
		draw_rect(Rect2(78 + dx, 42, 84, 22), HONEY, false)


func _wall_clock() -> void:
	box(25, -5, 15, 22, DARK)
	box(27, -4, 11, 20, OAK)
	box(28, 6, 9, 9, Color("562939"))
	var swing := roundi(3 * sin(PI * clock))
	draw_line(Vector2(32, 6), Vector2(32 + swing, 13), HONEY, 1)
	box(31 + swing, 12, 3, 3, HONEY)
	draw_circle(Vector2(32, 2), 7, DARK)
	draw_circle(Vector2(32, 2), 6, HONEY)
	draw_circle(Vector2(32, 2), 5, Color("ffebba"))
	var center := Vector2(32, 2)
	for period in [12.0, 1.0]:
		var hand := Vector2.UP.rotated(TAU * GameClock.hour_f() / period)
		draw_line(center, center + hand * (3 if period == 12 else 5), DARK, 1)


func _lighting(dark: float, cloud: float) -> void:
	if service in ["", "Inn"]:
		_wall_clock()
	for row in range(2, 10):
		var left := 12
		var right := 228
		if service != "":
			if row > plan.left and plan.cut[0] > 0:
				left = (int(plan.cut[0]) + 1) * 16
			if row > plan.right and plan.cut[1] > 0:
				right = (14 - int(plan.cut[1])) * 16
		box(left, row * 16, right - left, 16, Color(0.08, 0.07, 0.24, dark * 0.27 + cloud * 0.3))
	if dark < 1.0 and cloud < 0.1:
		for x in [67, 151]:
			for i in 53:
				box(x - floori(i / 3.0), 31 + i, 22, 1, Color(1, 0.88, 0.48, (0.17 - i * 0.003) * (1.0 - dark)))
	for x in [59, 144]:
		box(x, -14, 1, 22, DARK)
		box(x - 4, 6, 9, 12, DARK)
		box(x - 3, 8, 7, 8, Color("ef7430"))
		box(x - 2, 9, 5, 6, Color("fff2a6"))
		box(x - 3, 17, 7, 1, HONEY)
		_glow(Vector2(x, 12), 17 + sin(clock * 4 + x))
	for i in 9:
		var h := 8 + roundi(4 * sin(clock * 8 + i * 2) + 2 * sin(clock * 11 + i))
		box(186 + i * 2, 48 - h, 2, h, Color("ee4725"))
		box(186 + i * 2, 51 - h, 2, h - 2, Color("ffac2d"))
		box(186 + i * 2, 47, 2, 2, Color("fff698"))
	var sway := sin(clock * 7) * 0.06
	for i in 6:
		draw_circle(Vector2(194 - i * 3, 52 + i * 2 + i * sway), 8 - i, Color("24112b10"))
	_glow(Vector2(194, 44), 31 + 2 * sin(clock * 7))
	for i in 7:
		var rise := fposmod(clock * 15 + i * 4, 28)
		box(188 + i * 2 + roundi(sin(rise * 0.4)), 44 - int(rise), 1, 1, Color(1, 0.77, 0.33, 1 - rise / 28))
	for i in 22:
		var t := clock * 0.7 + i * 5.3
		var x := 68 + 84 * (i % 2) + roundi(11 * sin(t))
		box(x, 81 - int(fposmod(clock * 4 + i * 17, 61)), 1, 1, Color(1, 0.93, 0.67, 0.4 + 0.36 * sin(t)))


func _glow(center: Vector2, radius: float) -> void:
	for i in 14:
		draw_circle(center, radius * (1.0 - i / 15.0), Color("ffab3808"))


func _regional_details() -> void:
	var fabric := Color(["698947","39749a","b46539","c24563","c98b37"][district])
	for x in [63,168]:
		for i in 8:
			box(x+i,-9,1,15-absi(i-4),fabric.lightened(0.1*(i%2)))
			box(x+i,6-absi(i-4),1,1,HONEY)
		if district==0:
			_furnish("fern",x-5,6)
		elif district==1:
			for i in 5:
				box(x+i*2,5+i%2,1,9,Color("ece4c3"))
		elif district==2:
			_furnish("lamp",x-5,7)
		elif district==3:
			box(x-2,8,12,3,Color("5ebba8"))
		else:
			for i in 4:
				box(x+2*i,6+i%2*2,1,7,HONEY)
	if not room.has("wing"):
		return
	var ledger := preload("res://src/world/country.gd").book()
	if not ledger.relics.is_empty():
		var relic: String = ledger.get("display",ledger.relics.back())
		match relic:
			"Tide clock":
				draw_circle(Vector2(120,23),8,DARK)
				draw_circle(Vector2(120,23),6,HONEY)
				draw_line(Vector2(120,23),Vector2(120,18),DARK)
				draw_line(Vector2(120,23),Vector2(123,24),DARK)
			"Glass apple":
				draw_circle(Vector2(120,25),6,Color("61d6c4"))
				box(117,21,2,3,Color.WHITE)
				box(120,17,4,2,Color("84b553"))
			_:
				draw_texture_rect(Visuals.item("amber"),Rect2(111,14,17,18),false)
	for f in ledger.friends.values():
		if int(f.get("visit",0))==GameClock.day():
			draw_texture_rect(Visuals.sprite(["villager_a","villager_b","villager_c"][int(f.index)%3]),Rect2(125,37+roundi(sin(clock*3)),21,24),false)
			break
	match room.wing:
		"Kitchen":
			for j in 4:
				draw_texture_rect(Visuals.item(["fish","herbs","grain","salt"][j]),Rect2(88+j*16,5,16,16),false)
				box(182+j*3,19-int(fmod(clock*9+j*3,14)),2,3,Color("ffefd788"))
		"Library":
			for x in [13,29,45,178,194,210]:
				_furnish("bookcase",x,11)
			_furnish("lamp",112,12)
		"Workshop":
			draw_texture_rect(Visuals.sprite("loom"),Rect2(90,-7,42,42),false)
			draw_texture_rect(Visuals.item("tools"),Rect2(133,9,20,20),false)
		"Conservatory":
			for i in 11:
				box(21+i*18,-11,17,20,Color("7dcba98c"))
				_furnish("fern",21+i*18,10+i%2*5)
		"Bedroom":
			for x in [21,55]:
				box(x,4,3,48,DARK)
				box(x+1,5,1,43,HONEY)
			for i in 39:
				box(20+i,1,1,8+roundi(2*sin(i*0.5)),Color("963753"))
			_furnish("rug",33,65)

func _home_details() -> void:
	var level := int(room.get("level", 0))
	if level > 0:
		for x in [69, 90, 153, 172]:
			box(x, -8, 2, 29, Color("933548" if level == 1 else "69398a"))
			box(x, 10, 2, 2, HONEY)
		for x in [22, 40]:
			box(x, 35, 2, 21, HONEY)
	if level > 1:
		for x in [8, 232]:
			for y in range(45, 145, 15):
				box(x, y, 2, 3, HONEY)
	var relic: Dictionary = GameState.player.relics.get(room.get("display", ""), {})
	if not relic.is_empty():
		var jewel := Color(Content.single("travel").rarities[int(relic.rank)].color)
		for i in range(-7, 8):
			var r := 7 - absi(i)
			box(120 - r, 26 + i, 2 * r + 1, 1, jewel)
		box(118, 22, 2, 4, Color.WHITE)
	if relic.is_empty():
		for x in [107, 129]:
			box(x, 29, 4, 10, OAK)
			box(x + 1, 27, 2, 3, HONEY)
		box(115, 34, 10, 5, DARK)
		box(116, 33, 8, 1, HONEY)
	for j in range(2, 10):
		for i in range(1, 14):
			var item: String = room.get("decor", {}).get(str(Vector2i(i, j)), "")
			if item != "":
				var paint: Dictionary = room.get("finish",{}).get(str(Vector2i(i,j)),{})
				draw_set_transform(Vector2(i*32+16,j*32+16),int(paint.get("rotate",0))*PI/2,Vector2(2,2))
				_furnish(item,-8,-8)
				var dye := int(paint.get("dye",0))
				if dye:
					box(-6,-6,12,11,Color(["00000000","ce435c99","4379ca99","75b64299"][dye]))
				draw_set_transform(Vector2.ZERO,0,Vector2(2,2))
	if brush != "" and hover.x >= 0 and hover.x < 15 and hover.y >= 0 and hover.y < 11:
		draw_rect(Rect2(Vector2(hover) * 16, Vector2(16, 16)), Color("ffde85"), false)


func _furnish(item: String, x: int, y: int) -> void:
	box(x + 1, y + 11, 14, 4, Color("39243199"))
	match item:
		"rug":
			box(x, y + 1, 16, 14, HONEY)
			box(x + 1, y + 2, 14, 12, Color("933f49"))
		"stool", "table":
			var pad := 2 if item == "stool" else 0
			box(x + pad + 1, y + 5, 2, 8, DARK)
			box(x + 13 - pad, y + 5, 2, 8, DARK)
			box(x + pad, y + pad, 16 - 2 * pad, 7, OAK)
			box(x + pad, y + pad, 16 - 2 * pad, 1, HONEY)
		"fern":
			box(x + 4, y + 6, 8, 7, Color("a84632"))
			for i in 5:
				box(x + 1 + i * 3 + roundi(sin(clock * 2 + x + i * 0.4)), y - 2 + absi(2 - i) * 2, 3, 7, Color("76af52"))
		"lamp":
			box(x + 7, y + 2, 2, 11, DARK)
			box(x + 4, y - 4, 8, 7, HONEY)
			box(x + 5, y - 4, 5, 5, Color("fff8bf"))
		"bookcase":
			box(x, y - 7, 16, 21, DARK)
			for row in 2:
				for i in 4:
					box(x + 2 + i * 3, y - 5 + row * 9, 2, 6, [HONEY, Color("449493"), Color("b45041")][(i + row) % 3])
				box(x, y + 1 + row * 9, 16, 2, OAK)
