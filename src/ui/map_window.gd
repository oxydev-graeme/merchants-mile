class_name MapWindow
extends Control
## World map: biomes, roads, towns, the player. Hover a town (or use Left/Right to cycle,
## nearest first) to see what you know about it. Prices are only known for towns you have
## visited, as of your last visit. Ground you haven't explored is under fog (Fog), and only
## towns you know of are shown; a tavern sells the local map.

signal closed

var _canvas: MapCanvas
var _info: Label
var _towns_sorted: Array = []
var _sel := -1
var _legend: Label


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
	_canvas.clip_contents = true
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.hovered.connect(_on_hover)
	h.add_child(_canvas)
	_info = UiKit.label("", 14)
	_info.custom_minimum_size = Vector2(380, 0)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(_info)
	_legend = UiKit.label("", 12, UiKit.MUTED)
	_legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_legend.custom_minimum_size = Vector2(960, 0)
	v.add_child(_legend)


func open(player_pos: Vector2) -> void:
	_canvas.setup(GameState.world, player_pos)
	_legend.text = "Hover a town or Left/Right to cycle · Yellow: prices you know (grey as they age) · Ringed: news (green: a glut) · Blue: your traders · Teal: your ships · Dashed: sea lanes you know (harbour masters sell charts) · Anchor ring: a port · Diamonds: places found · Gold !: an errand's person · Red cross: bounty · Coin: toll bridge · Blue tick: ford · %d%% of the land explored (taverns sell local maps) · Wheel or +/- zooms, drag pans, C centres on you, 0 shows it all · Esc/M closes" % roundi(Fog.explored_fraction() * 100.0)
	_towns_sorted = GameState.world.towns.filter(func(t): return Fog.town_known(t.id))
	_towns_sorted.sort_custom(func(a, b): return GameState.world.tile_center(a.tile).distance_to(player_pos) < GameState.world.tile_center(b.tile).distance_to(player_pos))
	_sel = 0
	_show(_towns_sorted[0].id)
	if _canvas.zoom > 1.0:
		_canvas.centre_on(player_pos / GameState.world.tile_size)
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
	elif event is InputEventKey and event.pressed and (event as InputEventKey).physical_keycode in [KEY_EQUAL, KEY_KP_ADD]:
		_canvas.zoom_at(1.5, _canvas.size / 2.0)
	elif event is InputEventKey and event.pressed and (event as InputEventKey).physical_keycode in [KEY_MINUS, KEY_KP_SUBTRACT]:
		_canvas.zoom_at(1.0 / 1.5, _canvas.size / 2.0)
	elif event is InputEventKey and event.pressed and (event as InputEventKey).physical_keycode in [KEY_0, KEY_KP_0]:
		_canvas.reset_view()
	elif event is InputEventKey and event.pressed and (event as InputEventKey).physical_keycode == KEY_C:
		_canvas.centre_on(_canvas.player_pos / GameState.world.tile_size)
	elif event.is_action_pressed("ui_right"):
		_sel = (_sel + 1) % _towns_sorted.size()
		_show(_towns_sorted[_sel].id)
		_follow_selection()
	elif event.is_action_pressed("ui_left"):
		_sel = (_sel - 1 + _towns_sorted.size()) % _towns_sorted.size()
		_show(_towns_sorted[_sel].id)
		_follow_selection()
	else:
		return
	get_viewport().set_input_as_handled()


## Zoomed in, cycling towns with the keys pans the map to the one picked.
func _follow_selection() -> void:
	if _canvas.zoom > 1.0:
		_canvas.centre_on(Vector2(GameState.world.town_by_id[_towns_sorted[_sel].id].tile))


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
	if Tolls.gated(town_id):
		lines.append("A walled city: its gate charges a toll by weight%s." % (" (not to you: you are Honoured here)" if Standing.is_at_least(town_id, Standing.HONOURED) else ""))
	lines.append("The country round it is %s." % Danger.name_of(Danger.level_at(w.tile_center(t.tile))).to_lower())
	if Standing.points(town_id) > 0.0:
		lines.append(Standing.sentence(town_id))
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
	if Ports.has(town_id, "jetty"):
		var sail: Array = []
		for nb in SeaLanes.neighbours(w, town_id):
			if Ports.known_lane(int(nb.lane)):
				sail.append(GameState.town_name(str(nb.to)))
		lines.append("
%s%s." % [Ports.level_name(town_id).left(1).to_upper() + Ports.level_name(town_id).substr(1), (": ships sail to " + ", ".join(sail)) if not sail.is_empty() and Ports.has(town_id, "harbour") else ""])
	if t.get("island", false):
		lines.append("An island: reached only by sea.")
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
	var _fog: Texture2D
	const MAX_ZOOM := 8.0
	var zoom := 1.0           ## 1 = the whole world fits; kept between openings
	var pan := Vector2.ZERO   ## canvas px offset of the map's top-left corner
	var _dragging := false
	var _drag_moved := 0.0

	func setup(w: WorldModel, p: Vector2) -> void:
		world = w
		player_pos = p
		if _tex == null:
			_tex = ImageTexture.create_from_image(MapRenderer.render(w, 1, false))
		_fog = ImageTexture.create_from_image(Fog.overlay_image())
		queue_redraw()

	func _k() -> float:
		return size.x / float(world.size_tiles())

	## Tile coordinates -> canvas px, after zoom and pan.
	func _to(tile: Vector2) -> Vector2:
		return tile * _k() * zoom + pan

	## Canvas px -> tile coordinates.
	func _from(px: Vector2) -> Vector2:
		return (px - pan) / (_k() * zoom)

	## Zoom by `factor` keeping the map point under `at` (canvas px) where it is.
	func zoom_at(factor: float, at: Vector2) -> void:
		var tile := _from(at)
		zoom = clampf(zoom * factor, 1.0, MAX_ZOOM)
		pan = at - tile * _k() * zoom
		_clamp_pan()
		queue_redraw()

	## Centre the view on a tile (keeps the zoom).
	func centre_on(tile: Vector2) -> void:
		pan = size / 2.0 - tile * _k() * zoom
		_clamp_pan()
		queue_redraw()

	func reset_view() -> void:
		zoom = 1.0
		pan = Vector2.ZERO
		queue_redraw()

	func _clamp_pan() -> void:
		var lo := size - size * zoom
		pan = Vector2(clampf(pan.x, lo.x, 0.0), clampf(pan.y, lo.y, 0.0))

	func _draw() -> void:
		if world == null:
			return
		draw_texture_rect(_tex, Rect2(pan, size * zoom), false)
		for r in world.roads:
			var pts := PackedVector2Array()
			for p in r.get("points", []):
				pts.append(_to(Vector2(p)))
			if pts.size() > 1:
				draw_polyline(pts, Color("#e6d3a3"), 1.5)
		for b in world.bridges:  # toll bridges: a small coin
			if Fog.is_explored_chunk(world.chunk_of_tile(b.mid)):
				var bp := _to(Vector2(b.mid))
				draw_circle(bp, 3.0, Color.BLACK)
				draw_circle(bp, 2.0, Color("#f0c040"))
		for f in world.fords:  # fords: a pale blue tick across the river
			if Fog.is_explored_chunk(world.chunk_of_tile(f)):
				var fp := _to(Vector2(f))
				draw_line(fp + Vector2(-3, 3), fp + Vector2(3, -3), Color.BLACK, 3.0)
				draw_line(fp + Vector2(-3, 3), fp + Vector2(3, -3), Color("#9fe0ff"), 1.5)
		draw_texture_rect(_fog, Rect2(pan, size * zoom), false)  # unexplored ground (Fog)
		for li in world.lanes.size():  # sea lanes you've charted or sailed: dashed
			if not Ports.known_lane(li):
				continue
			var lpts: Array = world.lanes[li].points
			var lc := Color("#bfe6ff") if world.lanes[li].coastal else Color("#ffffff")
			for k in lpts.size() - 1:
				draw_dashed_line(_to(lpts[k]), _to(lpts[k + 1]), Color(lc, 0.8), 1.2, 4.0)
		var font := ThemeDB.fallback_font
		var me := GameState.market_events
		for e in me.heard_events():  # news: an orange ring (green for a glut)
			var c := Color("#7ee07e") if str(me.def_of(e).get("effect", "")) == "cheap" else Color("#ff9a3c")
			draw_arc(_to(Vector2(world.town_by_id[e.town_id].tile)), 9, 0, TAU, 20, c, 2.0)
		for t in world.towns:
			if not Fog.town_known(t.id):
				continue
			var p := _to(Vector2(t.tile))
			var visited := GameState.visited.has(t.id)
			var col := Color("#c9c9c9")
			if GameState.known_prices.has(t.id):  # bright while your prices are fresh, greying with age
				col = Color("#ffe066").lerp(Color("#9a927a"), GameState.staleness(GameState.price_age(t.id)))
			elif visited:
				col = Color("#9a927a")
			if t.id == selected:
				draw_circle(p, 8, Color(1, 1, 1, 0.35))
			if Ports.has(str(t.id), "harbour"):  # a port: a blue ring
				draw_arc(p, 6.5, 0, TAU, 16, Color("#5ab0ff"), 1.5)
			draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), Color.BLACK)
			draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), col)
			draw_string(font, p + Vector2(6, -4), str(t.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)
		for t in GameState.structures:
			var d := GameState.structure_def(t)
			if d.has("map_color"):
				draw_rect(Rect2(_to(Vector2(t)) - Vector2(2.5, 2.5), Vector2(5, 5)), Color.BLACK)
				draw_rect(Rect2(_to(Vector2(t)) - Vector2(1.5, 1.5), Vector2(3, 3)), Color.html(str(d.map_color)))
		for s in world.sites:  # places you've come across: small diamonds (dim once searched)
			if not Sites.is_seen(str(s.id)):
				continue
			var sp := _to(Vector2(s.tile))
			var sc := Color.html(str(Sites.def_of(s).get("map_color", "#ffffff")))
			if Sites.is_spent(s) and not Sites.is_shrine(s):
				sc = sc.darkened(0.5)
			draw_colored_polygon(PackedVector2Array([sp + Vector2(0, -4), sp + Vector2(4, 0), sp + Vector2(0, 4), sp + Vector2(-4, 0)]), Color.BLACK)
			draw_colored_polygon(PackedVector2Array([sp + Vector2(0, -2.5), sp + Vector2(2.5, 0), sp + Vector2(0, 2.5), sp + Vector2(-2.5, 0)]), sc)
		for q in GameState.quests.active:  # errands: a gold "!" by the town where the person is
			if str(q.template) != "errand":
				continue
			var et := str(q.data.to_town) if str(q.data.kind) == "letter" else str(q.town_id)
			var ep := _to(Vector2(world.town_by_id[et].tile)) + Vector2(-9, -12)
			draw_rect(Rect2(ep - Vector2(2, 1), Vector2(5, 11)), Color.BLACK)
			draw_rect(Rect2(ep + Vector2(-1, 0), Vector2(3, 6)), Color("#f2cc5b"))
			draw_rect(Rect2(ep + Vector2(-1, 7), Vector2(3, 2)), Color("#f2cc5b"))
		for q in GameState.quests.active:  # bounty lairs: a red cross
			if str(q.template) == "bounty" and BountyQuest.remaining(q) > 0:
				var lp := _to(BountyQuest.lair_pos(q) / world.tile_size)
				for dd in [Vector2(4, 4), Vector2(4, -4)]:
					draw_line(lp - dd, lp + dd, Color.BLACK, 3.0)
					draw_line(lp - dd, lp + dd, Color("#ff4040"), 1.5)
		for tr in GameState.traders:  # your hired traders: blue dots; your ships: teal sails
			var tp := _to(TradingHouse.position(tr) / world.tile_size)
			if Fleet.is_ship(tr):
				var tri := PackedVector2Array([tp + Vector2(0, -5), tp + Vector2(4, 3), tp + Vector2(-4, 3)])
				draw_colored_polygon(tri, Color.BLACK)
				draw_colored_polygon(PackedVector2Array([tp + Vector2(0, -3), tp + Vector2(2.5, 2), tp + Vector2(-2.5, 2)]), Color("#40e0c0"))
				continue
			draw_circle(tp, 4, Color.BLACK)
			draw_circle(tp, 2.5, Color("#6ab0ff"))
		var pp := _to(player_pos / world.tile_size)
		draw_circle(pp, 5, Color.BLACK)
		draw_circle(pp, 3.5, Color("#ff5a5a"))

	func _gui_input(event: InputEvent) -> void:
		if world == null:
			return
		var mb := event as InputEventMouseButton
		if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_at(1.25, mb.position)
			accept_event()
		elif mb and mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_at(0.8, mb.position)
			accept_event()
		elif mb and mb.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			_dragging = mb.pressed
			_drag_moved = 0.0
			accept_event()
		elif event is InputEventMouseMotion:
			var mm := event as InputEventMouseMotion
			if _dragging and zoom > 1.0:
				pan += mm.relative
				_drag_moved += mm.relative.length()
				_clamp_pan()
				queue_redraw()
				return
			for t in world.towns:
				if Fog.town_known(t.id) and _to(Vector2(t.tile)).distance_to(mm.position) < 8.0:
					hovered.emit(t.id)
					return
