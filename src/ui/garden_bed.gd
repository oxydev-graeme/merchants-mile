extends Control
## A cross-section of the inn garden. One plant row shows the growing stage.
var room: Dictionary


func _ready() -> void:
	custom_minimum_size = Vector2(460, 86)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var winter: bool = GameState.Almanac.season(GameClock.day()).name == "Winter"
	var ripe := int(room.get("left", 0)) > 0
	var grain: bool = room.get("crop", "") == "grain"
	draw_set_transform(Vector2(0, 2), 0, Vector2(2, 2))
	for i in 20:
		var x := 3 + 11 * i
		draw_rect(Rect2(x, 10 + i % 3, 9, 25), Color("574031"))
		draw_rect(Rect2(x, 10 + i % 3, 9, 2), Color("dedfe5" if winter else "9e6940"))
	draw_rect(Rect2(0, 28, 224, 10), Color("43302a"))
	draw_rect(Rect2(0, 33, 224, 6), Color("935735"))
	draw_rect(Rect2(0, 33, 224, 1), Color("dfa15c"))
	for i in 14:
		var x := 7 + i * 16
		draw_rect(Rect2(x, 29, 9, 2), Color("815236"))
		if winter:
			draw_rect(Rect2(x - 5, 28, 16, 3), Color("d9e6fa"))
		if not room.has("crop"):
			continue
		var h := 4 + int(room.growth) * 4 + i % 3
		var c := Color("f7cc60" if ripe and grain else "91bf57")
		draw_rect(Rect2(x + 4, 29 - h, 2, h), c)
		for j in range(3, h, 5):
			draw_rect(Rect2(x + (0 if j % 2 else 5), 29 - j, 5, 3), c.darkened(0.2))
		if ripe:
			draw_rect(Rect2(x + 3, 24 - h, 4, 6), Color("ffe493" if grain else "cb96fc"))
			draw_rect(Rect2(x + 4, 23 - h, 2, 3), Color("fff5c6"))
