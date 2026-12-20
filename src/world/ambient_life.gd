class_name AmbientLife
extends Node
## The small life around the player that makes the world feel lived in. All visual or audio,
## all random, nothing saved:
##   - glints and little crests winking on open water
##   - leaves drifting down in woods, with the wind
##   - fireflies on warm dry nights in meadows, woods and swamps (they glow through the dark)
##   - butterflies over meadows by day
##   - small flocks of birds pecking on the ground that take off when you come close
##     (sparrows in the country and towns, crows on hills and in woods, gulls on the coast)
##   - cloud shadows drifting over the land on fair days
##   - now and then a distant call: an owl, a wolf, birdsong, a crow, a dog, gulls, frogs
## Draws on three canvases main.gd makes: `low` (under the y-sorted entities), `high` (over them)
## and `glow` (over them, unshaded, so it isn't darkened by the night tint).
## Tuning: config.json "ambient".

var player: Node2D
var low: Node2D
var high: Node2D
var glow: Node2D
var clouds: ColorRect

var _t := 0.0
var _scan := 0.0
var _shore: Array[Vector4] = []
var _last_scan := Vector2i.MAX
var _rabbits: Array[Dictionary] = []
var _rabbit_rng := RandomNumberGenerator.new()
var _rabbit_delay := 0.0
var _rain_strength := 0.0
var _glints: Array[Vector3] = []     ## world x, y, phase
var _leaves: Array[Dictionary] = []
var _flies: Array[Dictionary] = []
var _butterflies: Array[Dictionary] = []
var _flocks: Array[Dictionary] = []  ## {species, birds: Array[Dictionary]}
var _flock_t := 3.0
var _call_t := 12.0
var _cloud_offset := Vector2.ZERO
var _biome := ""
var _water: Dictionary = {}          ## tile index -> true for open water
var _hd := 1.0 / 1.5
var _glint_tex: Texture2D
var _leaf_tex: Texture2D
var _butterfly_tex: Texture2D
var _bird_tex: Dictionary = {}


func _ready() -> void:
	_rabbit_rng.seed = GameState.world.world_seed + 316
	_hd = 1.0 / Visuals.density()
	for id in ["water", "deep_water"]:
		_water[Content.index_of("tiles", id)] = true
	_glint_tex = Visuals.sprite_or_null("water_glint")
	_leaf_tex = Visuals.sprite_or_null("leaf_fall")
	_butterfly_tex = Visuals.sprite_or_null("butterfly")
	for sp in ["sparrow", "crow", "gull"]:
		_bird_tex[sp] = Visuals.sprite_or_null("bird_" + sp)
	low.draw.connect(_draw_low)
	high.draw.connect(_draw_high)
	glow.draw.connect(_draw_glow)
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = mat
	if clouds:
		var sm := ShaderMaterial.new()
		sm.shader = load("res://src/shaders/cloud_shadows.gdshader")
		sm.set_shader_parameter("hd", _hd)
		clouds.material = sm
		clouds.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if player == null or GameState.world == null:
		return
	_t += delta
	var w := GameState.world
	var pt := w.tile_of(player.global_position)
	_biome = w.biome_id(w.biome_at(pt.x, pt.y))
	var dark := GameClock.darkness()
	var weather := Weather.now()
	var rain := float(weather.get("rain", 0.0))
	var wind := Wind.strength()
	_scan -= delta
	if _scan <= 0.0:
		_scan = 0.5
		if pt != _last_scan:
			_last_scan = pt
			_scan_water(pt)
	_update_leaves(delta, wind)
	_update_flies(delta, dark, rain)
	_update_butterflies(delta, dark, rain)
	_update_birds(delta)
	_rain_strength = 0.0 if _biome == "desert" or GameState.Almanac.season(GameClock.day()).name == "Winter" else rain
	_update_rabbits(delta, dark)
	_update_clouds(delta, wind, dark, weather)
	_update_calls(delta, dark, rain)
	low.queue_redraw()
	high.queue_redraw()
	glow.queue_redraw()


func _view_rect() -> Rect2:
	var vp := low.get_viewport()
	var inv := vp.get_canvas_transform().affine_inverse()
	var size := vp.get_visible_rect().size
	return Rect2(inv * Vector2.ZERO, inv.basis_xform(size))


# --- Water glints ---------------------------------------------------------------------------

func _scan_water(pt: Vector2i) -> void:
	_glints.clear()
	_shore.clear()
	var w := GameState.world
	var ts := float(w.tile_size)
	var density := Content.cfg_f("ambient.glint_density", 0.35)
	# Sample the border once. Neighbours share the same water mask.
	var water := {}
	for y in range(pt.y - 13, pt.y + 14):
		for x in range(pt.x - 21, pt.x + 22):
			if w.in_bounds(x, y) and _water.has(w.ground_at(x, y)):
				water[Vector2i(x, y)] = true
	for dy in range(-12, 13):
		for dx in range(-20, 21):
			var x := pt.x + dx
			var y := pt.y + dy
			if not water.has(Vector2i(x, y)):
				continue
			for dir: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				var next := Vector2i(x, y) + dir
				if w.in_bounds(next.x, next.y) and not water.has(next):
					_shore.append(Vector4((x + 0.5) * ts, (y + 0.5) * ts, dir.x, dir.y))
			if WorldModel.hash2(x, y, 515) > density:
				continue
			var ox := WorldModel.hash2(x, y, 516) * (ts - 8.0) + 4.0
			var oy := WorldModel.hash2(x, y, 517) * (ts - 6.0) + 4.0
			_glints.append(Vector3(x * ts + ox, y * ts + oy, WorldModel.hash2(x, y, 518) * 7.0))


func _draw_glints() -> void:
	for g in _glints:
		var period := 3.5 + fposmod(g.z * 1.7, 3.0)
		var k := fposmod(_t + g.z, period)
		if k > 0.9:
			continue
		var frame := int(k / 0.9 * 6.0)
		var at := (Vector2(g.x, g.y) / _hd).floor() * _hd
		if _glint_tex:
			var fw := _glint_tex.get_width() / 6.0
			low.draw_texture_rect_region(_glint_tex, Rect2(at - Vector2(fw / 2.0, 0), Vector2(fw, _glint_tex.get_height())),
				Rect2(frame * fw, 0, fw, _glint_tex.get_height()))
		else:
			var a := sin(k / 0.9 * PI)
			var c := Color(0.92, 0.96, 0.95, 0.8 * a)
			var span := 1 + int(a * 2.0)
			for i in range(-span, span + 1):
				low.draw_rect(Rect2(at + Vector2(i * _hd, 0), Vector2(_hd, _hd)), c)


# --- Falling leaves -------------------------------------------------------------------------

func _update_leaves(delta: float, wind: float) -> void:
	var rate := 0.0
	if _biome == "forest":
		rate = Content.cfg_f("ambient.leaf_rate", 1.4)
	elif _biome == "swamp":
		rate = 0.5
	var season := GameState.Almanac.season(GameClock.day())
	rate *= (1.0 + wind) * (3.0 if season.name == "Autumn" else 1.0)
	if randf() < rate * delta and _leaves.size() < 40:
		var r := _view_rect()
		var start := Vector2(randf_range(r.position.x - 40.0, r.end.x), r.position.y + randf_range(-10.0, r.size.y * 0.6))
		_leaves.append({"p": start, "land": start.y + randf_range(30.0, 110.0), "age": 0.0, "phase": randf() * TAU,
			"row": [0, 1, 1, 2, 2, 3][randi() % 6], "lie": 0.0})
	var kept: Array[Dictionary] = []
	for l in _leaves:
		l.age += delta
		var p: Vector2 = l.p
		if p.y < float(l.land):
			p.x += (wind * 22.0 + sin(l.age * 3.0 + l.phase) * 10.0) * delta
			p.y += (14.0 + sin(l.age * 2.0 + l.phase) * 6.0) * delta
		else:
			l.lie += delta
		l.p = p
		if l.lie < 2.5:
			kept.append(l)
	_leaves = kept


func _draw_leaves() -> void:
	for l in _leaves:
		var at := (Vector2(l.p) / _hd).floor() * _hd
		var a := 1.0 - clampf((float(l.lie) - 1.5) / 1.0, 0.0, 1.0)
		if _leaf_tex:
			var fw := _leaf_tex.get_width() / 4.0
			var fh := _leaf_tex.get_height() / 4.0
			var fi := 0 if float(l.lie) > 0.0 else int(float(l.age) * 6.0) % 4
			high.draw_texture_rect_region(_leaf_tex, Rect2(at, Vector2(fw, fh)), Rect2(fi * fw, int(l.row) * fh, fw, fh), Color(1, 1, 1, a))
		else:
			var cols := [Color("#80965b"), Color("#d49a48"), Color("#b1594b"), Color("#90644b")]
			high.draw_rect(Rect2(at, Vector2(_hd * 2.0, _hd)), Color(cols[int(l.row)], a))


# --- Fireflies -----------------------------------------------------------------------------

func _update_flies(delta: float, dark: float, rain: float) -> void:
	var want := 0
	if dark > 0.6 and rain < 0.15 and _biome in ["grassland", "forest", "swamp"]:
		want = Content.cfg_i("ambient.fireflies", 14)
	while _flies.size() < want:
		var r := _view_rect()
		_flies.append({"p": Vector2(randf_range(r.position.x, r.end.x), randf_range(r.position.y, r.end.y)),
			"phase": randf() * TAU, "speed": randf_range(0.4, 0.9), "blink": randf_range(1.5, 3.5)})
	if _flies.size() > want:
		_flies.resize(want)
	var r2 := _view_rect().grow(40.0)
	for f in _flies:
		var ph: float = f.phase
		f.p += Vector2(sin(_t * f.speed + ph) * 9.0, cos(_t * f.speed * 1.3 + ph * 2.0) * 6.0) * delta
		if not r2.has_point(f.p):  # wandered off screen: reappear somewhere in view
			var r := _view_rect()
			f.p = Vector2(randf_range(r.position.x, r.end.x), randf_range(r.position.y, r.end.y))


func _draw_glow() -> void:
	for f in _flies:
		var k := fposmod(_t + float(f.phase), float(f.blink)) / float(f.blink)
		var a := clampf(sin(k * PI) * 1.4, 0.0, 1.0)
		if a <= 0.02:
			continue
		var at := (Vector2(f.p) / _hd).floor() * _hd
		var core := Color(0.85, 1.0, 0.45, a)
		var halo := Color(0.55, 0.8, 0.25, a * 0.55)
		glow.draw_rect(Rect2(at, Vector2(_hd, _hd)), core)
		for d in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
			glow.draw_rect(Rect2(at + d * _hd, Vector2(_hd, _hd)), halo)


# --- Butterflies -----------------------------------------------------------------------------

func _update_butterflies(delta: float, dark: float, rain: float) -> void:
	var want := 0
	if dark < 0.2 and rain < 0.1 and _biome == "grassland":
		want = Content.cfg_i("ambient.butterflies", 4)
	while _butterflies.size() < want:
		var r := _view_rect()
		_butterflies.append({"p": Vector2(randf_range(r.position.x, r.end.x), randf_range(r.position.y, r.end.y)),
			"phase": randf() * TAU, "row": randi() % 2, "dir": Vector2.from_angle(randf() * TAU)})
	if _butterflies.size() > want:
		_butterflies.resize(want)
	var r2 := _view_rect().grow(30.0)
	for b in _butterflies:
		if randf() < delta * 0.8:
			b.dir = (b.dir as Vector2).rotated(randf_range(-1.2, 1.2))
		b.p += (b.dir as Vector2) * 14.0 * delta + Vector2(0, sin(_t * 7.0 + float(b.phase)) * 10.0 * delta)
		if not r2.has_point(b.p):
			var r := _view_rect()
			b.p = Vector2(randf_range(r.position.x, r.end.x), randf_range(r.position.y, r.end.y))


func _draw_butterflies() -> void:
	for b in _butterflies:
		var at := (Vector2(b.p) / _hd).floor() * _hd
		var fi := int(_t * 12.0 + float(b.phase) * 3.0) % 4
		if _butterfly_tex:
			var fw := _butterfly_tex.get_width() / 4.0
			var fh := _butterfly_tex.get_height() / 2.0
			high.draw_texture_rect_region(_butterfly_tex, Rect2(at, Vector2(fw, fh)), Rect2(fi * fw, int(b.row) * fh, fw, fh))
		else:
			var c := Color("#f3e6c5") if int(b.row) == 0 else Color("#d0805c")
			var span := 1.0 if fi == 2 else 2.0
			high.draw_rect(Rect2(at - Vector2(span * _hd, 0), Vector2(_hd, _hd)), c)
			high.draw_rect(Rect2(at + Vector2(span * _hd, 0), Vector2(_hd, _hd)), c)


# --- Birds -----------------------------------------------------------------------------------

func _species() -> String:
	match _biome:
		"beach", "ocean":
			return "gull"
		"hills", "forest", "mountains":
			return "crow"
		"grassland", "swamp":
			return "sparrow"
	return ""


func _update_birds(delta: float) -> void:
	_flock_t -= delta
	var sp := _species()
	if GameState.current_town_id != "":
		sp = "sparrow"
	if _flock_t <= 0.0:
		_flock_t = randf_range(6.0, 14.0)
		if sp != "" and _flocks.size() < Content.cfg_i("ambient.max_flocks", 2) and GameClock.darkness() < 0.4:
			_spawn_flock(sp)
	var kept: Array[Dictionary] = []
	for fl in _flocks:
		var alive := false
		for b in fl.birds:
			_update_bird(b, delta)
			if not b.gone:
				alive = true
		if alive:
			kept.append(fl)
	_flocks = kept


func _spawn_flock(sp: String) -> void:
	var w := GameState.world
	for attempt in 8:
		var at := player.global_position + Vector2.from_angle(randf() * TAU) * randf_range(70.0, 150.0)
		var t := w.tile_of(at)
		if not w.is_walkable(t) or _water.has(w.ground_at(t.x, t.y)):
			continue
		var birds: Array = []
		for i in randi_range(2, 5):
			birds.append({"p": at + Vector2(randf_range(-10, 10), randf_range(-6, 6)), "state": "ground", "t": randf() * 2.0,
				"frame": 0, "flip": randf() < 0.5, "v": Vector2.ZERO, "gone": false, "delay": randf_range(0.0, 0.35)})
		_flocks.append({"species": sp, "birds": birds})
		return


func _update_bird(b: Dictionary, delta: float) -> void:
	if b.gone:
		return
	var p: Vector2 = b.p
	var d := p - player.global_position
	b.t += delta
	if b.state == "ground":
		var pv: Variant = player.get("velocity")
		var running := pv is Vector2 and (pv as Vector2).length() > 90.0
		if d.length() < Content.cfg_f("ambient.bird_scare_px", 44.0) or (running and d.length() < 80.0):
			b.state = "startle"
		elif b.t > 0.5:
			b.t = 0.0
			var r := randf()
			if r < 0.25:  # a hop
				b.frame = 4
				b.flip = randf() < 0.5
				b.p = p + Vector2(-2.0 if b.flip else 2.0, randf_range(-1, 1))
			else:
				b.frame = [0, 1, 2, 3, 0, 0][randi() % 6]
	elif b.state == "startle":
		b.delay -= delta
		if b.delay <= 0.0:
			b.state = "fly"
			var away := d.normalized() if d.length() > 0.1 else Vector2.RIGHT
			b.v = (away + Vector2(randf_range(-0.4, 0.4), -0.9)).normalized() * randf_range(70.0, 95.0)
			b.flip = b.v.x < 0.0
			if randf() < 0.5 and Sfx.has_file("wingflap"):
				Sfx.play("wingflap", -10.0, 0.15, "wingflap")
	else:
		b.v = (b.v as Vector2) * (1.0 + delta * 0.6)
		b.p = p + (b.v as Vector2) * delta
		b.frame = 8 + int(b.t * 14.0) % 4
		if d.length() > 320.0:
			b.gone = true


func _draw_birds(on: Node2D, flying: bool) -> void:
	for fl in _flocks:
		var tex: Texture2D = _bird_tex.get(fl.species)
		for b in fl.birds:
			if b.gone or (b.state == "fly") != flying:
				continue
			var at := (Vector2(b.p) / _hd).floor() * _hd
			if tex:
				var fw := tex.get_width() / 4.0
				var fh := tex.get_height() / 3.0
				var fi := int(b.frame)
				var dst := Rect2(at - Vector2(fw / 2.0, fh), Vector2(fw, fh))
				if b.flip:
					dst = Rect2(dst.position + Vector2(fw, 0), Vector2(-fw, fh))
				on.draw_texture_rect_region(tex, dst, Rect2((fi % 4) * fw, (fi / 4) * fh, fw, fh))
			else:
				var c := Color("#6a493e") if fl.species == "sparrow" else (Color("#262532") if fl.species == "crow" else Color("#f3e6c5"))
				on.draw_rect(Rect2(at - Vector2(_hd, _hd * 2.0), Vector2(_hd * 2.0, _hd * 2.0)), c)
				if flying and int(b.frame) % 2 == 0:
					on.draw_rect(Rect2(at - Vector2(_hd * 3.0, _hd * 3.0), Vector2(_hd * 6.0, _hd)), c)


# --- Cloud shadows -------------------------------------------------------------------------

func _update_clouds(delta: float, wind: float, dark: float, weather: Dictionary) -> void:
	if clouds == null:
		return
	var r := _view_rect()
	clouds.position = r.position - Vector2(4, 4)
	clouds.size = r.size + Vector2(8, 8)
	_cloud_offset += Vector2(-(6.0 + wind * 10.0), -2.0) * delta
	var fair := 1.0 - clampf(float(weather.get("dark", 0.0)) * 4.0, 0.0, 1.0)
	var sm := clouds.material as ShaderMaterial
	sm.set_shader_parameter("offset", _cloud_offset)
	sm.set_shader_parameter("strength", Content.cfg_f("ambient.cloud_shadow", 0.14) * (1.0 - dark) * fair)


# --- Distant calls ---------------------------------------------------------------------------

func _update_calls(delta: float, dark: float, rain: float) -> void:
	_call_t -= delta
	if _call_t > 0.0:
		return
	_call_t = randf_range(Content.cfg_f("ambient.call_min_s", 14.0), Content.cfg_f("ambient.call_max_s", 34.0))
	var in_town := GameState.current_town_id != ""
	var night := dark > 0.6
	var pool: Array[String] = []
	if in_town:
		var district := preload("res://src/world/country.gd").region(GameState.world.town_by_id.get(GameState.current_town_id,{}))
		pool.append(["call_owl" if night else "call_bird","call_gull","call_howl","call_crow","call_dog"][district])
	else:
		match _biome:
			"forest":
				pool.append_array(["call_owl", "call_howl"] if night else ["call_bird", "call_crow"])
			"swamp":
				pool.append_array(["call_frog", "call_owl"] if night else ["call_frog"])
			"beach", "ocean":
				pool.append_array(["call_frog"] if night else ["call_gull"])
			"hills", "mountains":
				pool.append_array(["call_howl"] if night else ["call_crow"])
			_:
				pool.append_array(["call_owl", "call_howl"] if night else ["call_bird"])
	if rain > 0.5:
		pool = pool.filter(func(id): return id in ["call_howl", "call_dog", "call_frog"])
	pool = pool.filter(func(id): return Sfx.has_file(id))
	if not pool.is_empty():
		Sfx.play(pool[randi() % pool.size()], randf_range(-16.0, -8.0), 0.05)


func _draw_low() -> void:
	_draw_water()
	_draw_glints()
	_draw_rabbits()
	_draw_birds(low, false)


func _draw_high() -> void:
	_draw_leaves()
	_draw_butterflies()
	_draw_birds(high, true)


func _draw_water() -> void:
	var half := GameState.world.tile_size * 0.5
	for edge in _shore:
		var normal := Vector2(edge.z, edge.w)
		var tangent := normal.orthogonal()
		var center := Vector2(edge.x, edge.y)
		for i in 4:
			var p := center + tangent * half * (0.5 * i - 0.75)
			var wave := sin(p.dot(tangent) * 0.076 + _t * (2.4 + _rain_strength))
			p += normal * (half - 3.0 + wave * 1.5)
			var line := tangent * (1.6 + wave * 0.6)
			low.draw_line((p - line).round(), (p + line).round(), Color(0.78, 0.95, 0.98, 0.36 + wave * 0.2 + _rain_strength * 0.13))
	if _rain_strength > 0.05:
		for g in _glints:
			var age := fposmod(_t * 1.6 + g.z, 1.0)
			if age < 0.55:
				var p := Vector2(g.x, g.y)
				var c := Color(0.84, 0.95, 1, (0.55 - age) * _rain_strength)
				for side in [-1, 1]:
					low.draw_rect(Rect2((p + Vector2(-age * 6, side * age * 3)).round(), Vector2(1 + floorf(age * 12), 1)), c)


func _rabbit_space(t: Vector2i) -> bool:
	var w := GameState.world
	return w.is_walkable(t) and not w.is_override(t) and not GameState.structures.has(t) and Content.entry_at("tiles", w.ground_at(t.x, t.y)).id in ["grass", "forest_floor"]


func _update_rabbits(delta: float, dark: float) -> void:
	var w := GameState.world
	var center := w.tile_of(player.global_position)
	_rabbit_delay -= delta
	if _rabbit_delay <= 0 and _rabbits.size() < 4 and dark < 0.45 and _rain_strength < 0.7 and GameState.current_town_id == "":
		_rabbit_delay = 2.0
		for attempt in 10:
			var t := center + Vector2i(_rabbit_rng.randi_range(-12, 12), _rabbit_rng.randi_range(-7, 7))
			if t.distance_to(center) >= 5 and _rabbit_space(t):
				_rabbits.append({"tile": t, "from": w.tile_center(t), "pos": w.tile_center(t), "hop": 1.0, "wait": 0.8, "face": 1})
				break
	for b in _rabbits.duplicate():
		var distance: float = b.pos.distance_to(player.global_position)
		if distance > w.tile_size * 24 or dark > 0.8:
			_rabbits.erase(b)
			continue
		var flee := distance < w.tile_size * 4 or _rain_strength > 0.7
		if b.hop < 1.0:
			b.hop = minf(1.0, b.hop + delta * (5 if flee else 3))
			b.pos = b.from.lerp(w.tile_center(b.tile), b.hop)
			continue
		b.wait -= delta
		if b.wait > 0 and not flee:
			continue
		b.wait = _rabbit_rng.randf_range(0.6, 3.0)
		var best := -INF
		var goal: Vector2i = b.tile
		for dir: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = b.tile + dir
			if not _rabbit_space(next):
				continue
			var score := _rabbit_rng.randf() + (next.distance_to(center) * 3 if flee else 0.0)
			if score > best:
				best = score
				goal = next
		if goal != b.tile:
			if goal.x != b.tile.x:
				b.face = signi(goal.x - b.tile.x)
			b.from = b.pos
			b.tile = goal
			b.hop = 0.0


const RABBIT := preload("res://art/hd/woodland/rabbit_detail.png")


func _draw_rabbits() -> void:
	for b in _rabbits:
		var p: Vector2 = (b.pos / _hd).round() * _hd
		low.draw_set_transform(p, 0, Vector2(b.face, 1) * _hd)
		low.draw_rect(Rect2(-6, -1, 13, 2), Color("28203955"))
		var lift := roundi(sin(b.hop * PI) * 6)
		var frame := 2 if lift > 0 else (1 if b.wait >= 1.2 else 0)
		low.draw_texture_rect_region(RABBIT, Rect2(-10, -17 - lift, 20, 18), Rect2(frame * 40, 0, 40, 36))
		low.draw_set_transform(Vector2.ZERO)
