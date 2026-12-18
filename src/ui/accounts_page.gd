extends VBoxContainer
## Read-only cash book. Only the displayed page creates controls.
const PAGE := 24
var _days := 0
var _place := ""
var _good := ""
var _kind := 0
var _page := 0
var _body: VBoxContainer
var _rows: Array = []
var _total := ""


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	var filters := HBoxContainer.new()
	add_child(filters)
	var places := {}
	var goods := {}
	for entry in GameState.accounts:
		if not places.has(entry.place):
			places[entry.place] = _place_name(entry.place)
		if entry.good != "" and not goods.has(entry.good):
			goods[entry.good] = _name_of(entry.good)
	_menu(filters, ["All days", "Today", "Last 7 days", "Last 30 days"], func(i): _days = [0, 1, 7, 30][i])
	_menu(filters, ["All activity", "Money in", "Money out", "Market trades", "Market sales"], func(i): _kind = i)
	_selector(filters, "All places", places, func(id): _place = id)
	_selector(filters, "All goods", goods, func(id): _good = id)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 10)
	add_child(_body)
	_refresh()


func _place_name(id: String) -> String:
	return GameState.town_name(id) if GameState.world.town_by_id.has(id) else id


func _name_of(id: String) -> String:
	return str(Content.get_entry("goods", id).get("name", id)) if id != "" else "-"


func _selector(parent: Control, title: String, options: Dictionary, select: Callable) -> void:
	var keys := options.keys()
	keys.sort_custom(func(a, b): return options[a] < options[b])
	var names := [title]
	for id in keys:
		names.append(options[id])
	_menu(parent, names, func(i): select.call("" if i == 0 else keys[i - 1]))


func _menu(parent: Control, labels: Array, select: Callable) -> void:
	var button := OptionButton.new()
	button.fit_to_longest_item = false
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.clip_text = true
	for title in labels:
		button.add_item(title)
	button.item_selected.connect(func(i):
		select.call(i)
		_page = 0
		_refresh())
	parent.add_child(button)


func _matches(entry: Dictionary) -> bool:
	if _days > 0 and int(entry.time) < (GameClock.day() - _days) * 1440:
		return false
	if _place != "" and entry.place != _place:
		return false
	if _good != "" and entry.good != _good:
		return false
	match _kind:
		1: return entry.amount > 0
		2: return entry.amount < 0
		3: return entry.source in ["Bought", "Sold"]
		4: return entry.source == "Sold"
	return true


func _refresh() -> void:
	# The journal pauses play. Its unfiltered page can read the ledger directly.
	if _days == 0 and _kind == 0 and _place == "" and _good == "":
		_rows = GameState.accounts
	else:
		_rows = GameState.accounts.filter(_matches)
	var incoming := 0
	var outgoing := 0
	var margin := 0
	var known := 0
	for row in _rows:
		incoming += maxi(0, int(row.amount))
		outgoing += maxi(0, -int(row.amount))
		if row.margin != null:
			known += 1
			margin += int(row.margin)
	_total = "In %d     Out %d     Net cash %+d" % [incoming, outgoing, incoming - outgoing]
	if known > 0:
		_total += "     Est. margin %+d on %d priced sales" % [margin, known]
	_draw_page()


func _draw_page() -> void:
	UiKit.clear(_body)
	if _rows.is_empty():
		var msg := "Your first transaction will appear here. Older saves only kept totals." if GameState.accounts.is_empty() else "No entries match these filters."
		_body.add_child(UiKit.label(msg, 14, UiKit.MUTED))
		return
	_body.add_child(UiKit.label(_total, 15, UiKit.GOLD))
	var note := UiKit.label("Cash includes loans and withdrawals. Margin uses the pack's average purchase price, before fees. A dash means no recorded cost or no sale.", 13, UiKit.MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(note)
	var nav := HBoxContainer.new()
	_body.add_child(nav)
	var newer := UiKit.button("Newer", _turn.bind(-1))
	newer.disabled = _page == 0
	nav.add_child(newer)
	var older := UiKit.button("Older", _turn.bind(1))
	older.disabled = (_page + 1) * PAGE >= _rows.size()
	nav.add_child(older)
	nav.add_child(UiKit.label("   %d entries    /    Page %d of %d" % [_rows.size(), _page + 1, ceili(_rows.size() / float(PAGE))], 14))
	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 10)
	_body.add_child(grid)
	_row(grid, ["Day / time", "Where", "Activity", "Goods", "Qty", "Gold", "Margin"], true)
	for offset in range(_page * PAGE, mini(_rows.size(), (_page + 1) * PAGE)):
		var e: Dictionary = _rows[_rows.size() - offset - 1]
		var minutes := int(e.time)
		var stamp := "%d   %02d:%02d" % [floori(minutes / 1440.0) + 1, floori(minutes / 60.0) % 24, minutes % 60]
		_row(grid, [stamp, _place_name(e.place), e.source, _name_of(e.good), str(int(e.qty)) if e.qty else "-", "%+d" % int(e.amount), "%+d" % int(e.margin) if e.margin != null else "-"], false)


func _row(grid: GridContainer, values: Array, heading: bool) -> void:
	for i in values.size():
		var tint := UiKit.GOLD if heading else UiKit.TEXT
		if not heading and i >= 5 and values[i] != "-":
			tint = UiKit.BAD if str(values[i]).begins_with("-") else UiKit.GOOD
		var label := UiKit.label(str(values[i]), 14, tint)
		label.custom_minimum_size.x = [88, 122, 168, 125, 40, 65, 65][i]
		label.clip_text = true
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label.mouse_filter = Control.MOUSE_FILTER_PASS
		label.tooltip_text = label.text
		if i >= 4:
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		grid.add_child(label)


func _turn(delta: int) -> void:
	_page += delta
	_draw_page()

