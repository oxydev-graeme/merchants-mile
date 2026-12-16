extends Node2D
## Pixel flames drawn over the unlit stone ring. Each fire has a stable phase.
const FPS := 12
const COAL := Color("ac3b20")
const ORANGE := Color("f17a27")
const GOLD := Color("ffbb39")
const CORE := Color("fff1a0")
var frame := -1
var phase := 0.0


func setup(tile: Vector2i) -> void:
	phase = WorldModel.hash2(tile.x, tile.y, 833) * TAU
	var glow := CanvasItemMaterial.new()
	glow.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = glow


func advance(seconds: float) -> void:
	var next := floori(seconds * FPS)
	if frame != next:
		frame = next
		queue_redraw()


func _draw() -> void:
	var t := frame / float(FPS)
	var pulse := t * 9.0 + phase
	var lean := sin(pulse * 0.7) + 0.5 * sin(pulse * 1.7)
	draw_rect(Rect2(-4, -5, 8, 2), COAL)
	for side: int in [-1, 1, 0]:
		var height := (9 if side == 0 else 5) + roundi(1.6 * sin(pulse + side * 2.2) + sin(pulse * 1.8))
		for y in height:
			var u := y / float(height)
			var x := 3 * side + roundi(u * (lean * 2 + sin(pulse + u * 5 + side)))
			var r := floori((1.0 - u * u) * (2.7 if side == 0 else 1.7))
			draw_rect(Rect2(x - r, -5 - y, 2 * r + 1, 1), ORANGE)
			if r > 0:
				draw_rect(Rect2(x - r + 1, -5 - y, 2 * r - 1, 1), GOLD)
			if side == 0 and u < 0.52:
				draw_rect(Rect2(x, -5 - y, 1, 1), CORE)
	for i in 3:
		var age := fposmod(t * 1.3 + i * 0.33 + phase, 1.0)
		if age < 0.8:
			var x := roundi(3 * sin(phase + i * 4 + age * 4) + age * 3)
			draw_rect(Rect2(x, -9 - floori(15 * age), 1, 1), Color(GOLD, 1.0 - age))
