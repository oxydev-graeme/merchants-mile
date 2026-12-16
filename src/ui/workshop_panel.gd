class_name WorkshopPanel
extends VBoxContainer
## One workshop's controls: what it makes, how far along it is, and buttons to load inputs from
## your cargo, collect the output and take the inputs back. Used by WorkshopWindow (a camp
## workshop) and the town window's Workshop tab (a plot in town). Rebuilds itself when the
## workshop or your cargo changes.

var def: Dictionary = {}
var ws: Dictionary = {}


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Events.workshop_changed.connect(_rebuild_if_shown)
	Events.inventory_changed.connect(_rebuild_if_shown)


func show_workshop(p_def: Dictionary, p_ws: Dictionary) -> void:
	def = p_def
	ws = p_ws
	rebuild()


func _rebuild_if_shown() -> void:
	if is_visible_in_tree() and not def.is_empty():
		rebuild()


func rebuild() -> void:
	UiKit.clear(self)
	if def.is_empty():
		return
	var r: Dictionary = def.get("workshop", {})
	Workshops.update(r, ws)
	add_child(UiKit.label(str(def.name), 18, UiKit.GOLD))
	var recipe := HFlowContainer.new()
	add_child(recipe)
	for g in r.inputs:
		recipe.add_child(UiKit.item(g, "%d %s" % [r.inputs[g], Content.get_entry("goods", g).name]))
	recipe.add_child(UiKit.label("  ->  ", 14, UiKit.GOLD))
	recipe.add_child(UiKit.item(r.output, "%d %s" % [r.get("qty", 1), Content.get_entry("goods", r.output).name]))
	recipe.add_child(UiKit.label("  %d h / batch" % r.get("hours", 8), 14, UiKit.MUTED))
	var st := UiKit.label(Workshops.status_text(r, ws), 14, UiKit.MUTED)
	st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(st)
	if Workshops.is_running(ws):
		var bar := UiKit.bar(UiKit.GOLD, 300.0)
		bar.value = Workshops.progress(r, ws) * 100.0
		add_child(bar)
	var have: Array = []
	for g in r.get("inputs", {}):
		have.append("%d %s" % [GameState.cargo_qty(g), str(Content.get_entry("goods", g).get("name", g)).to_lower()])
	add_child(UiKit.label("You carry " + ", ".join(have) + ".", 13, UiKit.MUTED))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	add_child(h)
	var load_b := UiKit.button("Load inputs", func():
		var n := Workshops.load_inputs(r, ws)
		Events.message.emit("You load %d batch%s." % [n, "" if n == 1 else "es"] if n > 0 else "You don't carry enough for a batch, or it's fully loaded.")
		rebuild())
	load_b.tooltip_text = "Move as many whole batches of inputs from your pack as it will hold (%d)" % int(r.get("hold", 6))
	h.add_child(load_b)
	var out_name := str(Content.get_entry("goods", str(r.output)).get("name", "")).to_lower()
	var col_b := UiKit.button("Collect %d %s" % [int(ws.output), out_name], func():
		var n := Workshops.collect(r, ws)
		Events.message.emit("You collect %d %s." % [n, out_name] if n > 0 else "Your pack is full.")
		rebuild())
	col_b.disabled = int(ws.output) <= 0
	h.add_child(col_b)
	var back_b := UiKit.button("Take inputs back", func():
		Workshops.unload(r, ws)
		rebuild())
	back_b.disabled = ws.inputs.is_empty()
	h.add_child(back_b)
	var note := UiKit.label("It works while you're away and stops when %d %s are waiting." % [int(r.get("cap", 12)), out_name], 12, UiKit.MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(note)


## The first button (for keyboard focus).
func first_button() -> Button:
	for c in get_children():
		if c is HBoxContainer:
			for b in c.get_children():
				if b is Button and not b.disabled:
					return b
	return null
