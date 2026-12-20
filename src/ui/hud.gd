class_name Hud
extends Control
## Always-on overlay: time, location, health, stamina, gold, cargo, interaction prompt,
## message log, key hints, Pack/Menu buttons and town name tags. Reads state every frame; no
## game logic here. Town names are drawn here in screen space (not in the world) so the pixel
## font stays at its crisp 12px size instead of being zoomed 3x with the world.

signal pack_pressed
signal menu_pressed

const MAX_MESSAGES := 6
const MESSAGE_SECONDS := 8.0

var player: Player
var context_prompt := ""  ## set by main each frame: build-mode help or a nearby structure's action
var priority_prompt := ""  ## set by main each frame: shown even in town (a pedlar to trade with)
var _time: Label
var _season: Label
var _where: Label
var _hp: ProgressBar
var _st: ProgressBar
var _gold: Label
var _cargo: Label
var _prompt: Label
var _log: VBoxContainer
var _hints: PanelContainer
var _keys: HBoxContainer
var _tags: Dictionary = {}  ## town_id -> Label
var _reputation: Label
var _goal: Label
var _svc_tags: Dictionary = {}  ## "town_id:building" -> Label: names over a town's service buildings


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var p := UiKit.panel()
	var frame := UiKit._box(Color("131e29ed"), Color("816746"), 1, 12)
	frame.border_width_top = 2
	frame.shadow_size = 3
	frame.shadow_color = Color("12132455")
	frame.shadow_offset = Vector2(2, 3)
	p.add_theme_stylebox_override("panel", frame)
	p.position = Vector2(12, 12)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	_time = UiKit.label("", 18, Color("ffe2ac"))
	v.add_child(_time)
	_season = UiKit.label("", 13, Color("c6dca6"))
	v.add_child(_season)
	_where = UiKit.label("", 13, UiKit.MUTED)
	v.add_child(_where)
	_hp = _row(v, "Health", Color("#da6157"))
	_st = _row(v, "Stamina", Color("#76bd92"))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	v.add_child(h)
	_gold = UiKit.label("", 15, UiKit.GOLD)
	h.add_child(_gold)
	_cargo = UiKit.label("", 15)
	h.add_child(_cargo)
	_goal = UiKit.label("", 13, UiKit.GOLD)
	v.add_child(_goal)
	_reputation = UiKit.label("", 13, UiKit.GOLD)
	v.add_child(_reputation)

	# The strip hugs the text: a CenterContainer just below the player holds the label.
	var pc := CenterContainer.new()
	_place(pc, Control.PRESET_CENTER, Rect2(-360, 28, 720, 48))
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pc)
	_prompt = UiKit.world_label("")
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pc.add_child(_prompt)

	_log = VBoxContainer.new()
	_place(_log, Control.PRESET_BOTTOM_LEFT, Rect2(14, -216, 620, 168))
	_log.alignment = BoxContainer.ALIGNMENT_END
	_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_log)

	_hints = PanelContainer.new()
	_hints.add_theme_stylebox_override("panel", UiKit._box(Color("121b27e8"), Color("826c4e"), 1, 5))
	_hints.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var strip := CenterContainer.new()
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(strip, Control.PRESET_BOTTOM_WIDE, Rect2(0, -44, 0, 40))
	add_child(strip)
	strip.add_child(_hints)
	_keys = HBoxContainer.new()
	_keys.add_theme_constant_override("separation", 3)
	_keys.alignment = BoxContainer.ALIGNMENT_CENTER
	_keys.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hints.add_child(_keys)
	for pair in [["WASD", "Walk"], ["Shift", "Run"], ["Space", "Strike"], ["Q", "Dodge"], ["E", "Use"], ["T", "Torch"], ["I", "Pack"], ["B", "Build"], ["M", "Map"], ["J", "Journal"], ["H", "Estate & letters"], ["Esc", "Menu"]]:
		var key := UiKit.label(pair[0], 13, UiKit.GOLD)
		key.add_theme_stylebox_override("normal", UiKit._box(Color("#343941"), Color("#756249"), 1, 4))
		key.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_keys.add_child(key)
		var action := UiKit.label(pair[1] + "  ", 13, Color("#ede7cf"))
		action.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_keys.add_child(action)
	_keys.resized.connect(_fit_controls, CONNECT_DEFERRED)
	get_viewport().size_changed.connect(_fit_controls)
	_fit_controls.call_deferred()

	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 8)
	_place(btns, Control.PRESET_TOP_RIGHT, Rect2(-252, 12, 240, 32))
	btns.alignment = BoxContainer.ALIGNMENT_END
	add_child(btns)
	for spec in [["Pack (I)", pack_pressed], ["Menu (Esc)", menu_pressed]]:
		var sig: Signal = spec[1]
		var b := UiKit.button(str(spec[0]), func(): sig.emit())
		b.focus_mode = Control.FOCUS_NONE  # keyboard focus stays with the game
		b.custom_minimum_size = Vector2(0, 30)
		btns.add_child(b)

	Events.message.connect(add_message)
	Events.phase_changed.connect(_on_phase)


## Anchor a control to a screen edge/corner, then offset it (rect is relative to the anchor).
func _fit_controls() -> void:
	var room := get_viewport_rect().size.x - 16
	var pairs := []
	for i in range(0, _keys.get_child_count(), 2):
		var key := _keys.get_child(i) as Label
		var action := _keys.get_child(i+1) as Label
		var width := key.get_combined_minimum_size().x + action.get_combined_minimum_size().x + 6
		if key.text in ["H","E","I","Esc"]:
			room -= width
		else:
			pairs.append([key,action,width])
	for pair in pairs:
		var fits: bool = room >= pair[2]
		pair[0].visible = fits
		pair[1].visible = fits
		if fits:
			room -= pair[2]


func _place(c: Control, preset: int, rect: Rect2) -> void:
	c.set_anchors_preset(preset)
	c.offset_left = rect.position.x
	c.offset_top = rect.position.y
	c.offset_right = rect.position.x + rect.size.x
	c.offset_bottom = rect.position.y + rect.size.y


func _row(parent: Container, text: String, color: Color) -> ProgressBar:
	var h := HBoxContainer.new()
	parent.add_child(h)
	var l := UiKit.label(text, 13, UiKit.MUTED)
	l.custom_minimum_size = Vector2(64, 0)
	h.add_child(l)
	var b := UiKit.bar(color)
	var fill := UiKit._box(color, color.darkened(0.28), 0, 0)
	fill.border_width_bottom = 2
	b.add_theme_stylebox_override("fill", fill)
	b.add_theme_stylebox_override("background", UiKit._box(Color("0c151e"), Color("43505b"), 1, 0))
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(b)
	return b


func _process(_delta: float) -> void:
	if not GameState.has_game():
		return
	_time.text = GameClock.time_string()
	if GameClock.phase() != "day":
		_time.text += "  /  " + GameClock.phase().capitalize()
	var day := GameClock.day()
	var season := GameState.Almanac.season(day)
	_season.text = "%s %d   /   %s" % [season.name, GameState.Almanac.date(day), season.fair if GameState.Almanac.fair(day) else "I  Calendar"]
	var sky := Weather.label(str(Weather.now().id))
	if season.name == "Winter" and sky == "Rain":
		sky = "Snow"
	if sky != "":
		_time.text += "  ·  " + sky
	var tid := GameState.current_town_id
	if tid != "":
		_where.text = "In %s (%s) · safe" % [GameState.town_name(tid), GameState.town_type_name(tid)]
	elif player and not GameState.camp_at(player.global_position).is_empty():
		_where.text = "By your campfire · safe while it burns (%.1f h of fuel)" % GameState.fuel_hours_left(GameState.camp_at(player.global_position).tile)
	elif player:
		var near := GameState.world.nearest_town(player.global_position)
		var biome := GameState.world.biome_id(GameState.world.biome_at(GameState.world.tile_of(player.global_position).x, GameState.world.tile_of(player.global_position).y))
		_where.text = "%s · %s country · %s is %d tiles away" % [str(Content.get_entry("biomes", biome).get("name", biome)), Danger.name_of(Danger.level_at(player.global_position)), str(near.town.name), int(near.distance / GameState.world.tile_size)]
	_hp.max_value = GameState.health_max()
	_hp.value = GameState.health()
	if player:
		_st.max_value = Content.cfg_f("player.stamina_max", 100.0)
		_st.value = player.stamina
		_st.modulate = Color(1, 0.5, 0.5) if player.exhausted else Color.WHITE
	_gold.text = "%d gold" % GameState.gold()
	_cargo.text = "Cargo %s / %d" % [_fmt(GameState.cargo_weight()), int(GameState.capacity())]
	_reputation.visible = tid != ""
	if tid != "":
		_reputation.text = "Standing   %s   /   %d rep" % [Standing.rank_name(tid), floori(Standing.points(tid))]
	var task := Legacies.objective(player.global_position) if player and bool(Settings.get_value("show_hints")) else {}
	_goal.visible = not task.is_empty()
	_goal.text = task.get("text", "")
	_hints.visible = bool(Settings.get_value("show_hints")) and get_viewport_rect().size.x >= _hints.get_combined_minimum_size().x
	_update_tags()
	_update_service_tags()
	_prompt.text = context_prompt
	if tid != "" and context_prompt == "":
		_prompt.text = "%s: walk up to a building or a townsperson and press E" % GameState.town_name(tid)
	if priority_prompt != "":
		_prompt.text = priority_prompt
	_prompt.visible = _prompt.text != ""


## Name tags over towns that are on (or near) the screen.
func _update_tags() -> void:
	if player == null:
		return
	var w := GameState.world
	var xf := get_viewport().get_canvas_transform()
	var vp := get_viewport_rect().size
	var seen := {}
	for t in w.towns:
		var pos := w.tile_center(t.tile) + Vector2(0, -84)
		if pos.distance_to(player.global_position) > 40.0 * w.tile_size:
			continue
		var sp := xf * pos
		if sp.x < -100 or sp.y < -40 or sp.x > vp.x + 100 or sp.y > vp.y + 40:
			continue
		seen[t.id] = true
		var l: Label = _tags.get(t.id)
		if l == null:
			l = UiKit.world_label(str(t.name))
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			add_child(l)
			move_child(l, 0)  # under the panels
			_tags[t.id] = l
		l.reset_size()
		l.position = (sp - l.size / 2.0).round()
	for id in _tags.keys():
		if not seen.has(id):
			_tags[id].queue_free()
			_tags.erase(id)


## Small name tags ("Smithy", "Inn") over the service buildings of the town you're in, so you
## can find them. Only within `towns.service_tag_tiles` of you.
func _update_service_tags() -> void:
	var seen := {}
	var tid := GameState.current_town_id
	if player and tid != "":
		var t: Dictionary = GameState.world.town_by_id[tid]
		var xf := get_viewport().get_canvas_transform()
		var near := Content.cfg_f("towns.service_tag_tiles", 12.0) * GameState.world.tile_size
		for s in TownNode.services(t):
			var r: Rect2 = s.rect
			var top := Vector2(r.get_center().x, r.position.y - 3.0)
			if top.distance_to(player.global_position) > near:
				continue
			var key := "%s:%s" % [tid, str(s.id)]
			seen[key] = true
			var l: Label = _svc_tags.get(key)
			if l == null:
				l = UiKit.world_label(str(s.tab), UiKit.BODY, UiKit.GOLD)
				l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				add_child(l)
				move_child(l, 0)
				_svc_tags[key] = l
			if s.id == "market_stall":
				var story := GameState.legacy
				l.text = "Market"
				if tid == story.get("port", "") and int(story.step) >= 3:
					l.text += " / " + str(story.get("yard", "Salt Road")).capitalize()
			l.reset_size()
			l.position = (xf * top - Vector2(l.size.x / 2.0, l.size.y)).round()
	# Townsfolk you have errand business with: a gold "!" tag over them anywhere in their town,
	# so you can find them; nearby people show their names.
	if player and tid != "":
		var xf2 := get_viewport().get_canvas_transform()
		for node in get_tree().get_nodes_in_group("villagers"):
			var v := node as Villager
			if v.town_id != tid:
				continue
			var q := Errands.owed_to(tid, v.index)
			var near_me := v.global_position.distance_to(player.global_position) < 3.0 * GameState.world.tile_size
			var contact := v.index == 0 and Legacies.tracking() == "coast" and Legacies.destination() == tid and int(GameState.legacy.get("step", 11)) < 4
			if q.is_empty() and not contact and not (near_me and v.available()):
				continue
			var key := "v:%s:%d" % [tid, v.index]
			seen[key] = true
			var text := v.display_name
			var col := UiKit.TEXT
			if contact and v.available():
				text += "  /  Salt Road (J)"
				col = UiKit.GOLD
			elif contact and q.is_empty():
				continue
			if not q.is_empty():
				text = "! " + v.display_name + ("" if v.available() else " (indoors till morning)")
				col = UiKit.GOLD
			var l: Label = _svc_tags.get(key)
			if l == null:
				l = UiKit.world_label(text, UiKit.BODY, col)
				l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				add_child(l)
				move_child(l, 0)
				_svc_tags[key] = l
			l.text = text
			l.add_theme_color_override("font_color", col)
			l.reset_size()
			l.position = (xf2 * (v.global_position + Vector2(0, -20)) - Vector2(l.size.x / 2.0, l.size.y)).round()
	for k in _svc_tags.keys():
		if not seen.has(k):
			_svc_tags[k].queue_free()
			_svc_tags.erase(k)


func _fmt(x: float) -> String:
	return str(int(x)) if is_equal_approx(x, roundf(x)) else "%.1f" % x


func add_message(text: String) -> void:
	var l := UiKit.world_label(text)
	l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_log.add_child(l)
	while _log.get_child_count() > MAX_MESSAGES:
		_log.get_child(0).free()
	var tw := l.create_tween()
	tw.tween_interval(MESSAGE_SECONDS)
	tw.tween_property(l, "modulate:a", 0.0, 1.0)
	tw.tween_callback(l.queue_free)


func _on_phase(phase: String) -> void:
	match phase:
		"dusk":
			add_message("The sun is setting. The roads grow dangerous after dark.")
		"night":
			add_message("Night has fallen.")
		"dawn":
			add_message("Dawn breaks. The night creatures retreat.")
