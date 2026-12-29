class_name MapWindow
extends Control
## World map: biomes, roads, towns, the player. Hover a town (or use Left/Right to cycle,
## nearest first) to see what you know about it. Prices are only known for towns you have
## visited, as of your last visit. Ground you haven't explored is under fog (Fog), and only
## towns you know of are shown; a tavern sells the local map.

signal closed

var _canvas: MapCanvas
var _info: VBoxContainer
var _scroll: ScrollContainer
var _towns_sorted: Array = []
var _sel := -1
var _legend: Label
var _atlas := false
const Expedition := preload("res://src/world/expedition.gd")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var m := UiKit.modal(Vector2(1000, 640))
	add_child(m[0])
	var v: VBoxContainer = m[1]
	var header := HBoxContainer.new()
	v.add_child(header)
	header.add_child(UiKit.label("Map", 22))
	header.add_child(UiKit.button("Atlas   A", _toggle_atlas))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	_canvas = MapCanvas.new()
	_canvas.custom_minimum_size = Vector2(560, 560)
	_canvas.clip_contents = true
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.hovered.connect(_on_hover)
	h.add_child(_canvas)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(394, 560)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	h.add_child(_scroll)
	_info = VBoxContainer.new()
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info.add_theme_constant_override("separation", 8)
	_scroll.add_child(_info)
	_legend = UiKit.label("", 12, UiKit.MUTED)
	_legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_legend.custom_minimum_size = Vector2(960, 0)
	v.add_child(_legend)


func open(player_pos: Vector2) -> void:
	_canvas.setup(GameState.world, player_pos)
	_legend.text = "%d%% explored    /    Hover or Left-Right: towns    Wheel or +/-: zoom    Drag: pan    C: centre    0: reset    L: Legacy    M/Esc: close" % roundi(Fog.explored_fraction() * 100.0)
	_legend.text += "\nYellow: prices (fade with age)    Rings: news / green glut    Blue: traders    Teal: ships    Dashes: charted lanes    Anchor: port"
	_legend.text += "\nDiamonds: discoveries    Gold !: errand    Red cross: bounty    Coin: toll    Blue tick: ford    Taverns sell maps, harbour masters sell charts"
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
	elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_A:
		_toggle_atlas()
	elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_L:
		var task := Legacies.objective(_canvas.player_pos)
		if task.has("pos"):
			if _canvas.zoom < 3.0:
				_canvas.zoom_at(3.0 / _canvas.zoom, _canvas.size / 2.0)
			_canvas.centre_on(task.pos / GameState.world.tile_size)
			if task.get("town", "") != "":
				_show(task.town)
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
	if not _atlas and town_id != _canvas.selected:
		_show(town_id)


func _toggle_atlas() -> void:
	if _atlas:
		_show(_towns_sorted[_sel].id)
	else:
		show_atlas()


func show_atlas() -> void:
	_atlas = true
	UiKit.clear(_info)
	_scroll.scroll_vertical = 0
	_info.add_child(UiKit.label("Uncharted Lands", 22, UiKit.GOLD))
	var known := []
	var routes := {}
	var cleared := {}
	var total := {}
	var chart := GameState.Almanac.chart()
	for site in GameState.world.sites:
		if not Expedition.eligible(site):
			continue
		var peer := Expedition.partner(site)
		var id := Expedition.key(site, peer)
		total[id] = true
		var state: Dictionary = GameState.sites.get(id, {})
		if state.get("cache", false):
			cleared[id] = true
		if state.get("passage", false):
			routes[id] = true
		if Sites.is_seen(site.id) or site == chart:
			known.append(site)
	_note("%d / %d chests     /     %d passages mapped" % [cleared.size(), total.size(), routes.size()])
	_note("Search a tower or island wreck, then press E again. Taverns offer tower charts. Look along island shores for wrecks.", UiKit.MUTED)
	_note("Select an entry to centre the map. A returns to towns.", UiKit.MUTED)
	known.sort_custom(func(a, b): return Sites.base_of(a).distance_to(_canvas.player_pos) < Sites.base_of(b).distance_to(_canvas.player_pos))
	for site in known:
		var id := Expedition.key(site, Expedition.partner(site))
		var kind := "Cave" if site.type == "ruin" else "Islet"
		var status := "Search first" if not Sites.is_spent(site) else "Ready"
		if cleared.has(id):
			status = "Cleared"
		if routes.has(id):
			status = "Passage"
		var distance := roundi(Sites.base_of(site).distance_to(_canvas.player_pos) / GameState.world.tile_size)
		_info.add_child(UiKit.button("%s   /   %d tiles   /   %s" % [kind, distance, status], _locate.bind(site)))
	_note("Island ports", UiKit.GOLD)
	if not _towns_sorted.any(func(t): return t.get("island", false)):
		_note("Buy a sea chart at a harbour to find island ports.", UiKit.MUTED)
	for town in _towns_sorted:
		if town.get("island", false):
			_info.add_child(UiKit.button(town.name, _locate.bind(town)))


func _locate(place: Dictionary) -> void:
	_canvas.pin = place.tile
	if _canvas.zoom < 4.0:
		_canvas.zoom_at(4.0 / _canvas.zoom, _canvas.size / 2)
	_canvas.centre_on(Vector2(place.tile))


func _show(town_id: String) -> void:
	_atlas = false
	_canvas.pin = Vector2i.MAX
	_canvas.selected = town_id
	_canvas.queue_redraw()
	var w := GameState.world
	var t: Dictionary = w.town_by_id[town_id]
	var dist := w.tile_center(t.tile).distance_to(_canvas.player_pos) / w.tile_size
	var tiles_per_hour := Content.cfg_f("player.speed", 64.0) / w.tile_size * Content.cfg_f("time.day_length_seconds", 600.0) / 24.0
	UiKit.clear(_info)
	_scroll.scroll_vertical = 0
	_info.add_child(UiKit.label(t.name, 24, UiKit.GOLD))
	_note("%s   /   %s   /   %s terrain" % [GameState.town_type_name(town_id), Prosperity.size_name(town_id), Danger.name_of(Danger.level_at(w.tile_center(t.tile)))])
	_note("You are here" if dist * w.tile_size < w.town_radius_px(t) else "%d tiles   /   ~%.1f h on foot, longer by road" % [int(dist), dist / tiles_per_hour], UiKit.MUTED)
	for e in GameState.market_events.events_in(town_id):
		if GameState.market_events.is_heard(e):
			_info.add_child(TradeWindow.news_label(e, Vector2(t.tile), true))
	_info.add_child(HSeparator.new())
	var kp: Dictionary = GameState.known_prices.get(town_id, {})
	if kp.is_empty():
		_note("Market unchecked" if GameState.visited.has(town_id) else "Unvisited   /   Prices unknown")
		var tt := Content.get_entry("town_types", str(t.type))
		_goods("Typical produce", tt.get("produces", {}), UiKit.GOOD, -1.0)
	else:
		var age := GameState.price_age(town_id)
		var stale := GameState.staleness(age) >= 1.0
		_note("Day %d, %02d:00   /   %s%s" % [kp.day, kp.hour, GameState.age_text(age), "   /   Outdated" if stale else ""], UiKit.BAD if stale else UiKit.MUTED)
		var cheap := {}
		var dear := {}
		for g in kp.buy:
			var base := float(Content.get_entry("goods", g).base_price)
			if float(kp.buy[g]) < base * 0.8 and int(kp.stock.get(g, 0)) > 0:
				cheap[g] = kp.buy[g]
			if float(kp.sell[g]) > base * 1.3:
				dear[g] = kp.sell[g]
		_goods("Cheap to buy", cheap, UiKit.GOOD, age)
		_goods("Pays well for", dear, UiKit.GOLD, age)
	var lines: Array = []
	if Tolls.gated(town_id):
		lines.append("Gate toll waived" if Standing.is_at_least(town_id, Standing.HONOURED) else "Gate toll by weight")
	if Standing.points(town_id) > 0.0:
		lines.append(Standing.sentence(town_id))
	if Ports.has(town_id, "jetty"):
		var sail: Array = []
		for nb in SeaLanes.neighbours(w, town_id):
			if Ports.known_lane(int(nb.lane)):
				sail.append(GameState.town_name(str(nb.to)))
		lines.append("%s%s." % [Ports.level_name(town_id).left(1).to_upper() + Ports.level_name(town_id).substr(1), (": ships sail to " + ", ".join(sail)) if not sail.is_empty() and Ports.has(town_id, "harbour") else ""])
	if t.get("island", false):
		lines.append("An island: reached only by sea.")
	for tr in GameState.traders:
		if str(tr.from) == town_id or str(tr.to) == town_id:
			lines.append("\n%s: %s" % [tr.name, TradingHouse.status(tr)])
	for line in lines:
		_note(str(line).strip_edges(), UiKit.MUTED)


func _note(message: String, color: Color = UiKit.TEXT) -> void:
	var note := UiKit.label(message, 14, color)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.add_child(note)


func _goods(title: String, goods: Dictionary, color: Color, age: float) -> void:
	_note(title.to_upper() + "    /    " + str(goods.size()), color)
	if goods.is_empty():
		_note("Nothing special", UiKit.MUTED)
		return
	var grid := GridContainer.new()
	grid.columns = 2
	_info.add_child(grid)
	for g in goods:
		var cell := PanelContainer.new()
		cell.add_theme_stylebox_override("panel", UiKit._box(UiKit.SLOT, UiKit.BORDER, 0, 5))
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(cell)
		var row := UiKit.item(g, "", 32)
		cell.add_child(row)
		var labels := VBoxContainer.new()
		row.add_child(labels)
		labels.add_child(UiKit.label(Content.get_entry("goods", g).name, 14))
		if age >= 0:
			labels.add_child(UiKit.label(GameState.price_text(int(goods[g]), age) + " g", 14, color))


class MapCanvas:
	extends Control
	signal hovered(town_id: String)
	var world: WorldModel
	var player_pos := Vector2.ZERO
	var selected := ""
	var _tex: Texture2D
	var _detail: Texture2D
	var _fog: Texture2D
	const MAX_ZOOM := 8.0
	var zoom := 1.0           ## 1 = the whole world fits; kept between openings
	var pan := Vector2.ZERO   ## canvas px offset of the map's top-left corner
	var _dragging := false
	var _drag_moved := 0.0

	var pin := Vector2i.MAX

	func setup(w: WorldModel, p: Vector2) -> void:
		if world != w:
			_tex = null
			_detail = null
			zoom = 1.0
			pan = Vector2.ZERO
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
		if zoom >= 2.0:
			_prepare_detail()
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

	func _prepare_detail() -> void:
		if _detail == null:
			var n := world.size_chunks * 3
			var img := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
			var colors := MapRenderer.biome_colors()
			var step := world.chunk_size / 3.0
			for y in n:
				for x in n:
					img.set_pixel(x, y, colors[world.biome_at(int((x + 0.5) * step), int((y + 0.5) * step))])
			_detail = ImageTexture.create_from_image(img)

	func _draw() -> void:
		if world == null:
			return
		if zoom >= 2.0:
			draw_texture_rect(_detail, Rect2(pan, size * zoom), false)
			for river in world.rivers:
				var course := PackedVector2Array()
				for point in river.points:
					course.append(_to(Vector2(point)))
				if course.size() > 1:
					draw_polyline(course, Color("#387eb2"), 1.5)
		else:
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
			if t.id == Legacies.destination() or (FirstMile.active() and t.id == str(FirstMile.state().tip.get("to", ""))):
				draw_arc(p, 11, 0, TAU, 24, UiKit.GOLD, 2.0)
			if t.id == selected:
				draw_circle(p, 8, Color(1, 1, 1, 0.35))
			if Ports.has(str(t.id), "harbour"):  # a port: a blue ring
				draw_arc(p, 6.5, 0, TAU, 16, Color("#5ab0ff"), 1.5)
			draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), Color.BLACK)
			draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), col)
			draw_string(font, p + Vector2(6, -4), str(t.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)
		var target := Legacies.survey_target()
		if not target.is_empty():
			var point := _to(Vector2(target.tile))
			draw_arc(point, 10, 0, TAU, 24, Color.SKY_BLUE, 2.0)
			draw_string(font, point + Vector2(10, 12), "Survey", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.SKY_BLUE)
		if GameState.player.has("village"):
			var flag := _to(Vector2(Legacies.village_tile()))
			draw_arc(flag, 9, 0, TAU, 20, Color.LIGHT_GREEN, 2.0)
			draw_string(font, flag + Vector2(9, 12), GameState.Settlement.title(), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.LIGHT_GREEN)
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
		if pin != Vector2i.MAX:
			draw_arc(_to(Vector2(pin)), 10, 0, TAU, 32, UiKit.GOLD, 2)
		for site in world.sites:
			if site.type == "ruin" and GameState.sites.get(site.id, {}).get("passage", false):
				var peer := Expedition.partner(site)
				if not peer.is_empty():
					draw_dashed_line(_to(Vector2(site.tile)), _to(Vector2(peer.tile)), Color("64dbff"), 2, 5)
		var treasure := GameState.Almanac.chart()
		if not treasure.is_empty():
			var cross := _to(Vector2(treasure.tile))
			for diagonal in [Vector2(7, 7), Vector2(-7, 7)]:
				draw_line(cross - diagonal, cross + diagonal, Color.BLACK, 5)
				draw_line(cross - diagonal, cross + diagonal, UiKit.GOLD, 2)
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
		var task := Legacies.objective(player_pos)
		if task.has("pos"):
			var focus := _to(task.pos / world.tile_size)
			var gold := UiKit.GOLD
			draw_colored_polygon(PackedVector2Array([focus + Vector2(-6, -21), focus + Vector2(6, -21), focus + Vector2(0, -13)]), gold)
			draw_arc(focus, 12, 0, TAU, 24, gold, 2.0)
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
