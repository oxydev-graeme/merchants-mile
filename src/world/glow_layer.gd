class_name GlowLayer
extends Node2D
## Soft lights on object tiles that shine in the dark (a "glow" colour in tiles.json: glowcaps).
## Scans the tiles around the player a few times a second and keeps a small pool of lights on
## the nearest ones. Nothing is saved: a picked glowcap shows its bare tile, which has no glow.

const SCAN_SECONDS := 0.4
const HALF := Vector2i(16, 10)  ## tiles either side of the player (a little past the screen)
const MAX_LIGHTS := 24
const RADIUS := 26.0

var player: Node2D
var _glow: Dictionary = {}  ## tile index -> Color (built once)
var _lights: Array[PointLight2D] = []
var _t := 0.0


func _ready() -> void:
	for id in Content.ids("tiles"):
		var te := Content.get_entry("tiles", id)
		if te.has("glow"):
			_glow[Content.index_of("tiles", id)] = Color(str(te.glow))
	set_process(not _glow.is_empty())


func _process(delta: float) -> void:
	_t -= delta
	var dark := GameClock.darkness()
	for l in _lights:
		l.energy = dark * 0.55 * (0.9 + 0.1 * sin(Time.get_ticks_msec() / 700.0 + l.position.x))
	if _t > 0.0 or player == null:
		return
	_t = SCAN_SECONDS
	var found := glowing_near(player.global_position) if dark > 0.05 else []
	while _lights.size() < mini(found.size(), MAX_LIGHTS):
		var l := Lights.make(RADIUS, Color.WHITE)
		add_child(l)
		_lights.append(l)
	var w := GameState.world
	for i in _lights.size():
		var l := _lights[i]
		l.visible = i < found.size()
		if l.visible:
			var t: Vector2i = found[i]
			l.position = w.tile_center(t)
			l.color = _glow[w.base_object_at(t.x, t.y)]


## Glowing tiles around `pos`, nearest first (at most MAX_LIGHTS).
func glowing_near(pos: Vector2) -> Array:
	var w := GameState.world
	var c := w.tile_of(pos)
	var out: Array = []
	for dy in range(-HALF.y, HALF.y + 1):
		for dx in range(-HALF.x, HALF.x + 1):
			var t := c + Vector2i(dx, dy)
			if not w.in_bounds(t.x, t.y) or w.is_override(t):
				continue
			if _glow.has(w.base_object_at(t.x, t.y)):
				out.append(t)
	out.sort_custom(func(a, b): return (a - c).length_squared() < (b - c).length_squared())
	return out.slice(0, MAX_LIGHTS)
