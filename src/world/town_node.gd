class_name TownNode
extends Node2D
## Visual and physical presence of a town, built from town.layout (see TownLayout): buildings
## along the streets, clutter, lamps and villagers walking about. (Its name tag is drawn by the
## Hud in screen space.) Town logic (market, quests) lives in GameState; this node is only what
## you see and bump into. The ground (square, streets) is in WorldModel.overrides.


const Trim = preload("res://src/world/town_trim.gd")
## Things too small to bother walking round: no collision for these.
const NO_COLLISION := ["bench", "planter"]
## Which building offers which part of the town window (TradeWindow.TABS). Walk up to one and
## press E. Titles are what the HUD tag and the window header call them.
const SERVICES := {"market_stall": "Market", "notice_board": "Notices", "inn": "Inn", "tavern": "Tavern",
	"smithy": "Smithy", "stable": "Stable", "workshop_hall": "Workshop", "trading_house": "Traders",
	"harbour_master": "Harbour", "shipyard": "Shipyard", "warehouse": "Warehouse", "customs_house": "Customs"}
const TITLES := {"Market": "The market", "Notices": "The notice board", "Inn": "The inn", "Tavern": "The tavern",
	"Smithy": "The smithy", "Stable": "The stable", "Workshop": "Workshop yard", "Traders": "The trading house",
	"Harbour": "The harbour master", "Shipyard": "The shipyard", "Warehouse": "The harbour warehouse", "Customs": "The customs house"}
## px round a building's sprite that counts as at its door. Building bases block whole tiles, so
## the first tile you can stand on in front of one can be up to ~27 px below the sprite.
const SERVICE_REACH := 30.0

const Life := preload("res://src/world/village_life.gd")
var _lots := {}
var _doors := {}
var _entrances := {}
var _jobs: Array[String] = []
var _next_visit := 0.0
var _cursor := 0
var town: Dictionary
var _lamps: Array[PointLight2D] = []
var _villagers: Array[Villager] = []
var _windows: Array[Sprite2D] = []      ## lit-window overlays (art/hd/sprites/<id>_night.png)
var _chimneys: Array[Vector3] = []      ## local x, y, next-puff timer
var _unshaded: CanvasItemMaterial
var _harbour: Node2D                    ## moored ships, fishing boats and the lighthouse (rebuilt when the fleet moves)
var _beacon: PointLight2D
var _boats: Array[Sprite2D] = []


func setup(t: Dictionary, world: WorldModel) -> void:
	town = t
	name = "Town_" + str(t.id)
	position = world.tile_center(t.tile)
	y_sort_enabled = true


func _ready() -> void:
	_build()
	Events.town_changed.connect(_on_town_changed)
	Events.traders_changed.connect(_build_harbour)
	Events.fleet_changed.connect(_build_harbour)


func _on_town_changed(tid: String) -> void:
	if tid == str(town.id):
		rebuild()


## The town grew or shrank (Prosperity): throw the old buildings away and build from the new layout.
func rebuild() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_lamps.clear()
	_villagers.clear()
	_windows.clear()
	_lots.clear()
	_doors.clear()
	_entrances.clear()
	_jobs.clear()
	_chimneys.clear()
	_harbour = null
	_build()


func _build() -> void:
	_build_harbour()
	var layout: Dictionary = town.get("layout", {})
	# Sort the whole inlay before anyone walking across the square.
	var base := Node2D.new()
	base.position.y = -512
	add_child(base)
	var inlay := Trim.new()
	inlay.position.y = 512
	inlay.setup(town, "square", Vector2.ZERO, Vector2.ZERO)
	base.add_child(inlay)
	var mill_lot := Vector2.INF
	if inlay.district == 4:
		for lot in layout.get("buildings", []):
			var feet: Vector2 = lot[1]
			if str(lot[0]).begins_with("house") and (mill_lot == Vector2.INF or feet.length_squared() > mill_lot.length_squared()):
				mill_lot = feet
	for b in layout.get("buildings", []):
		var id := shown_id(town, str(b[0]))
		if b[1] == mill_lot:
			var mill := Trim.new()
			mill.setup(town, "windmill", b[1], Visuals.sprite(id).get_size())
			mill.position = b[1]
			add_child(mill)
			_add_base(id, b[1])
		else:
			_add_building(id, b[1])
	var radius := Content.cfg_f("towns.lamp_radius", 64.0)
	for p in layout.get("lamps", []):
		var post := Sprite2D.new()
		post.texture = Visuals.sprite("lamp_post")
		post.offset = Vector2(0, -post.texture.get_height() / 2.0)
		post.position = p
		add_child(post)
		var l := Lights.make(radius, Color("#ffcf7a"))
		l.position = p + Vector2(0, -10)
		add_child(l)
		_lamps.append(l)
	var walk: Array = layout.get("walk", [])
	var n := villager_count(town)
	if walk.size() >= 2:
		var jobs: Array[int] = []
		var inn := 0
		for building in layout.get("buildings", []):
			if building[0] not in ["smithy", "market_stall", "workshop_hall", "trading_house", "inn", "tavern"]:
				continue
			var nearest := 0
			for j in walk.size():
				if walk[j].distance_squared_to(building[1]) < walk[nearest].distance_squared_to(building[1]):
					nearest = j
			if building[0] in ["inn", "tavern"]:
				inn = nearest
			else:
				jobs.append(nearest)
		for i in n:
			var v := Villager.new()
			v.setup(walk, ["villager_a", "villager_b", "villager_c"][i % 3], hash(str(town.id)) + i * 7919, layout.get("junctions", {}))
			v.town_id = str(town.id)
			v._anim.self_modulate = Color(["d8f3ca","cbeaff","ffdcc9","ffceac","fff0c1"][inlay.district])
			v.index = i
			v.workplace = jobs[i % jobs.size()] if not jobs.is_empty() else i % walk.size()
			v.evening = inn
			v.display_name = Errands.person_name(str(town.id), i)
			v.door_used.connect(_open_door)
			v.add_to_group("villagers")
			add_child(v)
			_villagers.append(v)


## What floats by the pier: your ships moored or resting here, a couple of fishing boats, and the
## lighthouse at the pier's end if you built one (lit after dark).
func _build_harbour() -> void:
	var h: Dictionary = town.get("harbour", {})
	if h.is_empty():
		return
	if _harbour != null:
		_harbour.queue_free()
	_boats.clear()
	_beacon = null
	_harbour = Node2D.new()
	_harbour.name = "Harbour"
	_harbour.y_sort_enabled = true
	add_child(_harbour)
	var normal := Vector2(h.dir)
	var side := normal.orthogonal()
	for end in [false, true]:
		var lantern := preload("res://src/world/quay_lantern.gd").new()
		lantern.position = (GameState.world.tile_center(h.tip) - position if end else Vector2(h.quay)) - side * GameState.world.tile_size
		lantern.seaward = normal if end else -side
		_harbour.add_child(lantern)
	var moor: Array = h.get("moor", [])
	var k := 0
	if GameState.has_game():
		for tr in Fleet.ships_in(str(town.id)):
			if k >= moor.size():
				break
			_add_boat(str(Fleet.def_of(tr).get("sprite", "ship_cog")), moor[k])
			k += 1
	var decor := 1 if Ports.has(str(town.id), "harbour") else 2
	for i in decor:
		if k >= moor.size():
			break
		_add_boat("fishing_boat", moor[k])
		k += 1
	if GameState.has_game() and Ports.sea().lights.has(str(town.id)):
		var lh := Sprite2D.new()
		lh.texture = Visuals.sprite("lighthouse")
		lh.offset = Vector2(0, -lh.texture.get_height() / 2.0)
		lh.position = h.light
		_harbour.add_child(lh)
		_beacon = Lights.make(Content.cfg_f("towns.lamp_radius", 64.0) * 3.0, Color("#ffe8a0"))
		_beacon.position = (h.light as Vector2) + Vector2(0, -lh.texture.get_height() + 6.0)
		_harbour.add_child(_beacon)


func _add_boat(id: String, at: Vector2) -> void:
	var b := Sprite2D.new()
	b.texture = Visuals.sprite(id)
	b.offset = Vector2(0, -b.texture.get_height() / 2.0)
	b.position = at + Vector2(0, b.texture.get_height() * 0.4)
	b.set_meta("y", b.position.y)
	b.set_meta("phase", WorldModel.hash2(int(at.x), int(at.y), 31) * TAU)
	_harbour.add_child(b)
	_boats.append(b)


## How many townsfolk walk this town's streets (they're numbered 0..n-1; Errands names them).
static func villager_count(t: Dictionary) -> int:
	return Content.cfg_i("towns.villagers_base", 2) + Content.cfg_i("towns.villagers_per_size", 2) * int(t.get("layout", {}).get("size", 1))


static func service_title(tab: String) -> String:
	return str(TITLES.get(tab, tab))


## True if this town's stable lot is a working stable (it sells animals); else it shows a house.
static func has_stable(t: Dictionary) -> bool:
	return GameState.has_game() and not GameState.transports_sold_in(str(t.id)).is_empty()


## The sprite a layout building shows (a stable lot without a stable is a house).
static func shown_id(t: Dictionary, id: String) -> String:
	return "house_c" if id == "stable" and not has_stable(t) else id


## Service buildings of town `t` in world px: [{"tab", "id", "rect"}].
static func services(t: Dictionary) -> Array:
	var out: Array = []
	var center := GameState.world.tile_center(t.tile)
	for b in t.get("layout", {}).get("buildings", []):
		var id := str(b[0])
		if not SERVICES.has(id) or shown_id(t, id) != id:
			continue
		var tex := Visuals.sprite(id)
		var at := center + (b[1] as Vector2)
		out.append({"tab": SERVICES[id], "id": id, "rect": Rect2(at - Vector2(tex.get_width() / 2.0, tex.get_height()), tex.get_size())})
	return out


## The service whose building `pos` (world px) stands at, within `reach` of its sprite: the
## nearest {"tab", "id", "rect"}, or {}.
static func service_near(t: Dictionary, pos: Vector2, reach: float = SERVICE_REACH) -> Dictionary:
	var best: Dictionary = {}
	var best_d := INF
	# A cramped port may have a pier but no lot for a harbour master.
	var h: Dictionary = t.get("harbour", {})
	if not h.is_empty() and Ports.has(str(t.id), "jetty"):
		var quay := GameState.world.tile_center(t.tile) + Vector2(h.quay)
		if pos.distance_to(quay) <= reach:
			best = {"tab": "Harbour", "id": "quay", "rect": Rect2(quay, Vector2.ZERO)}
			best_d = pos.distance_to(quay)
	for s in services(t):
		var r: Rect2 = s.rect
		# Measured to the front (bottom edge), where the door is: in a tight town another building's
		# back can be nearer than the one whose door you stand at.
		# Off to the side counts double, so standing in front of one beats being beside another.
		var d := Vector2((clampf(pos.x, r.position.x, r.end.x) - pos.x) * 2.0, r.end.y - pos.y).length()
		if d <= reach and d < best_d:
			best_d = d
			best = s
	return best


## Where to stand to use the building drawn in `rect` (world px): the centre of the first open
## tile straight below its base, as a feet anchor. Clicking a building walks here.
static func door_of(rect: Rect2) -> Vector2:
	var w := GameState.world
	var x := rect.get_center().x
	var base := w.tile_of(rect.end)
	Pathfinder._gather_towns(base - Vector2i(4, 4), base + Vector2i(4, 4))
	for dy in range(0, 4):
		var t := w.tile_of(Vector2(x, rect.end.y + 2.0 + dy * w.tile_size))
		if not Pathfinder.blocked(t):
			return w.tile_center(t) - Player.FEET_OFFSET
	return Vector2(x, rect.end.y + 4.0)


## The solid base of building `id` standing at `at` (world or local), as a rect.
static func footprint(id: String, at: Vector2) -> Rect2:
	var w := float(Visuals.sprite(id).get_width() - 2)
	return Rect2(at + Vector2(-w / 2.0, -6.0), Vector2(w, 6.0))


## Solid building bases of `t` in world space (for the pathfinder).
static func footprints(t: Dictionary) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var center := GameState.world.tile_center(t.tile)
	for b in t.get("layout", {}).get("buildings", []):
		if not NO_COLLISION.has(str(b[0])):
			out.append(footprint(str(b[0]), center + (b[1] as Vector2)))
	return out


func _add_building(id: String, at: Vector2) -> void:
	var tex := Visuals.sprite(id)
	var s := Sprite2D.new()
	s.texture = tex
	s.offset = Vector2(0, -tex.get_height() / 2.0)
	s.position = at
	# A random roof (or other swappable part) per house, stable for this town and lot.
	s.material = Visuals.swap_material(id, hash([str(town.id), int(at.x), int(at.y)]))
	add_child(s)
	if id.begins_with("house") or SERVICES.has(id):
		var trim := Trim.new()
		trim.setup(town, id, at, tex.get_size())
		s.add_child(trim)
		if id.begins_with("house"):
			var walls := ShaderMaterial.new()
			walls.shader = preload("res://src/world/regional_house.gdshader")
			walls.set_shader_parameter("roof",Color(["65833d","427fab","bb6635","d49357","cfa64d"][trim.district]))
			walls.set_shader_parameter("plaster",Color(["deb77e","fffaf0","969492","e7ab69","e5c990"][trim.district]))
			walls.set_shader_parameter("phase",WorldModel.hash2(int(at.x),int(at.y),81)*0.22-0.11)
			s.material = walls
		if SERVICES.has(id):
			var tab: String = SERVICES[id]
			_lots[tab] = at
			_doors[tab] = trim
			if tab not in ["Market", "Notices", "Inn", "Tavern"]:
				_jobs.append(tab)
	var night := Visuals.sprite_or_null(id + "_night")
	if night:  # windows that glow after dark, untouched by the night tint
		if _unshaded == null:
			_unshaded = CanvasItemMaterial.new()
			_unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		var w := Sprite2D.new()
		w.texture = night
		w.offset = s.offset
		w.material = _unshaded
		w.modulate.a = 0.0
		w.set_meta("phase", WorldModel.hash2(int(at.x), int(at.y), 77) * 10.0)
		s.add_child(w)
		_windows.append(w)
		# A small pool of reflected light at occupied doorways.
		var spill := Sprite2D.new()
		spill.texture = Lights.radial_texture()
		spill.material = _unshaded
		spill.position = Vector2(0, -3)
		spill.scale = Vector2(0.17, 0.075)
		spill.self_modulate = Color(1, 0.65, 0.23, 0.23)
		w.add_child(spill)
	for c in Visuals.chimneys(id):
		_chimneys.append(Vector3(at.x + c.x, at.y + c.y, randf() * 2.0))
	_add_base(id, at)


func _add_base(id: String, at: Vector2) -> void:
	if NO_COLLISION.has(id):
		return
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = at
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	var fp := footprint(id, Vector2.ZERO)
	rect.size = fp.size
	shape.shape = rect
	shape.position = fp.get_center()
	body.add_child(shape)
	add_child(body)


## Chimney smoke: a puff every second or so from each chimney, only when on screen.
func _puff_smoke(delta: float) -> void:
	if _chimneys.is_empty():
		return
	var view := get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_visible_rect()
	view = view.grow(40.0)
	var wind := Wind.strength()
	for i in _chimneys.size():
		var c := _chimneys[i]
		c.z -= delta
		if c.z <= 0.0:
			c.z = randf_range(0.7, 1.3)
			var at := to_global(Vector2(c.x, c.y))
			if view.has_point(at):
				FxLayer.smoke(at, wind)
		_chimneys[i] = c


func _open_door(tab: String) -> void:
	if _doors.has(tab):
		_doors[tab].open_door()


func _schedule(delta: float, hour: float) -> void:
	if _villagers.is_empty():
		return
	_next_visit -= delta
	if _next_visit > 0:
		return
	_next_visit = 0.28
	if str(town.id) != GameState.current_town_id and not get_viewport_rect().grow(180).has_point(get_global_transform_with_canvas().origin):
		return
	_cursor = (_cursor + 1) % _villagers.size()
	var v := _villagers[_cursor]
	if v.talking:
		return
	var rain := Weather.state_at(GameClock.total_hours) in ["rain", "storm"] and str(town.biome) != "desert"
	v.sheltering = rain
	var tab := Life.destination(v.index, hour, rain, _jobs)
	# Spread shoppers around the plaza instead of piling up on the stall.
	if tab == "Market" and v.index != 0:
		var stalls: Array = town.layout.walk
		var stop := (v.index + floori(hour * 2)) % mini(stalls.size(), 5)
		var aisle := "Shop%d" % stop
		if aisle != v.destination:
			var offset := Vector2.from_angle(v.index * 2.4) * 15
			v.carrying = false
			v.visit(aisle, position + Vector2(stalls[stop]) + offset)
		return
	if tab == "Freight":
		var depot := "Warehouse" if _lots.has("Warehouse") else "Traders"
		if v.destination in ["Market", depot] and (not v._route.is_empty() or v._wait > 0):
			return
		v.carrying = v.destination == "Market"
		tab = depot if v.carrying else "Market"
	else:
		v.carrying = false
	if tab == v.destination:
		return
	if not _lots.has(tab):
		v.visit("", Vector2.ZERO)
		return
	if not _entrances.has(tab):
		var at: Vector2 = position + _lots[tab]
		_entrances[tab] = door_of(Rect2(at, Vector2.ZERO))
	v.visit(tab, _entrances[tab])



func _process(_delta: float) -> void:
	var dark := GameClock.darkness()
	var e := dark * 1.1 * Content.cfg_f("towns.lamp_energy", 0.9)
	for l in _lamps:
		var flicker := sin(Time.get_ticks_msec() * 0.004 + l.position.x * 0.23)
		l.energy = e * (1.0 + flicker * 0.045)
	# Lit windows fade in at dusk with a faint candle flicker; a few go dark late at night.
	var h := GameClock.hour_f()
	var t := Time.get_ticks_msec() / 1000.0
	for wnd in _windows:
		var ph := float(wnd.get_meta("phase", 0.0))
		var late := (h >= 23.0 or h < 5.0) and fposmod(ph * 7.3, 1.0) < 0.45
		var threshold := 0.12 + 0.42 * fposmod(ph, 1.0)
		var want := 0.0 if late else smoothstep(threshold, threshold + 0.35, dark)
		wnd.modulate.a = want * (0.92 + 0.08 * sin(t * 5.0 + ph * 3.0))
	_puff_smoke(_delta)
	for b in _boats:  # moored boats ride the swell
		if is_instance_valid(b):
			b.position.y = float(b.get_meta("y")) + sin(t * 1.3 + float(b.get_meta("phase"))) * 0.8
	if _beacon:
		_beacon.energy = dark * 1.6 * (0.85 + 0.15 * sin(t * 2.0))
	_schedule(_delta, h)
