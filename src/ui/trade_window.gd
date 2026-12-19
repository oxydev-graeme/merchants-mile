class_name TradeWindow
extends Control
## Town window with seven tabs: Market (buy/sell), Notices (quests), Stable (pack animals and
## carts), Inn (rest until morning), Tavern (a drink and a rumour, see Tavern), Workshop (a plot
## in town, Honoured only; see Workshops) and Traders (hire a trader, Trusted only; see
## TradingHouse). The header shows the town's size and where you stand there (Standing).
## Smithy (mend, buy and upgrade tools and weapons: Gear).
## Each tab belongs to a building in the town (TownNode.SERVICES): walking up to the inn and
## pressing E enters the inn. Its counter opens only the Inn tab. open() without a service shows them all
## (debug shots).
## Pauses the game while open. Market rows are built once per opening and updated in place,
## so keyboard focus survives a trade. Shift = 10 units, Ctrl = as many as possible.

signal closed

var town_id := ""
var _title: Label
var _sub: Label
var _standing: Label
var _status: Label
var _tabs: TabContainer
var _grid: GridContainer
var _market_scroll: ScrollContainer
var _search: LineEdit
var _order: OptionButton
var _filter: OptionButton
var _matches: Label
var _empty: Label
var _cells: Dictionary = {}
var _notices: VBoxContainer
var _inn: VBoxContainer
var _home: Control
var _shop: Control
var _interior: Control
var _room_floor: Control
var _guide: Control
var _conversation: TalkWindow
var _back_to_room: Button
var _stable: VBoxContainer
var _tavern: VBoxContainer
var _workshop: VBoxContainer
var _hire: VBoxContainer
var _smithy: VBoxContainer
var _harbour: HarbourPanel
var _shipyard: ShipyardPanel
var _warehouse: WarehousePanel
var _customs: WarehousePanel
var service := ""  ## the building this window was opened at ("" = every tab)
var _repay: Button
var _route: Array = []  ## the route being planned on the Traders tab: [{"town", "buy", "max"}]
var _stake := 150
var _guard := false
var _rumour := ""
var _rows: Dictionary = {}
var _hint: Label
var _hover: Array = []  ## [good, "buy"|"max"|"sell"|"all"] under the mouse or focus, for the quote line
## Market column widths. Fixed, so nothing moves under the mouse when the numbers change.
const MARKET_COLS := [["Good", 196], ["Stock", 48], ["Buy", 34], ["", 96], ["Sell", 78], ["", 96], ["You have", 100], ["Best known elsewhere", 172]]
const HINT := "Hover a button to see what it will do  ·  Shift = 10 at a time  ·  Ctrl+Tab switches tabs  ·  Esc closes"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var m := UiKit.modal(Vector2(980, 560))
	_shop = m[0]
	add_child(m[0])
	var v: VBoxContainer = m[1]
	_title = UiKit.label("", 24)
	v.add_child(_title)
	_sub = UiKit.label("", 14, UiKit.MUTED)
	v.add_child(_sub)
	_standing = UiKit.label("", 14, UiKit.MUTED)
	_standing.mouse_filter = Control.MOUSE_FILTER_STOP  # for its tooltip
	_standing.tooltip_text = Standing.explain()
	v.add_child(_standing)
	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 12)
	v.add_child(sh)
	_status = UiKit.label("", 15, UiKit.GOLD)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sh.add_child(_status)
	_repay = UiKit.button("Repay", func():
		Standing.repay(town_id)
		_refresh())
	_repay.tooltip_text = "Pay back what you owe the merchants here"
	sh.add_child(_repay)
	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_tabs)
	var market := VBoxContainer.new()
	market.name = "Market"
	_tabs.add_child(market)
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 10)
	market.add_child(tools)
	_search = LineEdit.new()
	_search.placeholder_text = "Search goods   /   Ctrl+F"
	_search.clear_button_enabled = true
	_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search.add_theme_font_override("font", _title.get_theme_font("font"))
	tools.add_child(_search)
	_filter = OptionButton.new()
	for label in ["All goods", "In my pack", "In stock", "Made here", "Wanted here", "Supply notices"]:
		_filter.add_item(label)
	tools.add_child(_filter)
	_order = OptionButton.new()
	for label in ["Market order", "Name A to Z", "Lowest buy price", "Highest sell price", "Most in stock", "Most carried", "Best known margin"]:
		_order.add_item(label)
	_order.tooltip_text = "Sort when selected. Rows keep their order as you trade. Margin uses the best remembered selling price elsewhere less the local buy price."
	tools.add_child(_order)
	_matches = UiKit.label("", 14, UiKit.GOLD)
	_matches.custom_minimum_size.x = 64
	tools.add_child(_matches)
	tools.add_child(UiKit.button("Reset", _reset_market))
	_search.text_changed.connect(func(_text): _filter_market())
	_filter.item_selected.connect(func(_idx): _filter_market())
	_order.item_selected.connect(func(_idx): _filter_market())
	_empty = UiKit.label("No matches. Change the search or reset the filters.", 14, UiKit.MUTED)
	market.add_child(_empty)
	_market_scroll = ScrollContainer.new()
	_market_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_market_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	market.add_child(_market_scroll)
	_grid = GridContainer.new()
	_grid.columns = MARKET_COLS.size()
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 4)
	_market_scroll.add_child(_grid)
	_notices = VBoxContainer.new()
	_notices.add_theme_constant_override("separation", 10)
	_notices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab("Notices").add_child(_notices)
	_stable = VBoxContainer.new()
	_stable.add_theme_constant_override("separation", 10)
	_stable.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab("Stable").add_child(_stable)
	_inn = VBoxContainer.new()
	_inn.add_theme_constant_override("separation", 10)
	_tab("Inn").add_child(_inn)
	_tavern = VBoxContainer.new()
	_tavern.add_theme_constant_override("separation", 10)
	_tavern.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab("Tavern").add_child(_tavern)
	_workshop = VBoxContainer.new()
	_workshop.add_theme_constant_override("separation", 10)
	_workshop.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab("Workshop").add_child(_workshop)
	_hire = VBoxContainer.new()
	_hire.add_theme_constant_override("separation", 8)
	_hire.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab("Traders").add_child(_hire)
	_smithy = VBoxContainer.new()
	_smithy.add_theme_constant_override("separation", 8)
	_smithy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab("Smithy").add_child(_smithy)
	_harbour = HarbourPanel.new()
	_tab("Harbour").add_child(_harbour)
	_shipyard = ShipyardPanel.new()
	_tab("Shipyard").add_child(_shipyard)
	_warehouse = WarehousePanel.new()
	_tab("Warehouse").add_child(_warehouse)
	_customs = WarehousePanel.new()
	_customs.customs = true
	_tab("Customs").add_child(_customs)
	Events.voyage_booked.connect(func(_plan): close())
	var foot := HBoxContainer.new()
	v.add_child(foot)
	_hint = UiKit.label(HINT, 13, UiKit.MUTED)
	_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint.clip_text = true
	_hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	foot.add_child(_hint)
	_back_to_room = UiKit.button("Back to room", _show_room)
	_back_to_room.hide()
	foot.add_child(_back_to_room)
	foot.add_child(UiKit.button("Close", close))
	# open() refreshes unconditionally. Never reprice a hidden market on pack changes.
	Events.inventory_changed.connect(func():
		if visible:
			_refresh())


func _tab(title: String) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.name = title
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tabs.add_child(s)
	return s


## Tab names, in order (the --open debug flag picks by these).
const TABS := ["Market", "Notices", "Stable", "Inn", "Tavern", "Workshop", "Traders", "Smithy", "Harbour", "Shipyard", "Warehouse", "Customs"]


## Open at a building: `p_service` is a tab name from TABS (TownNode.SERVICES maps buildings to
## them), or "" for every tab.
func open(p_town_id: String, p_service: String = "") -> void:
	town_id = p_town_id
	service = p_service
	GameState.record_prices(town_id)
	_title.text = GameState.town_name(town_id) + ("  ·  " + TownNode.service_title(service) if service != "" else "")
	var t: Dictionary = GameState.world.town_by_id[town_id]
	_sub.text = "%s · %s · %s" % [GameState.town_type_name(town_id), str(Content.get_entry("biomes", str(t.biome)).get("name", "")),
		Prosperity.summary(town_id)]
	_standing.text = Standing.sentence(town_id) + "  (hover for how it works)"
	_standing.tooltip_text = Standing.explain()
	_build_market()
	_build_notices()
	_build_stable()
	_build_inn()
	_rumour = ""
	_build_tavern()
	_build_workshop()
	_new_route()
	_build_hire()
	_build_smithy()
	_harbour.show_town(town_id)
	_shipyard.show_town(town_id)
	_warehouse.show_town(town_id)
	_customs.show_town(town_id)
	_refresh()
	visible = true
	get_tree().paused = true
	var lv := Ports.level(town_id)
	# Port services share the market counter even if the shore has no building lots.
	var port_counter := service == "Market" and bool(lv.get("jetty", false))
	if port_counter:
		_title.text = GameState.town_name(town_id)
	var need := {"Harbour": "jetty", "Shipyard": "shipyard", "Warehouse": "harbour", "Customs": "customs"}
	for i in TABS.size():
		var hide: bool = service != "" and TABS[i] != service
		if port_counter and need.has(TABS[i]):
			hide = false
		if need.has(TABS[i]) and not lv.get(need[TABS[i]], false):
			hide = true  # a port too small for it (or no harbour at all)
		_tabs.set_tab_hidden(i, hide)
	_tabs.current_tab = 0 if service == "" else maxi(0, TABS.find(service))
	_tabs.tabs_visible = service == "" or port_counter
	_reset_market()


## Physical doorways lead into a room. Outdoor stalls still open directly.
func visit(tid: String, tab: String) -> void:
	open(tid, tab)
	if not preload("res://src/ui/home_floor.gd").GOODS.has(tab):
		return
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(black)
	_interior = black
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	black.add_child(center)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	center.add_child(body)
	var title := UiKit.label(_title.text, 20, UiKit.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(title)
	var room := preload("res://src/ui/home_floor.gd").new()
	_room_floor = room
	room.service = tab
	room.tid = tid
	Sfx.set_room(tab.to_lower())
	room.facing = Vector2.UP
	room.interact.connect(_use_room)
	body.add_child(room.framed())
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 18)
	body.add_child(actions)
	actions.add_child(UiKit.label("Click or WASD to walk", 15, UiKit.MUTED))
	var action := "Use counter" if room.staffed else "Ring bell"
	var counter := UiKit.button("E   /   " + action, _use_room.bind("counter"))
	actions.add_child(counter)
	var leave := UiKit.button("Esc   /   Leave", close)
	actions.add_child(leave)
	room.at_door.connect(func(at_exit: bool):
		counter.text = action if at_exit else "E   /   " + action
		leave.text = "E or Esc   /   Leave" if at_exit else "Esc   /   Leave")
	_guide = preload("res://src/ui/room_panel.gd").new()
	black.add_child(_guide)
	_guide.setup(room, tid, tab)
	_guide.talk.connect(_meet)
	_guide.changed.connect(_room_changed)
	_back_to_room.show()
	_show_room()
	black.modulate = Color.BLACK
	black.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).tween_property(black, "modulate", Color.WHITE, 0.32)
	Sfx.play("creak", -13)


func _room_changed() -> void:
	_refresh()
	if service == "Tavern":
		_build_tavern()


func _meet(person: Villager) -> void:
	if not is_instance_valid(person) or _conversation:
		return
	_room_floor.walk.stop()
	_interior.process_mode = Node.PROCESS_MODE_DISABLED
	_conversation = TalkWindow.new()
	_conversation.nested = true
	add_child(_conversation)
	_conversation.closed.connect(_end_conversation)
	_conversation.open(person)


func _end_conversation() -> void:
	_conversation.queue_free()
	_conversation = null
	_interior.process_mode = Node.PROCESS_MODE_INHERIT
	_room_changed()
	_guide.overview()


func _show_room() -> void:
	_guide.overview()
	_shop.hide()
	_interior.process_mode = Node.PROCESS_MODE_INHERIT
	_interior.show()


func _use_room(station: String) -> void:
	if station == "exit":
		close()
	else:
		if not _room_floor.staffed:
			Sfx.play("counter_bell", -8)
		_room_floor.walk.stop()
		_interior.hide()
		_interior.process_mode = Node.PROCESS_MODE_DISABLED
		_shop.show()


func _exit_tree() -> void:
	if _interior or _home:
		Sfx.set_room("")


func _clear_room() -> void:
	if _interior:
		_interior.hide()
		_interior.process_mode = Node.PROCESS_MODE_DISABLED
		_back_to_room.hide()
		_interior.queue_free()
		_interior = null
		_room_floor = null
		_guide = null
		_shop.show()


func close() -> void:
	if not visible:
		return
	if _conversation:
		_conversation.close()
	if _interior:
		var shade := ColorRect.new()
		shade.color = Color.BLACK
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		get_parent().add_child(shade)
		var fade := shade.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		fade.tween_property(shade, "modulate:a", 0.0, 0.26)
		fade.tween_callback(shade.queue_free)
	Sfx.set_room("")
	_clear_room()
	visible = false
	get_tree().paused = false
	closed.emit()


func _input(event: InputEvent) -> void:
	if _home != null:
		return
	if not visible or _tabs.current_tab != 0 or not event is InputEventKey or not event.pressed:
		return
	if event.ctrl_pressed and event.keycode == KEY_F:
		_search.grab_focus()
		_search.select_all()
		get_viewport().set_input_as_handled()
	elif _search.has_focus() and event.keycode == KEY_ESCAPE:
		_search.clear()
		_search.release_focus()
		_filter_market()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if _home != null or _conversation:
		return
	if _interior and _interior.visible and event.is_action_pressed("interact"):
		_use_room(_room_floor.nearby())
		get_viewport().set_input_as_handled()
		return
	if visible and (event.is_action_pressed("ui_cancel") or (event.is_action_pressed("interact") and not _search.has_focus())):
		close()
		get_viewport().set_input_as_handled()


func _qty() -> int:
	if Input.is_key_pressed(KEY_CTRL):
		return 9999
	return 10 if Input.is_key_pressed(KEY_SHIFT) else 1


# --- Market --------------------------------------------------------------------

func _reset_market() -> void:
	_search.clear()
	_order.select(0)
	_filter.select(0)
	_filter_market()


func _filter_market(reset_scroll: bool = true) -> void:
	if _cells.is_empty():
		return
	var m: Market = GameState.markets[town_id]
	var query := _search.text.strip_edges().to_lower()
	var requested := {}
	if _filter.selected == 5:
		for q in GameState.quests.active + GameState.quests.offers_for(town_id):
			if q.template == "supply" and q.town_id == town_id:
				requested[q.data.good] = true
	var visible_goods: Array = []
	var scores := {}
	for g in _rows:
		var title := str(Content.get_entry("goods", g).name).to_lower()
		var show_row := query.is_empty() or title.contains(query)
		match _filter.selected:
			1: show_row = show_row and GameState.cargo_qty(g) > 0
			2: show_row = show_row and (m.available(g) > 0 or Standing.reserve_left(town_id, g) > 0)
			3: show_row = show_row and m.is_producer(g)
			4: show_row = show_row and m.is_consumer(g)
			5: show_row = show_row and requested.has(g)
		for cell in _cells[g]:
			cell.visible = show_row
		if not show_row:
			continue
		visible_goods.append(g)
		match _order.selected:
			1: scores[g] = title
			2: scores[g] = m.buy_price(g)
			3: scores[g] = -Perish.price(g, m.sell_price(g))
			4: scores[g] = -m.available(g)
			5: scores[g] = -GameState.cargo_qty(g)
			6:
				var best := GameState.best_known_sell(g, town_id)
				scores[g] = m.buy_price(g) - int(best.price) if not best.is_empty() else 999999
	if not reset_scroll:
		visible_goods.sort_custom(func(a, b): return _cells[a][0].get_index() < _cells[b][0].get_index())
	elif _order.selected > 0:
		visible_goods.sort_custom(func(a, b): return scores[a] < scores[b] if scores[a] != scores[b] else a < b)
	var index := MARKET_COLS.size()
	for g in visible_goods:
		for cell in _cells[g]:
			if cell.get_index() != index:
				_grid.move_child(cell, index)
			index += 1
	_matches.text = "%d / %d" % [visible_goods.size(), _rows.size()]
	_empty.visible = visible_goods.is_empty()
	_grid.visible = not _empty.visible
	if reset_scroll:
		_market_scroll.scroll_vertical = 0
		_hover = []
		_show_quote()


func _build_market() -> void:
	_cells.clear()
	UiKit.clear(_grid)
	_rows = {}
	_hover = []
	for c in MARKET_COLS.size():
		_grid.add_child(_cell(UiKit.label(MARKET_COLS[c][0], 13, UiKit.MUTED), c))
	var m: Market = GameState.markets[town_id]
	var goods: Array = m.goods()
	for g in goods:
		var start := _grid.get_child_count()
		var good := Content.get_entry("goods", g)
		var name_box := HBoxContainer.new()
		var icon := TextureRect.new()
		icon.texture = Visuals.icon(g)
		icon.custom_minimum_size = Vector2(24, 24)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		name_box.add_child(icon)
		var tag := ""
		var fx := GameState.market_events.effect_on(town_id, g)
		if fx != "":
			tag = {"dear": "  (in demand!)", "cheap": "  (glut!)", "scarce": "  (scarce)"}[fx]
		elif m.is_producer(g):
			tag = "  (made here)"
		elif m.is_consumer(g):
			tag = "  (wanted)"
		var wt := float(good.weight)
		var name_l := UiKit.label("%s  (wt %s)%s" % [good.name, str(int(wt)) if wt == roundf(wt) else str(wt), tag], 14)
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_box.add_child(_cell(name_l, -1))
		name_box.tooltip_text = name_l.text.strip_edges()
		_grid.add_child(_cell(name_box, 0))
		var row := {
			"stock": UiKit.label("", 14), "buy_l": UiKit.label("", 14), "sell_l": UiKit.label("", 14),
			"have": UiKit.label("", 14), "best": UiKit.label("", 13, UiKit.MUTED),
		}
		row.buy = _trade_button("Buy", g, "buy", func(): GameState.buy(town_id, g, _qty()))
		row.buy_max = _trade_button("Max", g, "max", func(): GameState.buy(town_id, g, 9999))
		row.sell = _trade_button("Sell", g, "sell", func(): GameState.sell(town_id, g, _qty()))
		row.sell_all = _trade_button("All", g, "all", func(): GameState.sell(town_id, g, 9999, true))
		_grid.add_child(_cell(row.stock, 1))
		_grid.add_child(_cell(row.buy_l, 2))
		_grid.add_child(_cell(_pair(row.buy, row.buy_max), 3))
		_grid.add_child(_cell(row.sell_l, 4))
		_grid.add_child(_cell(_pair(row.sell, row.sell_all), 5))
		_grid.add_child(_cell(row.have, 6))
		_grid.add_child(_cell(row.best, 7))
		_rows[g] = row
		_cells[g] = []
		for i in range(start, _grid.get_child_count()):
			_cells[g].append(_grid.get_child(i))


## Pin a market cell to its column's width (col -1: just clip). Labels clip with an ellipsis
## instead of growing, so a longer number never pushes the buttons along.
func _cell(c: Control, col: int) -> Control:
	if col >= 0:
		c.custom_minimum_size.x = MARKET_COLS[col][1]
	if c is Label:
		var l: Label = c
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return c


func _pair(a: Button, b: Button) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	h.add_child(a)
	h.add_child(b)
	return h


## A market button with a fixed label and width. What it would do shows in the footer line
## while it's hovered or focused (_show_quote), never on the button itself.
func _trade_button(text: String, g: String, kind: String, cb: Callable) -> Button:
	var b := UiKit.button(text, cb)
	b.custom_minimum_size = Vector2(46, 0)
	b.clip_text = true
	var on := func():
		_hover = [g, kind]
		_show_quote()
	var off := func():
		if _hover == [g, kind]:
			_hover = []
			_show_quote()
	b.mouse_entered.connect(on)
	b.focus_entered.connect(on)
	b.mouse_exited.connect(off)
	b.focus_exited.connect(off)
	return b


func _refresh() -> void:
	if town_id == "" or not GameState.markets.has(town_id):
		return
	var m: Market = GameState.markets[town_id]
	_status.text = "%d gold  ·  Cargo %.1f / %d" % [GameState.gold(), GameState.cargo_weight(), int(GameState.capacity())]
	var owed := Standing.debt(town_id)
	if owed > 0:
		var left := Standing.due_hour(town_id) - GameClock.total_hours
		_status.text += "  ·  You owe %d here (%s)" % [owed, "OVERDUE" if Standing.is_late(town_id) else "due in %d h" % maxi(0, int(left))]
	elif Standing.credit_left(town_id) > 0:
		_status.text += "  ·  Credit here: %d gold" % Standing.credit_left(town_id)
	_repay.visible = owed > 0
	_repay.disabled = GameState.gold() <= 0
	for g in _rows:
		var row: Dictionary = _rows[g]
		var base := float(Content.get_entry("goods", g).base_price)
		var bp := m.buy_price(g)
		var sp := m.sell_price(g)
		var held := Standing.reserve_left(town_id, g)
		row.stock.text = str(m.available(g)) + (" (+%d held)" % held if held > 0 and m.available(g) < 1 else "")
		row.buy_l.text = str(bp)
		row.buy_l.add_theme_color_override("font_color", UiKit.GOOD if bp < base * 0.8 else (UiKit.BAD if bp > base * 1.3 else UiKit.TEXT))
		row.sell_l.text = str(sp)
		if Perish.is_perishable(g) and GameState.cargo_qty(g) > 0 and Perish.value_mult(g) < 0.99:
			row.sell_l.text = "%d (yours %d)" % [sp, Perish.price(g, sp)]  # your lot has aged (Perish)
		row.sell_l.add_theme_color_override("font_color", UiKit.GOOD if sp > base * 1.3 else (UiKit.BAD if sp < base * 0.7 else UiKit.TEXT))
		var have := GameState.cargo_qty(g)
		var paid := GameState.paid_avg(g)
		row.have.text = ("%d (paid %s)" % [have, _avg_text(paid)] if paid > 0.0 else str(have)) if have > 0 else "-"
		var best := GameState.best_known_sell(g, town_id)
		if best.is_empty():
			row.best.text = "-"
			row.best.add_theme_color_override("font_color", UiKit.MUTED)
		else:
			var age := float(best.age)
			row.best.text = "%s at %s (%s)" % [GameState.price_text(int(best.price), age), GameState.town_name(best.town_id), GameState.age_text(age)]
			row.best.add_theme_color_override("font_color", GameState.age_color(age))
		var in_stock := m.available(g) >= 1 or held > 0
		row.buy.disabled = not in_stock or GameState.gold() + Standing.credit_left(town_id) < bp
		row.buy_max.disabled = row.buy.disabled or int(GameState.quote_buy(town_id, g, 9999).n) < 1
		row.sell.disabled = have < 1
		row.sell_all.disabled = row.sell.disabled or int(GameState.quote_sell(town_id, g, 9999, true).n) < 1
		for k in ["buy", "buy_max", "sell", "sell_all"]:
			var b: Button = row[k]
			b.mouse_default_cursor_shape = Control.CURSOR_ARROW if b.disabled else Control.CURSOR_POINTING_HAND
		row.best.tooltip_text = row.best.text
		row.have.tooltip_text = row.have.text
	_show_quote()
	if visible:
		_filter_market(false)
		_build_notices()
		_build_stable()
		_build_workshop()


## The footer line: what the hovered market button would do, or the general hint.
func _show_quote() -> void:
	if _hint == null:
		return
	if _hover.is_empty() or not _rows.has(_hover[0]):
		_hint.text = HINT
		_hint.add_theme_color_override("font_color", UiKit.MUTED)
		return
	_hint.text = quote_text(_hover[0], _hover[1])
	_hint.add_theme_color_override("font_color", UiKit.TEXT)


## What a market button would do, in a sentence: kind is "buy", "max", "sell" or "all".
func quote_text(g: String, kind: String) -> String:
	var m: Market = GameState.markets[town_id]
	var name := str(Content.get_entry("goods", g).get("name", g))
	var have := GameState.cargo_qty(g)
	var paid := GameState.paid_avg(g)
	match kind:
		"buy":
			if m.available(g) < 1 and Standing.reserve_left(town_id, g) < 1:
				return "%s: none left to buy here." % name
			return "Buy one %s for %d gold. Hold Shift to buy 10." % [name.to_lower(), m.buy_price(g)]
		"max":
			var qb := GameState.quote_buy(town_id, g, 9999)
			if int(qb.n) < 1:
				return "%s: you can't afford or carry any more." % name
			return "Buy as many as you can afford and carry: %d for %d gold (%s each on average; each one you buy puts the price up)." % [int(qb.n), int(qb.total), _avg_text(float(qb.total) / int(qb.n))]
		"sell":
			if have < 1:
				return "You have no %s to sell." % name.to_lower()
			return "Sell one %s for %d gold. Hold Shift to sell 10." % [name.to_lower(), Perish.price(g, m.sell_price(g))]
		"all":
			if have < 1:
				return "You have no %s to sell." % name.to_lower()
			var qs := GameState.quote_sell(town_id, g, 9999, true)
			if int(qs.n) < 1:
				return "Not selling: the first %s would fetch less than the %s gold you paid. Hold Ctrl and press Sell to sell anyway." % [name.to_lower(), _avg_text(paid)]
			var t := "Sell %d for %d gold (%s each on average; each one you sell brings the price down)." % [int(qs.n), int(qs.total), _avg_text(float(qs.total) / int(qs.n))]
			if paid > 0.0 and int(qs.n) < have:
				t += " Stops there so you don't sell below the %s you paid." % _avg_text(paid)
			return t
	return ""


## "11.7" or "12": an average price to one decimal place, dropping a trailing ".0".
func _avg_text(v: float) -> String:
	return str(roundi(v)) if absf(v - roundf(v)) < 0.05 else "%.1f" % v


# --- Notices (quests) ----------------------------------------------------------

func _build_notices() -> void:
	UiKit.clear(_notices)
	var qs := GameState.quests
	var turn_ins: Array = qs.active.filter(func(q): return qs.can_turn_in(q, town_id))
	if not turn_ins.is_empty():
		_notices.add_child(UiKit.label("Ready to hand in", 16, UiKit.GOLD))
		for q in turn_ins:
			_notices.add_child(_quest_row(q, "Hand in (+%d gold)" % qs.reward_for(q), func():
				qs.turn_in(q, town_id)
				_build_notices()))
	_build_news()
	_notices.add_child(UiKit.label("Notice board", 16, UiKit.GOLD))
	_notices.add_child(UiKit.label("Sell supplies here to fill notices automatically. Sales count toward the reward. Accept to reserve a job.", 13, UiKit.MUTED))
	var offers := qs.offers_for(town_id)
	if offers.is_empty():
		_notices.add_child(UiKit.label("Nothing posted today. New notices go up each morning.", 14, UiKit.MUTED))
	for q in offers:
		_notices.add_child(_quest_row(q, "Accept", func():
			var why := qs.accept(q)
			if why != "":
				Events.message.emit(why)
			_build_notices()))


## News from the road: every market event the player has heard of, nearest first.
func _build_news() -> void:
	var me := GameState.market_events
	var w := GameState.world
	var here := Vector2(w.town_by_id[town_id].tile)
	var news: Array = me.heard_events()
	news.sort_custom(func(a, b): return here.distance_to(Vector2(w.town_by_id[a.town_id].tile)) < here.distance_to(Vector2(w.town_by_id[b.town_id].tile)))
	_notices.add_child(UiKit.label("News from the road", 16, UiKit.GOLD))
	if news.is_empty():
		_notices.add_child(UiKit.label("No news. Word of shortages and gluts reaches towns nearby.", 14, UiKit.MUTED))
	for e in news:
		_notices.add_child(news_label(e, here))


static func news_label(e: Dictionary, from_tile: Vector2, local: bool = false) -> PanelContainer:
	var me := GameState.market_events
	var t: Dictionary = GameState.world.town_by_id[e.town_id]
	var dist := int(Vector2(t.tile).distance_to(from_tile))
	var where := "here" if dist < 1 else "%d tiles away" % dist
	var left := me.days_left(e)
	var when := "ends today" if left < 1 else ("about %d more day%s" % [left, "" if left == 1 else "s"])
	var info := me.def_of(e)
	var glut := str(info.effect) == "cheap"
	var col := UiKit.GOOD if glut else Color("#ffa071")
	var panel := PanelContainer.new()
	var style := UiKit._box(Color("#19332c") if glut else Color("#402526"), col, 0, 8)
	style.border_width_left = 4
	panel.add_theme_stylebox_override("panel", style)
	var body := VBoxContainer.new()
	panel.add_child(body)
	var header := HBoxContainer.new()
	body.add_child(header)
	var title := UiKit.label(("" if glut else "!  ") + str(info.name).to_upper(), 14, col)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	for g in e.goods:
		header.add_child(UiKit.item(g))
	var headline := UiKit.label(me.headline(e), 14)
	headline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(headline)
	body.add_child(UiKit.label(when if local else where + "    /    " + when, 12, col))
	if GameState.quests.has_event_offer(e):
		body.add_child(UiKit.label("Urgent supply notice available", 12, UiKit.GOLD))
	return panel


func _quest_row(q: Dictionary, action: String, cb: Callable) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(UiKit.label("%s  ·  %d gold" % [q.title, GameState.quests.reward_for(q)], 15))
	var limit := "%d hours" % int(q.get("duration_hours", 0)) if q.state == "offer" else "%d hours left" % int(GameState.quests.hours_left(q))
	var d := UiKit.label(GameState.quests.describe(q) + "  Time limit: " + limit + ".", 13, UiKit.MUTED)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(d)
	h.add_child(v)
	h.add_child(UiKit.button(action, cb))
	return h


# --- Stable (data/transports.json) ---------------------------------------------

func _build_stable() -> void:
	UiKit.clear(_stable)
	_stable.add_child(UiKit.label("Your transport", 16, UiKit.GOLD))
	var own := GameState.transport()
	if own.is_empty():
		_stable.add_child(UiKit.label("On foot: you can carry %d weight." % int(GameState.base_capacity()), 14, UiKit.MUTED))
	else:
		_stable.add_child(_transport_row(own, "Sell (+%d gold)" % GameState.resale_value(own.id), func():
			_stable_result(GameState.sell_transport(), "You sell your %s." % str(own.name).to_lower())))
	_stable.add_child(UiKit.label("For sale here", 16, UiKit.GOLD))
	var sold: Array = GameState.transports_sold_in(town_id)
	if sold.is_empty():
		_stable.add_child(UiKit.label("This town has no stable. Farming villages, market cities and forge towns usually do.", 14, UiKit.MUTED))
	for t in sold:
		if t.id == GameState.transport_id():
			continue
		var cost := GameState.transport_cost(t.id)
		var label := "Buy (%d gold)" % cost if own.is_empty() else "Trade in (%d gold)" % cost
		var row := _transport_row(t, label, func():
			_stable_result(GameState.buy_transport(town_id, t.id), "Your new %s is waiting outside." % str(t.name).to_lower()))
		var btn: Button = row.get_child(row.get_child_count() - 1)
		btn.disabled = GameState.gold() < cost
		_stable.add_child(row)
	var note := UiKit.label("A stable buys back at %d%% of the price. Death costs you your cargo, not your animal." % int(Content.cfg_f("transport.resale_fraction", 0.5) * 100), 12, UiKit.MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stable.add_child(note)


func _transport_row(t: Dictionary, action: String, cb: Callable) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var icon := TextureRect.new()
	icon.texture = Visuals.sprite(str(t.id), t)
	icon.custom_minimum_size = Vector2(48, 48)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	h.add_child(icon)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(UiKit.label("%s  ·  +%d cargo  ·  speed %d%% on roads, %d%% off" % [t.name, int(t.capacity),
		roundi(float(t.get("road_speed", 1.0)) * 100), roundi(float(t.get("offroad_speed", 1.0)) * 100)], 15))
	var d := UiKit.label(str(t.get("description", "")), 13, UiKit.MUTED)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(d)
	h.add_child(v)
	h.add_child(UiKit.button(action, cb))
	return h


func _stable_result(why: String, ok_text: String) -> void:
	Events.message.emit(why if why != "" else ok_text)
	_refresh()
	_build_stable()


# --- Tavern ----------------------------------------------------------------------

func _build_tavern() -> void:
	UiKit.clear(_tavern)
	var cost := Content.cfg_i("tavern.drink_cost", 3)
	_tavern.add_child(UiKit.label("The tavern", 18, UiKit.GOLD))
	var d := UiKit.label("A drink gets your breath back, and travellers talk: news from the road, or what things fetch in towns nearby. (%d more rumours today.)" % Tavern.rumours_left(), 14, UiKit.MUTED)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tavern.add_child(d)
	var b := UiKit.button("Buy a drink (%d gold)" % cost, func():
		_rumour = Tavern.drink(town_id)
		_refresh()
		_build_tavern()
		(_tavern.get_child(2) as Control).grab_focus())
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_tavern.add_child(b)
	if _rumour != "":
		var r := UiKit.label(_rumour, 14)
		r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		r.custom_minimum_size = Vector2(820, 0)
		_tavern.add_child(r)
	# Maps of the region (Fog).
	_tavern.add_child(UiKit.label("Treasure charts", 16, UiKit.GOLD))
	if GameState.Almanac.chart().is_empty():
		var chart := UiKit.button("Ask for a free chart to a ruined tower", func():
			var result := GameState.Almanac.take_chart(town_id)
			Events.message.emit(result)
			_build_tavern())
		chart.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_tavern.add_child(chart)
	else:
		_tavern.add_child(UiKit.label("Search the tower at the golden X on M for a rare or better relic.", 14))
	_tavern.add_child(UiKit.label("Maps", 16, UiKit.GOLD))
	if Fog.has_map(town_id):
		_tavern.add_child(UiKit.label("You have the map of the country round %s." % GameState.town_name(town_id), 14, UiKit.MUTED))
	else:
		var md := UiKit.label("A carter in the corner sells copies of the local map: the roads, rivers and towns for about %d tiles round, filled into your own map." % Content.cfg_i("fog.map_radius_tiles", 640), 14, UiKit.MUTED)
		md.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		md.custom_minimum_size = Vector2(820, 0)
		_tavern.add_child(md)
		var price := Fog.map_price(town_id)
		var mb := UiKit.button("Buy the map (%d gold)" % price, func():
			var why := Fog.buy_map(town_id)
			if why != "":
				Events.message.emit(why)
			_refresh()
			_build_tavern())
		mb.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		mb.disabled = GameState.gold() < price
		_tavern.add_child(mb)
	# Contraband, under the counter (Smugglers).
	var hot: Array = GameState.cargo().keys().filter(func(g): return Content.get_entry("goods", g).get("contraband", false))
	if not hot.is_empty():
		_tavern.add_child(UiKit.label("Under the counter", 16, UiKit.GOLD))
		var left := Smugglers.fence_left(town_id)
		_tavern.add_child(UiKit.label("The keeper will take %d more today, no questions asked." % left if left > 0 else "The keeper has taken all they dare today. Come back tomorrow.", 14, UiKit.MUTED))
		for g in hot:
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 12)
			var nl := UiKit.label("%s: you have %d · %d gold each" % [str(Content.get_entry("goods", g).name), GameState.cargo_qty(g), Smugglers.fence_price(town_id, g)], 14)
			nl.custom_minimum_size = Vector2(420, 0)
			h.add_child(nl)
			for pair in [["Sell", 1], ["All", 9999]]:
				var fb := UiKit.button(str(pair[0]), func():
					Smugglers.fence(town_id, g, int(pair[1]))
					_refresh()
					_build_tavern())
				fb.disabled = left <= 0
				h.add_child(fb)
			_tavern.add_child(h)


# --- Workshop (a plot in town: Workshops) ---------------------------------------

func _build_workshop() -> void:
	UiKit.clear(_workshop)
	_workshop.add_child(UiKit.label("A workshop in town", 18, UiKit.GOLD))
	var plot: Dictionary = GameState.plots.get(town_id, {})
	if plot.is_empty():
		var d := UiKit.label("Those Honoured in a town may buy a plot there and put up a forge, loom, brewery, smokehouse or apothecary. It works while you're away; collect what it makes when you pass through. (You can also build one at a camp in the wild, with B.)", 14, UiKit.MUTED)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_workshop.add_child(d)
		var price := Workshops.plot_price(town_id)
		if not Standing.is_at_least(town_id, Standing.HONOURED):
			_workshop.add_child(UiKit.label(Standing.sentence(town_id), 14))
			return
		var b := UiKit.button("Buy a plot (%d gold)" % price, func():
			var why := Workshops.buy_plot(town_id)
			Events.message.emit(why if why != "" else "The plot is yours.")
			_refresh()
			_build_workshop())
		b.disabled = GameState.gold() < price
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_workshop.add_child(b)
		return
	if str(plot.get("id", "")) == "":
		_workshop.add_child(UiKit.label("Your plot is empty. Build on it with materials from your pack:", 14, UiKit.MUTED))
		for st in Workshops.all_defs():
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 12)
			var col := VBoxContainer.new()
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var ok := GameState.can_afford_structure(str(st.id))
			col.add_child(UiKit.label("%s  ·  %s" % [st.name, GameState.cost_text(st.get("cost", {}))], 15, UiKit.TEXT if ok else UiKit.MUTED))
			col.add_child(UiKit.label(Workshops.recipe_text(st.workshop), 13, UiKit.MUTED))
			h.add_child(col)
			var id := str(st.id)
			var b := UiKit.button("Build" if ok else "Need materials", func():
				var why := Workshops.build_on_plot(town_id, id)
				Events.message.emit(why if why != "" else "Your %s is built." % str(Content.get_entry("structures", id).name).to_lower())
				_refresh()
				_build_workshop())
			b.disabled = not ok
			h.add_child(b)
			_workshop.add_child(h)
		return
	var panel := WorkshopPanel.new()
	_workshop.add_child(panel)
	panel.show_workshop(Content.get_entry("structures", str(plot.id)), plot.workshop)


# --- Traders (hire one: TradingHouse) --------------------------------------------

## A starting route: buy what this town makes, sell it in the nearest town you know.
func _new_route() -> void:
	var g := _default_good(town_id)
	_route = [{"town": town_id, "buy": g, "max": _default_max(town_id, g)}]
	var best := ""
	for t in GameState.world.towns:
		if t.id != town_id and GameState.visited.has(t.id) and (best == "" or GameState.world.town_distance_tiles(town_id, t.id) < GameState.world.town_distance_tiles(town_id, best)):
			best = t.id
	if best != "":
		_route.append({"town": best, "buy": "", "max": 0})


func _default_good(tid: String) -> String:
	var m: Market = GameState.markets[tid]
	for g in m.goods():
		if m.is_producer(g) and Content.get_entry("goods", g).get("tradeable", true):
			return g
	return ""


## A sensible top price: what you last saw it cost there, plus a margin.
func _default_max(tid: String, g: String) -> int:
	if g == "":
		return 0
	var kp: Dictionary = GameState.known_prices.get(tid, {})
	var seen := int(kp.get("buy", {}).get(g, 0))
	var base := float(Content.get_entry("goods", g).get("base_price", 1))
	return maxi(1, roundi((float(seen) if seen > 0 else base) * 1.15))


const Company := preload("res://src/economy/company.gd")


func _company_action(action: String) -> void:
	_company_page(Company.manage(town_id, action))


func _company_page(message: String = "", preview: String = "") -> void:
	UiKit.clear(_hire)
	var c := Company.ledger()
	var cfg := Company.rules()
	var header := HBoxContainer.new()
	_hire.add_child(header)
	header.add_child(UiKit.button("Back to traders", _build_hire))
	header.add_child(UiKit.label(str(c.get("name", "Start a company")), 18, UiKit.GOLD))
	if message != "":
		_hire.add_child(UiKit.label(message, 14, UiKit.GOLD))
	if c.is_empty():
		_hire.add_child(UiKit.label("Name your company, then open one workshop per town. Founding is free.", 14))
		var field := LineEdit.new()
		field.max_length = 24
		field.placeholder_text = "Company name"
		_hire.add_child(field)
		var submit := func(): _company_page(Company.found(field.text))
		field.text_submitted.connect(func(_value): submit.call())
		_hire.add_child(UiKit.button("Found company", submit))
		return
	_hire.add_child(UiKit.label("Founded day %d    /    Net including setup %dg" % [c.since, c.net], 15))
	var m: Market = GameState.markets[town_id]
	var shop: Dictionary = c.shops.get(town_id, {})
	_hire.add_child(UiKit.label("%s    /    %s" % [GameState.town_name(town_id), shop.get("type", "Open a workshop")], 17, UiKit.GOLD))
	if shop.is_empty():
		_hire.add_child(UiKit.label("Choose carefully. Each town has one permanent site. Hiring costs another %dg." % cfg.hire, 14))
	for kind in cfg.shops:
		if not shop.is_empty() and kind != shop.type:
			continue
		var r: Dictionary = cfg.shops[kind]
		var row := HBoxContainer.new()
		_hire.add_child(row)
		if shop.is_empty():
			row.add_child(UiKit.button("%s  %dg" % [kind, r.cost], _company_page.bind("", kind)))
		var margin := Company.margin(m, r, int(r.wage))
		row.add_child(UiKit.label("%s %dg  to  %s %dg    /    %dg wages    /    Margin %+dg" % [
			r.input, m.buy_price(r.input), r.output, m.sell_price(r.output), r.wage, margin], 14, UiKit.GOOD if margin > 0 else UiKit.BAD))
		if shop.is_empty() and preview == kind:
			var costs := int(r.cost) + int(cfg.hire)
			var cash := m.buy_price(r.input) + int(r.wage)
			_hire.add_child(UiKit.label("Site and hire %dg    /    Keep %dg for the first batch at today's prices." % [costs, cash], 14))
			var outlook := "No profitable batch at current prices."
			if m.available(r.input) < 1:
				outlook = "No local " + str(r.input) + " available today."
			elif margin > 0:
				outlook = "At this margin, %d batches would cover setup and hiring." % ceili(float(costs) / margin)
			_hire.add_child(UiKit.label(outlook, 14, UiKit.GOLD))
			var confirm := HBoxContainer.new()
			_hire.add_child(confirm)
			confirm.add_child(UiKit.button("Cancel", _company_page))
			var buy := UiKit.button("Buy permanent %s for %dg" % [kind, r.cost], _company_action.bind(kind))
			buy.disabled = GameState.gold() < int(r.cost)
			confirm.add_child(buy)
	if not shop.is_empty():
		if shop.worker == "":
			_hire.add_child(UiKit.button("Hire worker  %dg" % cfg.hire, _company_action.bind("Hire")))
		else:
			var staff := HBoxContainer.new()
			_hire.add_child(staff)
			staff.add_child(UiKit.button("Resume" if shop.paused else "Pause", _company_action.bind("Toggle")))
			staff.add_child(UiKit.label("%s    /    %d shifts    /    %s" % [shop.worker, shop.shifts,
				"Expert" if int(shop.shifts) >= int(cfg.expert_after) else "Apprentice"], 15))
		_hire.add_child(UiKit.label(shop.report, 14, UiKit.GOLD))
	var help := UiKit.label("Workers buy, make and sell at dawn. Keep enough gold for materials and wages per batch. They skip losses and shortages. After %d profitable shifts they can make two batches. %s takes first pick on even days, even if you pause." % [cfg.expert_after, cfg.rival], 14, UiKit.MUTED)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hire.add_child(help)
	if not c.shops.is_empty():
		_hire.add_child(UiKit.label("Lifetime results", 16, UiKit.GOLD))
	for tid in c.shops:
		var s: Dictionary = c.shops[tid]
		var state := "Vacant" if s.worker == "" else ("Paused" if s.paused else str(s.worker))
		_hire.add_child(UiKit.label("%s %s   /   %s   /   Net %dg   /   %s earned %dg" % [
			GameState.town_name(tid), s.type, state, s.net, cfg.rival, s.rival_net], 14))


func _build_hire() -> void:
	UiKit.clear(_hire)
	_hire.add_child(UiKit.label("Your trading house", 18, UiKit.GOLD))
	_hire.add_child(UiKit.button("Company  /  " + str(Company.ledger().get("name", "Found a company")), _company_page))
	var why := TradingHouse.can_hire_in(town_id)
	var intro := UiKit.label("Hire a trader to work a route for you: they buy at each stop, sell at the next, and send the profit home. %s" % (
		"Hiring costs %d gold, plus a stake for them to trade with; wages are %d gold a day (%d with a guard, who makes night robbery much less likely)." % [TradingHouse.hire_fee(), TradingHouse.wage(false), TradingHouse.wage(true)]), 14, UiKit.MUTED)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hire.add_child(intro)
	if not GameState.traders.is_empty():
		_hire.add_child(UiKit.label("%d trader%s working for you (see the journal, J)." % [GameState.traders.size(), "" if GameState.traders.size() == 1 else "s"], 14))
	if why != "":
		_hire.add_child(UiKit.label(why + " " + Standing.sentence(town_id), 14))
		return
	var towns: Array = GameState.world.towns.filter(func(t): return GameState.visited.has(t.id))
	towns.sort_custom(func(a, b): return GameState.world.town_distance_tiles(town_id, a.id) < GameState.world.town_distance_tiles(town_id, b.id))
	var goods: Array = Content.all("goods").filter(func(g): return g.get("tradeable", true) and not g.get("contraband", false))
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 12)
	_hire.add_child(grid)
	for hd in ["Stop", "Town", "Buy here", "Top price", ""]:
		grid.add_child(UiKit.label(hd, 13, UiKit.MUTED))
	for i in _route.size():
		var s: Dictionary = _route[i]
		grid.add_child(UiKit.label("%d." % (i + 1), 14))
		if i == 0:
			grid.add_child(UiKit.label(GameState.town_name(town_id) + " (here)", 14))
		else:
			var ob := OptionButton.new()
			for t in towns:
				ob.add_item(str(t.name))
				ob.set_item_metadata(ob.item_count - 1, str(t.id))
				if t.id == s.town:
					ob.select(ob.item_count - 1)
			ob.item_selected.connect(func(k: int):
				s.town = str(ob.get_item_metadata(k))
				s.buy = _default_good(s.town)
				s.max = _default_max(s.town, str(s.buy))
				_build_hire())
			grid.add_child(ob)
		var gb := OptionButton.new()
		gb.add_item("(only sell)")
		gb.set_item_metadata(0, "")
		gb.add_item("Trader's choice")
		gb.set_item_metadata(1, TradingHouse.CAPTAIN)
		if s.buy == TradingHouse.CAPTAIN:
			gb.select(1)
		gb.tooltip_text = "Trader's choice uses your last prices at the next town. Visit that market first. No suitable margin means an empty trip."
		for g in goods:
			gb.add_item(str(g.name))
			gb.set_item_metadata(gb.item_count - 1, str(g.id))
			if g.id == s.buy:
				gb.select(gb.item_count - 1)
		gb.item_selected.connect(func(k: int):
			s.buy = str(gb.get_item_metadata(k))
			s.max = 0 if s.buy == TradingHouse.CAPTAIN else _default_max(str(s.town), str(s.buy))
			_build_hire())
		grid.add_child(gb)
		var sp := SpinBox.new()
		sp.min_value = 0
		sp.max_value = 999
		sp.value = int(s.max)
		sp.editable = str(s.buy) not in ["", TradingHouse.CAPTAIN]
		sp.value_changed.connect(func(val: float):
			s.max = int(val)
			_hire_status())
		grid.add_child(sp)
		if i == 0:
			grid.add_child(Control.new())
		else:
			grid.add_child(UiKit.button("Remove", func():
				_route.remove_at(i)
				_build_hire()))
	var add_row := HBoxContainer.new()
	add_row.add_theme_constant_override("separation", 12)
	_hire.add_child(add_row)
	var add_b := UiKit.button("Add a stop", func():
		var pick := ""
		for t in towns:
			if t.id != str(_route[-1].town):
				pick = t.id
				break
		if pick != "":
			_route.append({"town": pick, "buy": _default_good(pick), "max": _default_max(pick, _default_good(pick))})
		_build_hire())
	add_b.disabled = _route.size() >= Content.cfg_i("traders.max_stops", 4) or towns.size() < 2
	add_row.add_child(add_b)
	add_row.add_child(UiKit.label("Stake:", 14))
	var stake := SpinBox.new()
	stake.min_value = Content.cfg_i("traders.min_stake", 50)
	stake.max_value = 5000
	stake.step = 50
	stake.value = _stake
	stake.value_changed.connect(func(val: float):
		_stake = int(val)
		_hire_status())
	add_row.add_child(stake)
	var guard := CheckBox.new()
	guard.text = "Hire a guard"
	guard.button_pressed = _guard
	guard.toggled.connect(func(on: bool):
		_guard = on
		_hire_status())
	add_row.add_child(guard)
	var status := UiKit.label("", 14, UiKit.GOLD)
	status.name = "HireStatus"
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hire.add_child(status)
	var hire_b := UiKit.button("Hire", func():
		var res := TradingHouse.hire(town_id, _route, _stake, _guard)
		if res != "":
			Events.message.emit(res)
		else:
			_new_route()
		_refresh()
		_build_hire())
	hire_b.name = "HireButton"
	hire_b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_hire.add_child(hire_b)
	if towns.size() < 2:
		_hire.add_child(UiKit.label("Visit more towns first: a route runs between towns you know.", 13, UiKit.MUTED))
	_hire_status()


func _hire_status() -> void:
	var status: Label = _hire.get_node_or_null("HireStatus")
	var b: Button = _hire.get_node_or_null("HireButton")
	if status == null or b == null:
		return
	var why := TradingHouse.route_problem(_route)
	var cost := TradingHouse.hire_fee() + _stake
	if why == "" and GameState.gold() < cost:
		why = "You need %d gold (%d to hire, %d stake)." % [cost, TradingHouse.hire_fee(), _stake]
	if why == "":
		var hours := 0.0
		for i in _route.size():
			hours += TradingHouse.travel_hours(str(_route[i].town), str(_route[(i + 1) % _route.size()].town))
		status.text = "A round trip takes about %d hours on the road. Hiring costs %d gold now; wages %d a day." % [ceili(hours), cost, TradingHouse.wage(_guard)]
	else:
		status.text = why
	b.disabled = why != ""


# --- Smithy (Gear) ----------------------------------------------------------------

func _build_smithy() -> void:
	UiKit.clear(_smithy)
	_smithy.add_child(UiKit.label("The smithy", 18, UiKit.GOLD))
	var d := UiKit.label("The smith mends tools and blades, sells a plain sword, and will forge steel from your iron tools and some ore. Tools wear with every stroke and break when they're spent.", 14, UiKit.MUTED)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_smithy.add_child(d)
	_smithy.add_child(UiKit.label("Mend", 16, UiKit.GOLD))
	var worn := Gear.worn()
	if worn.is_empty():
		_smithy.add_child(UiKit.label("Nothing you carry needs mending.", 14, UiKit.MUTED))
	for e in worn:
		var g := str(e.good)
		_smithy.add_child(_smith_row(g, Gear.wear_text(g), "Mend (%d gold)" % int(e.cost), GameState.gold() >= int(e.cost), func():
			_smith_result(Gear.repair(g), "The smith hands back your %s, good as new." % _good_name(g))))
	_smithy.add_child(UiKit.label("Forge", 16, UiKit.GOLD))
	var any := false
	for g in Gear.smith_stock():
		if GameState.cargo_qty(g) > 0 or Gear.best(str(Gear.def_of(g).kind)) != "":
			continue  # you already carry one of this kind
		any = true
		var price := int(Content.get_entry("goods", g).smith_price)
		_smithy.add_child(_smith_row(g, str(Content.get_entry("goods", g).get("desc", "")), "Buy (%d gold)" % price, GameState.gold() >= price, func():
			_smith_result(Gear.buy(g), "You buckle on a new %s." % _good_name(g))))
	for g in GameState.cargo().keys():
		var up := Gear.upgrade_of(str(g))
		if up.is_empty():
			continue
		any = true
		var parts: Array = ["%d gold" % int(up.get("gold", 0))]
		var goods: Dictionary = up.get("goods", {})
		for x in goods:
			parts.append("%d %s" % [int(goods[x]), _good_name(str(x))])
		var why := Gear.can_upgrade(str(g))
		var gid := str(g)
		_smithy.add_child(_smith_row(str(up.to), "Your %s, reforged in steel: %s. %s" % [_good_name(gid), " + ".join(parts), why], "Forge", why == "", func():
			var result := Gear.upgrade(gid)
			_smith_result(result, "The smith forges you a %s." % _good_name(str(up.to)))
			if result == "" and _interior:
				_room_floor.commission = str(up.to)
				_room_floor.finish_time = _room_floor.clock + 3.6
				_show_room()))
	if not any:
		_smithy.add_child(UiKit.label("Bring an iron axe, pickaxe or sword (and some iron ore) and the smith will make steel of it.", 14, UiKit.MUTED))


func _good_name(g: String) -> String:
	return str(Content.get_entry("goods", g).get("name", g)).to_lower()


func _smith_row(g: String, detail: String, action: String, ok: bool, cb: Callable) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var icon := TextureRect.new()
	icon.texture = Visuals.icon(g)
	icon.custom_minimum_size = Vector2(32, 32)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	h.add_child(icon)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(UiKit.label(str(Content.get_entry("goods", g).get("name", g)), 15))
	var dl := UiKit.label(detail, 13, UiKit.MUTED)
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(dl)
	h.add_child(col)
	var b := UiKit.button(action, cb)
	b.disabled = not ok
	h.add_child(b)
	return h


func _smith_result(why: String, ok_text: String) -> void:
	Events.message.emit(why if why != "" else ok_text)
	if why == "":
		Sfx.play("coin")
	_refresh()
	_build_smithy()


# --- Inn -----------------------------------------------------------------------

func _build_inn() -> void:
	UiKit.clear(_inn)
	var owned: bool = GameState.player.rooms.has(town_id)
	var cost := 0 if owned else Content.cfg_i("economy.inn_cost", 5)
	var wake := Content.cfg_i("time.wake_hour", 7)
	_inn.add_child(UiKit.label("The inn", 18, UiKit.GOLD))
	var d := UiKit.label("Sleep safely until %02d:00 and wake fully rested. Markets keep trading while you sleep." % wake, 14, UiKit.MUTED)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_inn.add_child(d)
	var b := UiKit.button("Rest until morning (%d gold)" % cost, func():
		if GameState.gold() < cost:
			Events.message.emit("You can't afford a room.")
			return
		GameState.add_gold(-cost, "Inn")
		GameClock.skip_to_hour(wake)
		GameState.heal(9999)
		Events.message.emit("You wake rested. %s." % GameClock.time_string())
		GameState.record_prices(town_id)
		_refresh()
		_build_inn())
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_inn.add_child(b)
	if owned:
		_inn.add_child(UiKit.button("Enter your home", enter_home))
		var room: Dictionary = GameState.player.rooms[town_id]
		_inn.add_child(UiKit.label("Your room since day %d   /   Private garden" % int(room.since), 16, UiKit.GOLD))
		var bed := preload("res://src/ui/garden_bed.gd").new()
		bed.room = room
		_inn.add_child(bed)
		if int(room.get("left", 0)) > 0:
			_inn.add_child(UiKit.button("Harvest %d %s" % [room.left, room.crop], _garden.bind("")))
		elif room.has("crop"):
			_inn.add_child(UiKit.label("%s    /    %d of %d growing days" % [str(room.crop).capitalize(), room.growth, Content.single("travel").crops[room.crop].days]))
		else:
			var buttons := HBoxContainer.new()
			_inn.add_child(buttons)
			for good in Content.single("travel").crops:
				var crop: Dictionary = Content.single("travel").crops[good]
				buttons.add_child(UiKit.button("Plant 1 %s   /   %d days" % [good, crop.days], _garden.bind(good)))
		_inn.add_child(UiKit.label("Winter pauses growth. Grain ripening in autumn and herbs ripening in spring yield two extra units.", 14, UiKit.MUTED))
	else:
		var price := int(Content.single("travel").room_cost)
		_inn.add_child(UiKit.label("Buy a permanent room in this town for free stays on every return.", 14))
		var buy := UiKit.button("Buy room (%d gold)" % price, func():
			var why := GameState.Almanac.buy_room(town_id)
			Events.message.emit(why if why != "" else "The innkeeper hands you your own key.")
			_refresh()
			_build_inn())
		buy.disabled = GameState.gold() < price
		buy.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_inn.add_child(buy)


func _garden(good: String) -> void:
	var result := GameState.Almanac.harvest(town_id) if good == "" else GameState.Almanac.plant(town_id, good)
	Events.message.emit(result)
	_refresh()
	_build_inn()
	_inn.add_child(UiKit.label(result, 14, UiKit.GOLD))


func enter_home() -> void:
	if _home != null or GameState.Home.local(town_id).is_empty():
		return
	var interior := preload("res://src/ui/home_window.gd").new()
	interior.tid = town_id
	interior.leave.connect(_leave_home)
	_shop.hide()
	_home = interior
	Sfx.set_room("home")
	add_child(interior)


func _leave_home() -> void:
	_home.process_mode = Node.PROCESS_MODE_DISABLED
	_home.queue_free()
	_home = null
	Sfx.set_room(service.to_lower() if _interior else "")
	_shop.show()
	_refresh()
	_build_inn()
