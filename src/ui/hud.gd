class_name Hud
extends Control
## Always-on overlay: time, location, health, stamina, gold, cargo, interaction prompt,
## message log and key hints. Reads state every frame; no game logic here.

const MAX_MESSAGES := 6
const MESSAGE_SECONDS := 8.0

var player: Player
var context_prompt := ""  ## set by main each frame: build-mode help or a nearby structure's action
var _time: Label
var _where: Label
var _hp: ProgressBar
var _st: ProgressBar
var _gold: Label
var _cargo: Label
var _prompt: Label
var _log: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var p := UiKit.panel(0.85)
	p.position = Vector2(12, 12)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	_time = UiKit.label("", 18)
	v.add_child(_time)
	_where = UiKit.label("", 13, UiKit.MUTED)
	v.add_child(_where)
	_hp = _row(v, "Health", Color("#d65050"))
	_st = _row(v, "Stamina", Color("#e0c040"))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	v.add_child(h)
	_gold = UiKit.label("", 15, UiKit.GOLD)
	h.add_child(_gold)
	_cargo = UiKit.label("", 15)
	h.add_child(_cargo)

	_prompt = UiKit.label("", 16)
	_place(_prompt, Control.PRESET_CENTER, Rect2(-360, 28, 720, 48))  # just below the player
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.add_theme_color_override("font_outline_color", Color.BLACK)
	_prompt.add_theme_constant_override("outline_size", 4)
	add_child(_prompt)

	_log = VBoxContainer.new()
	_place(_log, Control.PRESET_BOTTOM_LEFT, Rect2(14, -200, 620, 168))
	_log.alignment = BoxContainer.ALIGNMENT_END
	_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_log)

	var keys := UiKit.label("WASD move · Shift sprint · Space attack · E use · B build · M map · J journal · F5 save · F9 load · F8 sound", 12, UiKit.MUTED)
	_place(keys, Control.PRESET_BOTTOM_RIGHT, Rect2(-900, -28, 888, 20))
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	keys.add_theme_color_override("font_outline_color", Color.BLACK)
	keys.add_theme_constant_override("outline_size", 3)
	add_child(keys)

	Events.message.connect(add_message)
	Events.phase_changed.connect(_on_phase)


## Anchor a control to a screen edge/corner, then offset it (rect is relative to the anchor).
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
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(b)
	return b


func _process(_delta: float) -> void:
	if not GameState.has_game():
		return
	_time.text = "%s  ·  %s" % [GameClock.time_string(), GameClock.phase().capitalize()]
	var tid := GameState.current_town_id
	if tid != "":
		_where.text = "In %s (%s) · safe" % [GameState.town_name(tid), GameState.town_type_name(tid)]
	elif player and not GameState.camp_at(player.global_position).is_empty():
		_where.text = "By your campfire · safe while it burns (%.1f h of fuel)" % GameState.fuel_hours_left(GameState.camp_at(player.global_position).tile)
	elif player:
		var near := GameState.world.nearest_town(player.global_position)
		var biome := GameState.world.biome_id(GameState.world.biome_at(GameState.world.tile_of(player.global_position).x, GameState.world.tile_of(player.global_position).y))
		_where.text = "%s · %s is %d tiles away" % [str(Content.get_entry("biomes", biome).get("name", biome)), str(near.town.name), int(near.distance / GameState.world.tile_size)]
	_hp.max_value = GameState.health_max()
	_hp.value = GameState.health()
	if player:
		_st.max_value = Content.cfg_f("player.stamina_max", 100.0)
		_st.value = player.stamina
		_st.modulate = Color(1, 0.5, 0.5) if player.exhausted else Color.WHITE
	_gold.text = "%d gold" % GameState.gold()
	_cargo.text = "Cargo %s / %d" % [_fmt(GameState.cargo_weight()), int(GameState.capacity())]
	_prompt.text = "[E] Visit %s (market, notices, stable, inn)" % GameState.town_name(tid) if tid != "" else context_prompt


func _fmt(x: float) -> String:
	return str(int(x)) if is_equal_approx(x, roundf(x)) else "%.1f" % x


func add_message(text: String) -> void:
	var l := UiKit.label(text, 14)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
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
