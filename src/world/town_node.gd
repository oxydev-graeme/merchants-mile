class_name TownNode
extends Node2D
## Visual and physical presence of a town, built from town.layout (see TownLayout): buildings
## along the streets, clutter, lamps and villagers walking about. (Its name tag is drawn by the
## Hud in screen space.) Town logic (market, quests) lives in GameState; this node is only what
## you see and bump into. The ground (square, streets) is in WorldModel.overrides.

## Things too small to bother walking round: no collision for these.
const NO_COLLISION := ["bench", "planter"]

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
		_add_building(str(b[0]), b[1])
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
	var n := Content.cfg_i("towns.villagers_base", 2) + Content.cfg_i("towns.villagers_per_size", 2) * int(layout.get("size", 1))
	if walk.size() >= 2:
		for i in n:
			var v := Villager.new()
			v.setup(walk, ["villager_a", "villager_b", "villager_c"][i % 3], hash(str(town.id)) + i * 7919)
			add_child(v)
			_villagers.append(v)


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
