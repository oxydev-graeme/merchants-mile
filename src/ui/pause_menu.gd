class_name PauseMenu
extends Control
## The Esc menu: resume, save, load, settings, controls, new world, quit. Pauses the game.
## Pages (main / settings / controls) swap inside one panel; Esc goes back a page, then
## resumes. Anything that loses progress asks twice (the button changes to "Really ...?").
## It doesn't touch the scene itself: main.gd listens to the signals and does the work.

signal closed
signal save_requested
signal load_requested
signal new_game_requested
signal quit_requested(save_first: bool)

const CONTROLS := [
	["WASD / arrows", "Walk"],
	["Left click", "Walk there (round obstacles) / strike a creature / place when building"],
	["Hold left click", "Keep walking towards the cursor"],
	["Shift", "Sprint (uses stamina)"],
	["Space", "Attack"],
	["E", "Enter a town / use a fire, tent or chest"],
	["T", "Hold up or put away a torch"],
	["I", "Pack (inventory)"],
	["B", "Build; X takes down"],
	["M", "Map"],
	["J", "Journal"],
	["F5 / F9", "Quick save / load"],
	["F8", "Sound on or off"],
	["Esc", "This menu, or close a window"],
]

var _page: VBoxContainer
var _status: Label
var _confirm := ""   ## id of the button waiting for a second press


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var m := UiKit.modal(Vector2(520, 0))
	add_child(m[0])
	var v: VBoxContainer = m[1]
	_page = VBoxContainer.new()
	_page.add_theme_constant_override("separation", 8)
	v.add_child(_page)


func open() -> void:
	visible = true
	get_tree().paused = true
	_show_main()


func close() -> void:
	visible = false
	get_tree().paused = false
	closed.emit()


func _begin(title: String) -> void:
	_confirm = ""
	UiKit.clear(_page)
	_page.add_child(UiKit.label(title, UiKit.TITLE))


func _wide(text: String, cb: Callable) -> Button:
	var b := UiKit.button(text, cb)
	b.custom_minimum_size = Vector2(0, 32)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page.add_child(b)
	return b


func _show_main() -> void:
	_begin("Paused")
	_page.add_child(UiKit.label("%s  ·  %s" % [GameClock.time_string(), _last_saved()], UiKit.BODY, UiKit.MUTED))
	_page.add_child(_gap(4))
	var first := _wide("Resume", close)
	_wide("Save game", func():
		save_requested.emit()
		_status.text = "Saved. " + _last_saved())
	_wide("Load last save", _confirmed.bind("load", "Really load? Unsaved progress is lost", func(): load_requested.emit()))
	_wide("Settings", _show_settings)
	_wide("Controls", _show_controls)
	_wide("New world", _confirmed.bind("new", "Really start a new world? This one is lost unless saved", func(): new_game_requested.emit()))
	_page.add_child(_gap(4))
	_wide("Save and quit", func(): quit_requested.emit(true))
	_wide("Quit without saving", _confirmed.bind("quit", "Really quit without saving?", func(): quit_requested.emit(false)))
	_status = UiKit.label("", UiKit.BODY, UiKit.GOOD)
	_page.add_child(_status)
	first.grab_focus()


## Run `action` on the second press; the first press relabels the button to `ask`.
func _confirmed(id: String, ask: String, action: Callable) -> void:
	if _confirm == id:
		_confirm = ""
		action.call()
		return
	_confirm = id
	var b := get_viewport().gui_get_focus_owner() as Button
	if b:
		b.text = ask
		b.add_theme_color_override("font_color", UiKit.BAD)
		b.add_theme_color_override("font_focus_color", UiKit.BAD)
		b.add_theme_color_override("font_hover_color", UiKit.BAD)


func _last_saved() -> String:
	if not SaveSystem.has_save():
		return "not saved yet"
	var t := FileAccess.get_modified_time(SaveSystem.save_path)
	var mins := int((Time.get_unix_time_from_system() - t) / 60)
	if mins < 1:
		return "saved just now"
	if mins < 120:
		return "saved %d min ago" % mins
	return "saved %d h ago" % (mins / 60)


func _gap(h: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c


func _show_settings() -> void:
	_begin("Settings")
	var first := _slider("Sound effects", "sfx_volume")
	_slider("Ambience", "ambience_volume")
	_check("Mute all sound (F8)", "muted")
	_check("Fullscreen", "fullscreen")
	_check("Show key hints along the bottom", "show_hints")
	_page.add_child(_gap(6))
	_wide("Back", _show_main)
	first.grab_focus()


func _slider(text: String, key: String) -> HSlider:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	_page.add_child(h)
	var l := UiKit.label(text)
	l.custom_minimum_size = Vector2(130, 0)
	h.add_child(l)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = float(Settings.get_value(key))
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.custom_minimum_size = Vector2(0, 20)
	h.add_child(s)
	var pct := UiKit.label("%d%%" % roundi(s.value * 100.0), UiKit.BODY, UiKit.MUTED)
	pct.custom_minimum_size = Vector2(44, 0)
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(pct)
	s.value_changed.connect(func(x: float):
		pct.text = "%d%%" % roundi(x * 100.0)
		Settings.set_value(key, x)
		if key == "sfx_volume":
			Sfx.play("coin", -4.0))
	return s


func _check(text: String, key: String) -> CheckBox:
	var c := CheckBox.new()
	c.text = text
	c.button_pressed = bool(Settings.get_value(key))
	c.toggled.connect(func(on: bool): Settings.set_value(key, on))
	_page.add_child(c)
	return c


func _show_controls() -> void:
	_begin("Controls")
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 4)
	_page.add_child(g)
	for row in CONTROLS:
		g.add_child(UiKit.label(str(row[0]), UiKit.BODY, UiKit.GOLD))
		var d := UiKit.label(str(row[1]))
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(340, 0)
		g.add_child(d)
	_page.add_child(_gap(6))
	_wide("Back", _show_main).grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		var t: String = (_page.get_child(0) as Label).text if _page.get_child_count() > 0 else ""
		if t == "Paused":
			close()
		else:
			_show_main()
		get_viewport().set_input_as_handled()
