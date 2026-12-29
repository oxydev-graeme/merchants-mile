class_name PauseMenu
extends Control
## The Esc menu: resume, save, load, settings, controls, new world, quit. Pauses the game.
## Pages (main / save slots / settings / controls) swap inside one panel; Esc goes back a page, then
## resumes. Anything that loses progress asks twice (the button changes to "Really ...?").
## It doesn't touch the scene itself: main.gd listens to the signals and does the work.

signal closed
signal save_requested
signal save_as_requested(slot: int)  ## save into another slot and carry on from there
signal load_requested(slot: int)
signal new_game_requested(slot: int)
signal quit_requested(save_first: bool)
signal title_requested  ## save, then back to the title screen

const CONTROLS := [
	["WASD / arrows", "Walk"],
	["Left click", "Walk there (round obstacles) / strike a creature / place when building"],
	["Hold left click", "Keep walking towards the cursor"],
	["Shift", "Sprint (uses stamina)"],
	["Space", "Strike. Land three quick hits for a stronger finish."],
	["Q", "Dodge in your movement direction or step back (25 stamina)"],
	["E", "Use the building you're at / talk to someone / use a fire, tent or chest"],
	["Mouse wheel", "Zoom in and out (on the map too; drag to pan)"],
	["T", "Hold up or put away a torch"],
	["I", "Pack (inventory)"],
	["B", "Build; X takes down"],
	["M", "Map"],
	["J", "Journal"],
	["F5 / F9", "Quick save / load"],
	["F8", "Sound on or off"],
	["Esc", "This menu, or close a window"],
]

var _panel: Control
var _page: VBoxContainer
var _status: Label
var _confirm := ""   ## id of the button waiting for a second press


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var m := UiKit.modal(Vector2(520, 0))
	add_child(m[0])
	var v: VBoxContainer = m[1]
	_panel = v.get_parent()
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
	_page.add_child(UiKit.label("Slot %d  ·  %s  ·  %s" % [SaveSystem.slot, GameClock.time_string(), _last_saved()], UiKit.BODY, UiKit.MUTED))
	_page.add_child(_gap(4))
	var first := _wide("Resume", close)
	_wide("Save game", func():
		save_requested.emit()
		_status.text = "Saved. " + _last_saved())
	_wide("Save to another slot", _show_slots.bind("save"))
	_wide("Load game", _show_slots.bind("load"))
	_wide("Settings", _show_settings)
	_wide("Controls", _show_controls)
	_wide("New world", _confirmed.bind("new", "Really start a new world? Unsaved progress here is lost", _show_new))
	_page.add_child(_gap(4))
	_wide("Save and go to title", func(): title_requested.emit())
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
	return SaveSlotsPanel.ago(int(FileAccess.get_modified_time(SaveSystem.save_path)))


var know_road := false  ## the tick box: skip the guided opening (FirstMile)


func _show_new() -> void:
	_begin("New world")
	know_road = false
	var skip := CheckBox.new()
	skip.text = "I know the road (no loan and no guide)"
	skip.toggled.connect(func(on: bool): know_road = on)
	_page.add_child(skip)
	_wide("Start journey", _new_world).grab_focus()
	_wide("Back", _show_main)


## A new world goes into the first empty slot; with every slot full, pick one to replace.
func _new_world() -> void:
	var n := SaveSystem.free_slot()
	if n > 0:
		new_game_requested.emit(n)
	else:
		_show_slots("new")


const SLOT_TITLES := {"save": "Save to which slot?", "load": "Load which game?", "new": "Every slot is full. Replace which?"}

func _show_slots(mode: String) -> void:
	_begin(str(SLOT_TITLES[mode]))
	if mode == "load":
		_page.add_child(UiKit.label("Unsaved progress here is lost.", UiKit.BODY, UiKit.MUTED))
	var sp := SaveSlotsPanel.new(mode, SaveSystem.slot)
	sp.back.connect(_show_main)
	sp.picked.connect(_slot_picked.bind(mode))
	_page.add_child(sp)


func _slot_picked(n: int, mode: String) -> void:
	if mode == "save":
		save_as_requested.emit(n)
	elif mode == "load":
		load_requested.emit(n)
	else:
		new_game_requested.emit(n)


func _gap(h: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c


func _show_settings() -> void:
	_begin("Settings")
	var sp := SettingsPanel.new()
	sp.back.connect(_show_main)
	_page.add_child(sp)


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


func _input(event: InputEvent) -> void:
	if visible and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not _panel.get_global_rect().has_point(event.position):
			get_viewport().set_input_as_handled()
			close()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		var t: String = (_page.get_child(0) as Label).text if _page.get_child_count() > 0 else ""
		if t == "Paused":
			close()
		else:
			_show_main()
		get_viewport().set_input_as_handled()
