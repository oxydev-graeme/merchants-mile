extends Node2D
## Short-lived surface fire. Never remove resources or change the save.
var flames := {}
var sprites := {}
var spent := {}
var elapsed := 0.0
var cooldown := 0.0
var pulse := 0.0
var bolt := PackedVector2Array()
var rng := RandomNumberGenerator.new()
var glow: PointLight2D


func _ready() -> void:
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat
	glow = Lights.make(64, Color("ff9a49"))
	add_child(glow)
	set_process(false)


static func fuel(t: Vector2i) -> bool:
	var w := GameState.world
	if not w.in_bounds(t.x, t.y) or w.is_override(t) or w.cleared.has(t):
		return false
	if Content.entry_at("tiles", w.ground_at(t.x, t.y)).id not in ["grass", "forest_floor", "hills"]:
		return false
	for y in range(-2, 3):
		for x in range(-2, 3):
			if GameState.structures.has(t + Vector2i(x, y)):
				return false
	var near := w.nearest_town(w.tile_center(t))
	return near.is_empty() or near.distance > w.town_radius_px(near.town) + 32


func strike(at: Vector2i) -> bool:
	if not flames.is_empty() or cooldown > 0.0 or not fuel(at):
		return false
	spent.clear()
	elapsed = 0
	pulse = 0
	flames[at] = 0.0
	spent[at] = true
	var origin := GameState.world.tile_center(at)
	bolt.clear()
	bolt.append(origin)
	for i in range(1, 22):
		bolt.append(origin + Vector2(rng.randi_range(-10, 10) + i * 2, -i * 20))
	set_process(true)
	queue_redraw()
	return true


func lightning(player: Node2D) -> void:
	if cooldown > 0.0 or not flames.is_empty() or rng.randf() >= Content.cfg_f("wildfire.chance", 0.08):
		return
	var center := GameState.world.tile_of(player.global_position)
	for i in 12:
		var t := center + Vector2i(rng.randi_range(-9, 9), rng.randi_range(-5, 5))
		if t.distance_to(center) > 3 and strike(t):
			Events.message.emit("Lightning caught the brush. Rain will put it out.")
			return


func _process(delta: float) -> void:
	if flames.is_empty():
		cooldown = maxf(0, cooldown - delta)
		if cooldown <= 0:
			set_process(false)
		return
	elapsed += delta
	pulse -= delta
	var spread := pulse <= 0
	if spread:
		pulse = 0.65
	var rain := float(Weather.now().rain)
	var wind := Wind.strength()
	var life := Content.cfg_f("wildfire.burn_seconds", 4.0)
	var duration := Content.cfg_f("wildfire.duration", 18.0)
	var limit := Content.cfg_i("wildfire.max_tiles", 12)
	for t: Vector2i in flames.keys():
		flames[t] += delta * (1.0 + rain * 0.5)
		if elapsed >= duration or flames[t] >= life or (spread and not fuel(t)):
			flames.erase(t)
			continue
		if not spread:
			continue
		var pos := GameState.world.tile_center(t)
		if rng.randf() < 0.45:
			FxLayer.smoke(pos, wind)
		var dir: Vector2i = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN][rng.randi_range(0, 3)]
		if rng.randf() < wind * 0.25:
			dir = Vector2i.RIGHT
		var next := t + dir
		if spent.size() < limit and not spent.has(next) and elapsed < duration - life and rng.randf() < Content.cfg_f("wildfire.spread_chance", 0.48) * (1.0 - rain * 0.4) and fuel(next):
			spent[next] = true
			flames[next] = 0.0
	for tile in sprites.keys():
		if not flames.has(tile):
			sprites[tile].queue_free()
			sprites.erase(tile)
	for tile in flames:
		if not sprites.has(tile):
			var sprite := preload("res://src/building/campfire_flame.gd").new()
			sprite.setup(tile)
			sprite.position = GameState.world.tile_center(tile) + Vector2(0, 4)
			add_child(sprite)
			sprites[tile] = sprite
		sprites[tile].advance(elapsed)
		sprites[tile].scale.y = 0.6 + 0.6 * minf(1, life - float(flames[tile]))
		sprites[tile].modulate.a = minf(1, life - float(flames[tile]))
	if flames.is_empty():
		glow.energy = 0
		cooldown = 30
	else:
		var sum := Vector2.ZERO
		for t in flames:
			sum += GameState.world.tile_center(t)
		glow.position = sum / flames.size()
		glow.energy = (0.8 + 0.15 * sin(elapsed * 18)) * minf(1, (duration - elapsed) * 2)
	queue_redraw()


func _draw() -> void:
	if flames.is_empty():
		return
	if elapsed < 0.18:
		draw_polyline(bolt, Color("839fff80"), 5)
		draw_polyline(bolt, Color("effaff"), 1.5)
