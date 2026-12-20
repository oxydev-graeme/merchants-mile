extends Node2D
## A shielded brass lantern with a broken reflection on the seaward side.
var seaward: Vector2
var light: PointLight2D
var phase := 0.0


func _ready() -> void:
	light = Lights.make(62, Color("ffc579"))
	light.position.y = -11
	add_child(light)
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat
	phase = global_position.x * 0.12


func _process(delta: float) -> void:
	phase += delta * 3
	visible = GameClock.darkness() > 0.08 and get_viewport_rect().grow(200).has_point(get_global_transform_with_canvas().origin)
	if visible:
		light.energy = GameClock.darkness() * (0.93 + 0.06 * sin(phase))
		queue_redraw()


func _draw() -> void:
	draw_texture_rect(preload("res://art/hd/woodland/harbour_lamp.png"), Rect2(-4,-17,9,18),false)
	for i in 9:
		var p := seaward * (10 + 3 * i) + Vector2(2 * sin(phase + i), 0)
		var tile := GameState.world.tile_of(global_position + p)
		if Content.entry_at("tiles", GameState.world.ground_at(tile.x, tile.y)).id in ["water", "deep_water"]:
			var width := 5 + roundi(3 * sin(phase * 1.3 + i * 3))
			draw_rect(Rect2(p.round() - Vector2(width * 0.5, 0), Vector2(width, 1)), Color(1, 0.76, 0.32, (0.65 - i * 0.06) * light.energy))
