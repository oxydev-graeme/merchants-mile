class_name MapWindow
extends Control
## World map: biomes, roads, towns, the player. Hover a town (or use Left/Right to cycle,
## nearest first) to see what you know about it. Prices are only known for towns you have
## visited, as of your last visit.

signal closed

var _canvas: MapCanvas
var _info: Label
var _towns_sorted: Array = []
var _sel := -1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var m := UiKit.modal(Vector2(1000, 640))
	add_child(m[0])
	var v: VBoxContainer = m[1]
	v.add_child(UiKit.label("Map", 22))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	_canvas = MapCanvas.new()
	_canvas.custom_minimum_size = Vector2(560, 560)
	_canvas.hovered.connect(_on_hover)
	h.add_child(_canvas)
	_info = UiKit.label("", 14)
	_info.custom_minimum_size = Vector2(380, 0)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(_info)
	v.add_child(UiKit.label("Hover a town or Left/Right to cycle · Yellow: prices you know (grey as they age) · Ringed: news (green: a glut) · Blue: your traders · Esc/M closes", 12, UiKit.MUTED))


func open(player_pos: Vector2) -> void:
	_canvas.setup(GameState.world, player_pos)
	_towns_sorted = GameState.world.towns.duplicate()
	_towns_sorted.sort_custom(func(a, b): return GameState.world.tile_center(a.tile).distance_to(player_pos) < GameState.world.tile_center(b.tile).distance_to(player_pos))
	_sel = 0
	_show(_towns_sorted[0].id)
	visible = true
	get_tree().paused = true


func close() -> void:
	visible = false
	get_tree().paused = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("map"):
		close()
	elif event.is_action_pressed("ui_right"):
		_sel = (_sel + 1) % _towns_sorted.size()
		_show(_towns_sorted[_sel].id)
	elif event.is_action_pressed("ui_left"):
		_sel = (_sel - 1 + _towns_sorted.size()) % _towns_sorted.size()
		_show(_towns_sorted[_sel].id)
	else:
		return
	get_viewport().set_input_as_handled()


func _on_hover(town_id: String) -> void:
	_show(town_id)


func _show(town_id: String) -> void:
	_canvas.selected = town_id
	_canvas.queue_redraw()
	var w := GameState.world
	var t: Dictionary = w.town_by_id[town_id]
	var dist := w.tile_center(t.tile).distance_to(_canvas.player_pos) / w.tile_size
	var tiles_per_hour := Content.cfg_f("player.speed", 64.0) / w.tile_size * Content.cfg_f("time.day_length_seconds", 600.0) / 24.0
	var lines: Array = []
	lines.append("%s\n%s, %s" % [t.name, GameState.town_type_name(town_id), Prosperity.size_name(town_id)])
	if Standing.points(town_id) > 0.0:
		lines.append("You are " + Standing.summary(town_id) + " here.")
	if dist * w.tile_size < w.town_radius_px(t):
		lines.append("You are here.")
	else:
		lines.append("%d tiles away (about %.1f hours on foot, more by road)" % [int(dist), dist / tiles_per_hour])
	var kp: Dictionary = GameState.known_prices.get(town_id, {})
	if kp.is_empty():
		lines.append("\n" + ("You haven't checked the market here yet." if GameState.visited.has(town_id) else "Not visited yet. Prices unknown."))
		var tt := Content.get_entry("town_types", str(t.type))
		lines.append("Towns like this usually make: " + ", ".join(tt.get("produces", {}).keys().map(func(g): return str(Content.get_entry("goods", g).name).to_lower())))
	else:
		var age := GameState.price_age(town_id)
		lines.append("\nPrices as of day %d, %02d:00 (%s)%s:" % [int(kp.day), int(kp.hour), GameState.age_text(age),
			", likely changed since" if GameState.staleness(age) >= 1.0 else ""])
		var cheap: Array = []
		var dear: Array = []
		for g in kp.buy:
			var base := float(Content.get_entry("goods", g).base_price)
			if float(kp.buy[g]) < base * 0.8 and int(kp.stock.get(g, 0)) > 0:
				cheap.append("%s %s" % [Content.get_entry("goods", g).name, GameState.price_text(int(kp.buy[g]), age)])
			if float(kp.sell[g]) > base * 1.3:
				dear.append("%s %s" % [Content.get_entry("goods", g).name, GameState.price_text(int(kp.sell[g]), age)])
		lines.append("Cheap to buy: " + (", ".join(cheap) if not cheap.is_empty() else "nothing special"))
		lines.append("Pays well for: " + (", ".join(dear) if not dear.is_empty() else "nothing special"))
	for e in GameState.market_events.events_in(town_id):
		if GameState.market_events.is_heard(e):
			lines.append("\nNews: " + GameState.market_events.headline(e) + " (about %d days left)" % GameState.market_events.days_left(e))
	for tr in GameState.traders:
		if str(tr.from) == town_id or str(tr.to) == town_id:
			lines.append("\n%s: %s" % [tr.name, TradingHouse.status(tr)])
	_info.text = "\n".join(lines)


class MapCanvas:
	extends Control
	signal hovered(town_id: String)
	var world: WorldModel
	var player_pos := Vector2.ZERO
	var selected := ""
	var _tex: Texture2D

	func setup(w: WorldModel, p: Vector2) -> void:
		world = w
		player_pos = p
		if _tex == null:
			_tex = ImageTexture.create_from_image(MapRenderer.render(w, 1, false))
		queue_redraw()

	func _k() -> float:
		return size.x / float(world.size_tiles())

	func _draw() -> void:
		if world == null:
			return
		draw_texture_rect(_tex, Rect2(Vector2.ZERO, size), false)
		var k := _k()
		for r in world.roads:
			var pts := PackedVector2Array()
			for p in r.get("points", []):
				pts.append(Vector2(p) * k)
			if pts.size() > 1:
				draw_polyline(pts, Color("#e6d3a3"), 1.5)
		var font := ThemeDB.fallback_font
		var me := GameState.market_events
		for e in me.heard_events():  # news: an orange ring (green for a glut)
			var c := Color("#7ee07e") if str(me.def_of(e).get("effect", "")) == "cheap" else Color("#ff9a3c")
			draw_arc(Vector2(world.town_by_id[e.town_id].tile) * k, 9, 0, TAU, 20, c, 2.0)
		for t in world.towns:
			var p := Vector2(t.tile) * k
			var visited := GameState.visited.has(t.id)
			var col := Color("#c9c9c9")
			if GameState.known_prices.has(t.id):  # bright while your prices are fresh, greying with age
				col = Color("#ffe066").lerp(Color("#9a927a"), GameState.staleness(GameState.price_age(t.id)))
			elif visited:
				col = Color("#9a927a")
			if t.id == selected:
				draw_circle(p, 8, Color(1, 1, 1, 0.35))
			draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), Color.BLACK)
			draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), col)
			draw_string(font, p + Vector2(6, -4), str(t.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)
		for t in GameState.structures:
			var d := GameState.structure_def(t)
			if d.has("map_color"):
				draw_rect(Rect2(Vector2(t) * k - Vector2(2.5, 2.5), Vector2(5, 5)), Color.BLACK)
				draw_rect(Rect2(Vector2(t) * k - Vector2(1.5, 1.5), Vector2(3, 3)), Color.html(str(d.map_color)))
		for tr in GameState.traders:  # your hired traders: blue dots
			var tp := TradingHouse.position(tr) / world.tile_size * k
			draw_circle(tp, 4, Color.BLACK)
			draw_circle(tp, 2.5, Color("#6ab0ff"))
		var pp := player_pos / world.tile_size * k
		draw_circle(pp, 5, Color.BLACK)
		draw_circle(pp, 3.5, Color("#ff5a5a"))

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseMotion and world:
			var k := _k()
			for t in world.towns:
				if (Vector2(t.tile) * k).distance_to(event.position) < 8.0:
					hovered.emit(t.id)
					return
