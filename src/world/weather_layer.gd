class_name WeatherLayer
extends CanvasLayer
## Draws the weather over the world (under the vignette and UI): slanting rain streaks in screen
## space, a white fog haze, and lightning flashes in a storm. The weather itself is Weather.now().
## No rain falls in the desert (the player's biome decides, so you can walk out of it).
## Each drop falls to its own spot on the screen and lands there as a splash: a little crown of
## spray and a ring that spreads and fades, snapped to the world's pixel grid. A storm's rain
## is heavier, so it splashes more. The falling streaks are screen space (they're in the air);
## a splash is pinned to the ground where it landed, so it stays put as the camera moves.

# Tile a fixed world-space patch so panning, zooming and teleporting never move a flake.
const SNOW_PATCH := Vector2(448, 256)
var _flakes := PackedVector3Array()  # world x, y, fall speed
const MAX_DROPS := 420
const SPLASH_LIFE := 0.28  ## seconds a splash ring lasts

signal lightning(player_node: Node2D)
var player: Node2D
var _snow := false
var _slant := 0.22
var _drops: PackedVector3Array = PackedVector3Array()  ## x, y, speed (screen px)
var _land: PackedFloat32Array = PackedFloat32Array()   ## screen y where each drop hits the ground
var _splashes: PackedVector3Array = PackedVector3Array()  ## world x, y, age (s)
var _canvas: Control
var _fog: ColorRect
var _flash: ColorRect
var _rain := 0.0
var _fog_a := 0.0
var _flash_t := 0.0
var _next_flash := 6.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	layer = 4
	_rng.randomize()
	_fog = ColorRect.new()
	_fog.color = Color(0.86, 0.88, 0.9, 0.0)
	_fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fog.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_fog)
	_canvas = Control.new()
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.draw.connect(_draw_rain)
	add_child(_canvas)
	_flash = ColorRect.new()
	_flash.color = Color(0.9, 0.92, 1.0, 0.0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_flash)


func _process(delta: float) -> void:
	var w := Weather.now()
	var dry := false
	if player and GameState.world:
		var t := GameState.world.tile_of(player.global_position)
		dry = GameState.world.biome_id(GameState.world.biome_at(t.x, t.y)) == "desert"
	_slant = move_toward(_slant, 0.08 + Wind.strength() * 0.23, delta * 0.35)
	var want_rain := 0.0 if dry else float(w.rain)
	_rain = move_toward(_rain, want_rain, delta * 0.5)
	_snow = GameState.Almanac.season(GameClock.day()).name == "Winter" and not dry
	Sfx.rain_level = _rain * (0.15 if _snow else 1.0)
	_fog_a = move_toward(_fog_a, float(w.fog), delta * 0.3)
	var night := GameClock.darkness()
	_fog.color.a = _fog_a * lerpf(0.42, 0.18, night)
	_fog.color = Color(lerpf(0.86, 0.3, night), lerpf(0.88, 0.33, night), lerpf(0.9, 0.42, night), _fog.color.a)
	var size := get_viewport().get_visible_rect().size
	var count := int(MAX_DROPS * _rain)
	_update_snow(delta, count if _snow else 0)
	var want := 0 if _snow else count
	while _drops.size() < want:
		var y0 := _rng.randf() * size.y
		_drops.append(Vector3(_rng.randf() * size.x, y0, _rng.randf_range(520.0, 760.0)))
		_land.append(_rng.randf_range(y0, size.y + 40.0))
	if _drops.size() > want:
		_drops.resize(want)
		_land.resize(want)
	for i in _drops.size():
		var d := _drops[i]
		d.y += d.z * delta
		d.x -= d.z * _slant * delta
		if d.y >= _land[i]:
			if d.y < size.y and d.x > 0.0:
				var at := get_viewport().get_canvas_transform().affine_inverse() * Vector2(d.x, _land[i])
				_splashes.append(Vector3(roundf(at.x), roundf(at.y), 0.0))
			d = Vector3(_rng.randf() * (size.x + 120.0), -_rng.randf() * 40.0, d.z)
			_land[i] = _rng.randf_range(0.0, size.y + 40.0)
		elif d.x < -20.0:
			d = Vector3(_rng.randf() * (size.x + 120.0), -_rng.randf() * 40.0, d.z)
		_drops[i] = d
	var kept := PackedVector3Array()
	for sp in _splashes:
		sp.z += delta
		if sp.z < SPLASH_LIFE:
			kept.append(sp)
	_splashes = kept
	_canvas.queue_redraw()
	# Lightning in a storm.
	_flash_t = maxf(0.0, _flash_t - delta * 3.0)
	if str(w.id) == "storm" and not dry and not _snow:
		_next_flash -= delta
		if _next_flash <= 0.0:
			_next_flash = _rng.randf_range(5.0, 14.0)
			_flash_t = 1.0
			Sfx.thunder()
			if player:
				lightning.emit(player)
	_flash.color.a = _flash_t * _flash_t * 0.5


func _update_snow(delta: float, count: int) -> void:
	while _flakes.size() < count:
		_flakes.append(Vector3(_rng.randf() * SNOW_PATCH.x, _rng.randf() * SNOW_PATCH.y, _rng.randf_range(24, 36)))
	if _flakes.size() > count:
		_flakes.resize(count)
	for i in _flakes.size():
		var f := _flakes[i]
		f.y = fposmod(f.y + delta * f.z, SNOW_PATCH.y)
		f.x = fposmod(f.x - delta * f.z * _slant * 2.0, SNOW_PATCH.x)
		_flakes[i] = f


static func _snow_position(f: Vector3, xf: Transform2D) -> Vector2:
	var sway := 2.0 * sin(f.y * TAU * 5.0 / SNOW_PATCH.y + f.z)
	return xf * Vector2(f.x + sway, f.y)


func _draw_rain() -> void:
	if _flakes.is_empty() and _drops.is_empty() and _splashes.is_empty():
		return
	var night := GameClock.darkness()
	var col := Color(0.75, 0.82, 0.95, lerpf(0.5, 0.3, night))
	var hi := Color(0.92, 0.95, 1.0, col.a * 1.2)
	# Everything is drawn in HD art pixels (world px / Visuals.density(), times the camera zoom)
	# on that pixel grid, so rain matches the sprites. Splashes sit where they fell in the world.
	var xf := get_viewport().get_canvas_transform()
	var px := maxf(1.0, roundf(xf.get_scale().x / Visuals.density()))
	var origin := xf.origin
	for sp in _splashes:
		var f := sp.z / SPLASH_LIFE
		var a := col.a * 1.3 * (1.0 - f)
		var c := Color(col.r, col.g, col.b, a)
		var at := _snap(xf * Vector2(sp.x, sp.y), origin, px)
		if f < 0.5:
			# The crown: droplets thrown up and out in a little arc, falling back.
			var k := f / 0.5
			var h := roundf(sin(k * PI) * 3.0)
			var spread := roundf(lerpf(1.0, 3.0, k))
			for side in [-1.0, 1.0]:
				_px(at + Vector2(side * spread, -h) * px, px, Color(hi, a))
				_px(at + Vector2(side * (spread - 1.0), -h - 1.0) * px, px, c)
			if k < 0.35:
				_px(at + Vector2(0, -2.0 - roundf(k * 6.0)) * px, px, Color(hi, a))  # the rebound jet
		# The ring: a flat pixel ellipse (two rows) that widens and thins.
		var r := roundf(lerpf(1.0, 4.0, f))
		for x in range(-int(r), int(r) + 1):
			var edge := absf(x) >= r - 1.0
			var row := 0.0 if absf(x) > r * 0.5 else -1.0
			if edge or absf(x) > r * 0.5:
				_px(at + Vector2(x, row + 1.0) * px, px, Color(c, a * (0.9 if edge else 0.5)))
			if absf(x) <= r * 0.5:
				_px(at + Vector2(x, -1.0 + 1.0) * px, px, Color(c, a * 0.25))
				_px(at + Vector2(x, -1.0) * px, px, Color(c, a * (0.75 if absf(x) > r * 0.25 else 0.2)))
	if not _flakes.is_empty():
		var period := xf.get_scale() * SNOW_PATCH
		var size := get_viewport().get_visible_rect().size
		for f in _flakes:
			var start := _snow_position(f, xf).posmodv(period)
			var y := start.y
			while y < size.y + px:
				var x := start.x
				while x < size.x + px:
					_px(_snap(Vector2(x, y), origin, px), px, Color(0.91, 0.96, 1.0, 0.8))
					x += period.x
				y += period.y
	for d in _drops:
		# A slanting streak of HD pixels: a bright head and a tail that fades upwards.
		var n := clampi(int(d.z * 0.011), 5, 9)
		var head := _snap(Vector2(d.x, d.y), Vector2.ZERO, px)
		for k in n:
			var p := head + Vector2(roundf(k * _slant), -k) * px
			_px(p, px, hi if k == 0 else Color(col, col.a * (1.0 - float(k) / n)))


func _snap(p: Vector2, origin: Vector2, px: float) -> Vector2:
	return ((p - origin) / px).floor() * px + origin


func _px(p: Vector2, px: float, c: Color) -> void:
	_canvas.draw_rect(Rect2(p, Vector2(px, px)), c)
