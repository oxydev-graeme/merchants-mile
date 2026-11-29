class_name SettingsPanel
extends VBoxContainer
## The settings dialog's contents, in three tabs: Sound, Display, Gameplay. Every change goes
## straight to Settings.set_value (applied and saved at once). Used by the pause menu and the
## title screen; `back` fires when the player is done.

signal back

const TABS := ["Sound", "Display", "Gameplay"]
const WINDOW_LABELS := {"windowed": "Windowed", "maximised": "Maximised", "borderless": "Borderless fullscreen", "fullscreen": "Exclusive fullscreen"}

var _tab := "Sound"
var _tab_row: HBoxContainer
var _body: VBoxContainer


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	_tab_row = HBoxContainer.new()
	_tab_row.add_theme_constant_override("separation", 4)
	add_child(_tab_row)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 8)
	_body.custom_minimum_size = Vector2(0, 250)
	add_child(_body)
	var b := UiKit.button("Back", func(): back.emit())
	b.custom_minimum_size = Vector2(0, 32)
	add_child(b)
	show_tab(_tab)


func show_tab(t: String) -> void:
	_tab = t
	UiKit.clear(_tab_row)
	for name in TABS:
		var tb := UiKit.button(name, show_tab.bind(name))
		tb.toggle_mode = true
		tb.button_pressed = name == t
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_tab_row.add_child(tb)
	UiKit.clear(_body)
	match t:
		"Sound":
			_slider("Sound effects", "sfx_volume", 0.0, 1.0, 0.05, func(v: float) -> String: return "%d%%" % roundi(v * 100.0))
			_slider("Ambience", "ambience_volume", 0.0, 1.0, 0.05, func(v: float) -> String: return "%d%%" % roundi(v * 100.0))
			_check("Mute all sound (F8)", "muted")
		"Display":
			var modes: Array = []
			for k in Settings.WINDOW_MODES:
				modes.append([k, WINDOW_LABELS[k]])
			_choice("Window", "window_mode", modes)
			var scales: Array = [[0.0, "Auto (%s)" % _x(Settings.auto_ui_scale())]]
			for s in Settings.UI_SCALES:
				if Settings.fits(s):
					scales.append([s, _x(s) + ("" if is_equal_approx(s, roundf(s)) else "  (text a little soft)")])
			_choice("Interface size", "ui_scale", scales)
			_check("V-sync", "vsync")
			var caps: Array = []
			for c in Settings.FPS_CAPS:
				caps.append([c, "No cap" if c == 0 else "%d fps" % c])
			_choice("Frame cap", "max_fps", caps)
			_check("Show key hints along the bottom", "show_hints")
		"Gameplay":
			var zmin := Content.cfg_f("camera.min_zoom", 2.0)
			var zmax := Content.cfg_f("camera.max_zoom", 5.0)
			if float(Settings.get_value("zoom")) <= 0.0:
				Settings.values["zoom"] = Content.cfg_f("camera.zoom", 3.0)
			_slider("Camera zoom", "zoom", zmin, zmax, Content.cfg_f("camera.zoom_step", 0.5), func(v: float) -> String: return _x(v), func(v: float) -> void:
				var main := get_tree().current_scene
				if main and main.has_method("set_zoom"):
					main.set_zoom(v))
			_check("Save on arriving in a town", "autosave")
			_check("Pause when the window loses focus", "pause_on_focus_loss")
	var first := _tab_row.get_child(TABS.find(t)) as Button
	first.grab_focus()


func _x(v: float) -> String:
	return ("%dx" % roundi(v)) if is_equal_approx(v, roundf(v)) else ("%sx" % str(snappedf(v, 0.01)))


func _row(text: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	_body.add_child(h)
	var l := UiKit.label(text)
	l.custom_minimum_size = Vector2(150, 0)
	h.add_child(l)
	return h


func _slider(text: String, key: String, lo: float, hi: float, step: float, fmt: Callable, after: Callable = Callable()) -> HSlider:
	var h := _row(text)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = float(Settings.get_value(key))
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.custom_minimum_size = Vector2(0, 20)
	h.add_child(s)
	var val := UiKit.label(fmt.call(s.value), UiKit.BODY, UiKit.MUTED)
	val.custom_minimum_size = Vector2(44, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(val)
	s.value_changed.connect(func(x: float):
		val.text = fmt.call(x)
		Settings.set_value(key, x)
		if after.is_valid():
			after.call(x)
		if key == "sfx_volume":
			Sfx.play("coin", -4.0))
	return s


func _check(text: String, key: String) -> CheckBox:
	var c := CheckBox.new()
	c.text = text
	c.button_pressed = bool(Settings.get_value(key))
	c.toggled.connect(func(on: bool): Settings.set_value(key, on))
	_body.add_child(c)
	return c


## A drop-down of [value, label] pairs.
func _choice(text: String, key: String, options: Array) -> OptionButton:
	var h := _row(text)
	var o := OptionButton.new()
	o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	o.add_theme_font_size_override("font_size", 14)
	var cur: Variant = Settings.get_value(key)
	for i in options.size():
		o.add_item(str(options[i][1]), i)
		if str(options[i][0]) == str(cur) or (typeof(cur) in [TYPE_FLOAT, TYPE_INT] and is_equal_approx(float(options[i][0]), float(cur))):
			o.select(i)
	o.item_selected.connect(func(i: int): Settings.set_value(key, options[i][0]))
	h.add_child(o)
	return o
