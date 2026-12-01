class_name FxLayer
extends Node2D
## Cheap pixel particles drawn on the HD pixel grid (a world px / Visuals.density() square):
## wood and stone chips when you chop or mine, dust and splashes underfoot, leaves, smoke puffs.
## Two instances: `ground` (under the y-sorted entities: ripples, dust settling) and `air` (over
## them: chips, smoke). Purely visual; nothing is saved. Spawn through the static helpers so
## any system can call them without a reference (they do nothing before main has made the layers).
##
## A particle is a Dictionary: p (world pos), v (px/s), g (gravity px/s2), life, age, c (Color),
## s (size in HD px), kind ("px", "ring", "frame": a frame of `tex`), drag, floor (y it lands on).

static var ground: FxLayer
static var air: FxLayer

const MAX := 600

var _parts: Array[Dictionary] = []
var _hd := 1.0 / 1.5


func _ready() -> void:
	_hd = 1.0 / Visuals.density()
	set_process(true)


func add(part: Dictionary) -> void:
	if _parts.size() >= MAX:
		_parts.pop_front()
	part["age"] = 0.0
	_parts.append(part)


func _process(delta: float) -> void:
	if _parts.is_empty():
		return
	var kept: Array[Dictionary] = []
	for q in _parts:
		q.age += delta
		if q.age >= q.life:
			continue
		var v: Vector2 = q.get("v", Vector2.ZERO)
		v.y += float(q.get("g", 0.0)) * delta
		v *= 1.0 - minf(1.0, float(q.get("drag", 0.0)) * delta)
		var p: Vector2 = q.p + v * delta
		if q.has("floor") and p.y > float(q.floor) and v.y > 0.0:  # landed: stop, settle, fade
			p.y = float(q.floor)
			v = Vector2.ZERO
			q.erase("g")
		q.p = p
		q.v = v
		kept.append(q)
	_parts = kept
	queue_redraw()


func _draw() -> void:
	for q in _parts:
		var f: float = q.age / q.life
		var c: Color = q.c
		var fade_from := float(q.get("fade_from", 0.6))
		if f > fade_from:
			c.a *= 1.0 - (f - fade_from) / (1.0 - fade_from)
		var at := _snap(q.p)
		match str(q.get("kind", "px")):
			"px":
				var s := float(q.get("s", 1.0)) * _hd
				draw_rect(Rect2(at, Vector2(s, s)), c)
			"ring":  # a flat pixel ellipse that widens: ripples on water
				var r := roundf(lerpf(float(q.get("r0", 1.0)), float(q.get("r1", 4.0)), f))
				for x in range(-int(r), int(r) + 1):
					if absf(x) >= r - 1.0:
						draw_rect(Rect2(at + Vector2(x, 0) * _hd, Vector2(_hd, _hd)), c)
					elif absf(x) < r * 0.6:
						draw_rect(Rect2(at + Vector2(x, -1.0 - roundf(r * 0.25)) * _hd, Vector2(_hd, _hd)), Color(c, c.a * 0.6))
						draw_rect(Rect2(at + Vector2(x, 1.0 + roundf(r * 0.25)) * _hd, Vector2(_hd, _hd)), Color(c, c.a * 0.6))
			"frame":
				var tex: Texture2D = q.tex
				var n := int(q.get("frames", 1))
				var row := int(q.get("row", 0))
				var rows := int(q.get("rows", 1))
				var fw := tex.get_width() / float(maxi(1, int(q.get("cols", n))))
				var fh := tex.get_height() / float(rows)
				var fi := mini(n - 1, int(f * n)) if not q.has("frame") else int(q.frame)
				if q.has("spin"):
					fi = int(q.age * float(q.spin)) % n
				var src := Rect2(fi * fw, row * fh, fw, fh)
				var flip := bool(q.get("flip", false))
				var dst := Rect2(at - Vector2(fw / 2.0, fh), Vector2(fw * (-1.0 if flip else 1.0), fh))
				if flip:
					dst.position.x += fw
				draw_texture_rect_region(tex, dst, src, c)


func _snap(p: Vector2) -> Vector2:
	return (p / _hd).floor() * _hd


# --- Helpers -----------------------------------------------------------------------------

static func _rnd(a: float, b: float) -> float:
	return randf_range(a, b)


## Chips flying off a struck tree or rock (Events.rock_struck). `broke`: a bigger burst and dust.
static func chips(at: Vector2, material: String, broke: bool) -> void:
	if air == null:
		return
	var cols: Array
	match material:
		"wood":
			cols = [Color("#d4a76e"), Color("#e6c991"), Color("#90644b"), Color("#6a493e")]
		"leaf":
			cols = [Color("#80965b"), Color("#5c784f"), Color("#adba73")]
		_:
			cols = [Color("#9ba8a6"), Color("#c9ccbb"), Color("#677984"), Color("#998967")]
	var n := 12 if broke else 5
	for i in n:
		var dir := Vector2.from_angle(_rnd(-PI * 0.95, -PI * 0.05))
		air.add({"p": at + Vector2(_rnd(-3, 3), _rnd(-6, -2)), "v": dir * _rnd(30, 70), "g": 220.0,
			"floor": at.y + _rnd(1, 4), "life": _rnd(0.6, 1.1), "c": cols[randi() % cols.size()], "s": 1.0 if randf() < 0.7 else 2.0})
	if material == "stone" and not broke:  # a spark off the pick
		air.add({"p": at + Vector2(0, -5), "v": Vector2(_rnd(-30, 30), _rnd(-50, -20)), "life": 0.15, "c": Color("#fff2c0"), "s": 1.0, "fade_from": 0.2})
	if broke:
		dust(at, Color(0.7, 0.66, 0.58, 0.55), 7)


## A soft puff of dust at the feet (sand, dirt): a few pixels drifting up and out.
static func dust(at: Vector2, c: Color, n: int = 3) -> void:
	if ground == null:
		return
	for i in n:
		ground.add({"p": at + Vector2(_rnd(-3, 3), _rnd(-1, 1)), "v": Vector2(_rnd(-10, 10), _rnd(-10, -3)), "drag": 3.0,
			"life": _rnd(0.35, 0.6), "c": c, "s": 1.0 if randf() < 0.6 else 2.0, "fade_from": 0.2})


## A footfall in water: a widening ripple and a couple of droplets.
static func ripple(at: Vector2) -> void:
	if ground == null:
		return
	ground.add({"p": at, "kind": "ring", "r0": 1.0, "r1": 5.0, "life": 0.6, "c": Color(0.85, 0.93, 0.95, 0.75), "fade_from": 0.3})
	for i in 2:
		ground.add({"p": at + Vector2(_rnd(-2, 2), -1), "v": Vector2(_rnd(-15, 15), _rnd(-35, -20)), "g": 180.0, "floor": at.y,
			"life": 0.35, "c": Color(0.9, 0.96, 1.0, 0.8), "s": 1.0})


## A leaf or two kicked up underfoot in the forest.
static func leaves(at: Vector2) -> void:
	if ground == null:
		return
	var cols := [Color("#b08256"), Color("#d49a48"), Color("#854448"), Color("#80965b")]
	ground.add({"p": at + Vector2(_rnd(-2, 2), 0), "v": Vector2(_rnd(-14, 14), _rnd(-22, -12)), "g": 90.0, "floor": at.y + _rnd(0, 2),
		"life": _rnd(0.7, 1.0), "c": cols[randi() % cols.size()], "s": 1.0})


## One smoke puff from a chimney top: rises, drifts with the wind, grows and fades.
static func smoke(at: Vector2, wind: float) -> void:
	if air == null:
		return
	var tex := Visuals.sprite_or_null("smoke_puff")
	if tex:
		air.add({"p": at, "v": Vector2(wind * _rnd(4, 9), _rnd(-9, -6)), "drag": 0.15, "life": _rnd(2.6, 3.4), "kind": "frame",
			"tex": tex, "frames": 6, "cols": 6, "c": Color(1, 1, 1, 0.7), "fade_from": 0.35})
	else:
		for i in 2:
			air.add({"p": at + Vector2(_rnd(-1, 1), 0), "v": Vector2(wind * _rnd(4, 9), _rnd(-9, -6)), "life": _rnd(2.0, 2.8),
				"c": Color(0.82, 0.83, 0.8, 0.5), "s": 2.0, "fade_from": 0.3})
