class_name BuildWindow
extends Control
## The build menu (B): every structure in data/structures.json with its cost and what you
## carry. Picking one closes the menu and starts placement (BuildMode). Pauses the game.

signal picked(structure_id: String)
signal closed

var _list: VBoxContainer
var _status: Label
var _rows := {}
var _materials := {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var m := UiKit.modal(Vector2(760, 480))
	add_child(m[0])
	var v: VBoxContainer = m[1]
	v.add_child(UiKit.label("Build", 22))
	_status = UiKit.label("", 14, UiKit.MUTED)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_status)
	var s := ScrollContainer.new()
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(s)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 10)
	s.add_child(_list)
	v.add_child(UiKit.label("Materials come from your cargo: buy timber, stone, cloth and tools in towns. Taking a structure down returns half. Esc or B closes.", 12, UiKit.MUTED))
	# Build the controls once. Reopening only updates inventory and household state.
	for st in Content.all("structures"):
		for g in st.get("cost", {}):
			_materials[g] = true
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		var icon := TextureRect.new()
		icon.texture = Visuals.sprite(str(st.get("sprite", st.id)), st)
		icon.custom_minimum_size = Vector2(48, 48)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		h.add_child(icon)
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var title := UiKit.label("%s  /  %s" % [st.name, GameState.cost_text(st.get("cost", {}))], 15)
		col.add_child(title)
		var d := UiKit.label(str(st.get("description", "")), 13, UiKit.MUTED)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(d)
		h.add_child(col)
		var id := str(st.id)
		var b := UiKit.button("Build", func():
			close()
			picked.emit(id))
		h.add_child(b)
		_list.add_child(h)
		_rows[id] = {"button": b, "title": title, "desc": d, "icon": icon}


func open() -> void:
	var have: Array = []
	for g in _materials:
		have.append("%d %s" % [GameState.cargo_qty(g), str(Content.get_entry("goods", g).name).to_lower()])
	_status.text = "You carry " + ", ".join(have) + "."
	var first: Button = null
	for id in _rows:
		var row: Dictionary = _rows[id]
		var b: Button = row.button
		var ok := GameState.can_afford_structure(id)
		b.text = "Build" if ok else "Need materials"
		if id == "cottage":
			var st := Content.get_entry("structures", id)
			var trade := GameState.Settlement.next_trade()
			row.icon.texture = Visuals.sprite(GameState.Settlement.art(st), st)
			row.desc.text = st.description
			if trade != "":
				row.desc.text = "For the %s. " % trade + st.description
			else:
				ok = false
				b.text = "Locked" if GameState.Settlement.homes().is_empty() else "Complete"
				if b.text == "Complete":
					row.desc.text = "Every household has a home."
		row.title.add_theme_color_override("font_color", UiKit.TEXT if ok else UiKit.MUTED)
		b.disabled = not ok
		if ok and first == null:
			first = b
	visible = true
	get_tree().paused = true
	if first:
		first.grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("build")):
		close()
		get_viewport().set_input_as_handled()
