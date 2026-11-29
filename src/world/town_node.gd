class_name TownNode
extends Node2D
## Visual and physical presence of a town, built from town.layout (see TownLayout): buildings
## along the streets, clutter, lamps and villagers walking about. (Its name tag is drawn by the
## Hud in screen space.) Town logic (market, quests) lives in GameState; this node is only what
## you see and bump into. The ground (square, streets) is in WorldModel.overrides.

## Things too small to bother walking round: no collision for these.
const NO_COLLISION := ["bench", "planter"]
## Which building offers which part of the town window (TradeWindow.TABS). Walk up to one and
## press E. Titles are what the HUD tag and the window header call them.
const SERVICES := {"market_stall": "Market", "notice_board": "Notices", "inn": "Inn", "tavern": "Tavern",
	"smithy": "Smithy", "stable": "Stable", "workshop_hall": "Workshop", "trading_house": "Traders"}
const TITLES := {"Market": "The market", "Notices": "The notice board", "Inn": "The inn", "Tavern": "The tavern",
	"Smithy": "The smithy", "Stable": "The stable", "Workshop": "Workshop yard", "Traders": "The trading house"}
## px round a building's sprite that counts as at its door. Building bases block whole tiles, so
## the first tile you can stand on in front of one can be up to ~27 px below the sprite.
const SERVICE_REACH := 30.0

var town: Dictionary
var _lamps: Array[PointLight2D] = []
var _villagers: Array[Villager] = []


func setup(t: Dictionary, world: WorldModel) -> void:
	town = t
	name = "Town_" + str(t.id)
	position = world.tile_center(t.tile)
	y_sort_enabled = true


func _ready() -> void:
	_build()
	Events.town_changed.connect(_on_town_changed)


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
	_build()


func _build() -> void:
	var layout: Dictionary = town.get("layout", {})
	for b in layout.get("buildings", []):
		_add_building(shown_id(town, str(b[0])), b[1])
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
		for i in n:
			var v := Villager.new()
			v.setup(walk, ["villager_a", "villager_b", "villager_c"][i % 3], hash(str(town.id)) + i * 7919)
			v.town_id = str(town.id)
			v.index = i
			v.display_name = Errands.person_name(str(town.id), i)
			v.add_to_group("villagers")
			add_child(v)
			_villagers.append(v)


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
			return w.tile_center(t) + Vector2(0, 3)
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
	add_child(s)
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


func _process(_delta: float) -> void:
	var dark := GameClock.darkness()
	var e := dark * 1.1 * Content.cfg_f("towns.lamp_energy", 0.9)
	for l in _lamps:
		l.energy = e
	# Most townsfolk go indoors after dark; a couple stay out.
	for i in _villagers.size():
		_villagers[i].indoors = dark > 0.6 and i >= 1 + _villagers.size() / 4
