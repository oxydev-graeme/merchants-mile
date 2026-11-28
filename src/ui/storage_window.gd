class_name StorageWindow
extends Control
## A storage chest: move goods between your cargo and the chest. Shift = 10, Ctrl = all.
## Rows are rebuilt on every change (there are only a handful). Pauses the game.

signal closed

var tile := Vector2i.ZERO
var _status: Label
var _grid: GridContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var m := UiKit.modal(Vector2(700, 460))
	add_child(m[0])
	var v: VBoxContainer = m[1]
	v.add_child(UiKit.label("Storage chest", 22))
	_status = UiKit.label("", 15, UiKit.GOLD)
	v.add_child(_status)
	var s := ScrollContainer.new()
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(s)
	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.add_theme_constant_override("h_separation", 18)
	_grid.add_theme_constant_override("v_separation", 4)
	s.add_child(_grid)
	v.add_child(UiKit.label("Store/Take moves 1 · Shift 10 · Ctrl all · Esc or E closes. Goods in a chest are safe if you're knocked out.", 12, UiKit.MUTED))


func open(t: Vector2i) -> void:
	tile = t
	_rebuild()
	visible = true
	get_tree().paused = true
	var b := _first_button()
	if b:
		b.grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact")):
		close()
		get_viewport().set_input_as_handled()


func _qty() -> int:
	if Input.is_key_pressed(KEY_CTRL):
		return 9999
	return 10 if Input.is_key_pressed(KEY_SHIFT) else 1


func _rebuild() -> void:
	var focus_owner := get_viewport().gui_get_focus_owner()
	var focus_key := str(focus_owner.get_meta("key", "")) if focus_owner and focus_owner.has_meta("key") else ""
	UiKit.clear(_grid)
	_status.text = "Chest %s / %d  ·  Cargo %s / %d" % [_fmt(GameState.storage_weight(tile)), int(GameState.storage_capacity(tile)),
		_fmt(GameState.cargo_weight()), int(GameState.capacity())]
	var goods: Array = []
	for g in Content.ids("goods"):
		if GameState.cargo_qty(g) > 0 or int(GameState.storage_of(tile).get(g, 0)) > 0:
			goods.append(g)
	if goods.is_empty():
		_grid.add_child(UiKit.label("The chest is empty and so is your pack.", 14, UiKit.MUTED))
		return
	for h in ["Good", "You carry", "In chest", ""]:
		_grid.add_child(UiKit.label(h, 13, UiKit.MUTED))
	for g in goods:
		var good := Content.get_entry("goods", g)
		var name_box := HBoxContainer.new()
		var icon := TextureRect.new()
		icon.texture = Visuals.icon(g)
		icon.custom_minimum_size = Vector2(24, 24)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		name_box.add_child(icon)
		name_box.add_child(UiKit.label(str(good.name), 14))
		_grid.add_child(name_box)
		var carry := GameState.cargo_qty(g)
		var held := int(GameState.storage_of(tile).get(g, 0))
		_grid.add_child(UiKit.label(str(carry) if carry > 0 else "-", 14))
		_grid.add_child(UiKit.label(str(held) if held > 0 else "-", 14))
		var btns := HBoxContainer.new()
		var st := UiKit.button("Store", func(): _move(g, true))
		st.disabled = carry < 1
		st.set_meta("key", g + ":store")
		var tk := UiKit.button("Take", func(): _move(g, false))
		tk.disabled = held < 1
		tk.set_meta("key", g + ":take")
		btns.add_child(st)
		btns.add_child(tk)
		_grid.add_child(btns)
	if focus_key != "":
		for b in _buttons():
			if str(b.get_meta("key", "")) == focus_key and not b.disabled:
				b.grab_focus.call_deferred()
				return
		var f := _first_button()
		if f:
			f.grab_focus.call_deferred()


func _move(g: String, to_chest: bool) -> void:
	var n := GameState.store(tile, g, _qty()) if to_chest else GameState.take(tile, g, _qty())
	if n == 0:
		Events.message.emit("The chest is full." if to_chest else "You can't carry any more.")
	_rebuild()


func _buttons() -> Array:
	return _grid.find_children("*", "Button", true, false)


func _first_button() -> Button:
	for b in _buttons():
		if not b.disabled:
			return b
	return null


func _fmt(x: float) -> String:
	return str(int(x)) if is_equal_approx(x, roundf(x)) else "%.1f" % x
