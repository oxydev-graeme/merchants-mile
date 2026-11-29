class_name TradeWindow
extends Control
## Town window with five tabs: Market (buy/sell), Notices (quests), Stable (pack animals and
## carts), Inn (rest until morning), Tavern (a drink and a rumour, see Tavern).
## Pauses the game while open. Market rows are built once per opening and updated in place,
## so keyboard focus survives a trade. Shift = 10 units, Ctrl = as many as possible.

signal closed

var town_id := ""
var _title: Label
var _sub: Label
var _status: Label
var _tabs: TabContainer
var _grid: GridContainer
var _notices: VBoxContainer
var _inn: VBoxContainer
var _stable: VBoxContainer
var _tavern: VBoxContainer
var _rumour := ""
var _rows: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var m := UiKit.modal(Vector2(900, 560))
	add_child(m[0])
	var v: VBoxContainer = m[1]
	_title = UiKit.label("", 24)
	v.add_child(_title)
	_sub = UiKit.label("", 14, UiKit.MUTED)
	v.add_child(_sub)
	_status = UiKit.label("", 15, UiKit.GOLD)
	v.add_child(_status)
	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_tabs)
	var market_scroll := _tab("Market")
	_grid = GridContainer.new()
	_grid.columns = 7
	_grid.add_theme_constant_override("h_separation", 14)
	_grid.add_theme_constant_override("v_separation", 4)
	market_scroll.add_child(_grid)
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
	var foot := HBoxContainer.new()
	v.add_child(foot)
	var hint := UiKit.label("Click Buy/Sell for 1 · Shift 10 · Ctrl max · Ctrl+Tab switches tabs · Esc closes", 12, UiKit.MUTED)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(hint)
	foot.add_child(UiKit.button("Close", close))
	Events.inventory_changed.connect(_refresh)


func _tab(title: String) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.name = title
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tabs.add_child(s)
	return s


func open(p_town_id: String) -> void:
	town_id = p_town_id
	GameState.record_prices(town_id)
	_title.text = GameState.town_name(town_id)
	var t: Dictionary = GameState.world.town_by_id[town_id]
	_sub.text = "%s · %s" % [GameState.town_type_name(town_id), str(Content.get_entry("biomes", str(t.biome)).get("name", ""))]
	_build_market()
	_build_notices()
	_build_stable()
	_build_inn()
	_rumour = ""
	_build_tavern()
	_refresh()
	visible = true
	get_tree().paused = true
	_tabs.current_tab = 0
	var first: Button = _rows.values()[0].buy if not _rows.is_empty() else null
	if first:
		first.grab_focus()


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


# --- Market --------------------------------------------------------------------

func _build_market() -> void:
	UiKit.clear(_grid)
	_rows = {}
	for h in ["Good", "Stock", "Buy", "Sell", "You have", "Best known elsewhere", ""]:
		_grid.add_child(UiKit.label(h, 13, UiKit.MUTED))
	var m: Market = GameState.markets[town_id]
	var goods: Array = m.goods()
	for g in goods:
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
		name_box.add_child(UiKit.label("%s  (wt %s)%s" % [good.name, str(int(wt)) if wt == roundf(wt) else str(wt), tag], 14))
		_grid.add_child(name_box)
		var row := {
			"stock": UiKit.label("", 14), "buy_l": UiKit.label("", 14), "sell_l": UiKit.label("", 14),
			"have": UiKit.label("", 14), "best": UiKit.label("", 13, UiKit.MUTED),
		}
		for k in ["stock", "buy_l", "sell_l", "have", "best"]:
			_grid.add_child(row[k])
		var btns := HBoxContainer.new()
		row.buy = UiKit.button("Buy", func(): GameState.buy(town_id, g, _qty()))
		row.sell = UiKit.button("Sell", func(): GameState.sell(town_id, g, _qty()))
		btns.add_child(row.buy)
		btns.add_child(row.sell)
		_grid.add_child(btns)
		_rows[g] = row


func _refresh() -> void:
	if town_id == "" or not GameState.markets.has(town_id):
		return
	var m: Market = GameState.markets[town_id]
	_status.text = "%d gold  ·  Cargo %.1f / %d" % [GameState.gold(), GameState.cargo_weight(), int(GameState.capacity())]
	for g in _rows:
		var row: Dictionary = _rows[g]
		var base := float(Content.get_entry("goods", g).base_price)
		var bp := m.buy_price(g)
		var sp := m.sell_price(g)
		row.stock.text = str(m.available(g))
		row.buy_l.text = str(bp)
		row.buy_l.add_theme_color_override("font_color", UiKit.GOOD if bp < base * 0.8 else (UiKit.BAD if bp > base * 1.3 else UiKit.TEXT))
		row.sell_l.text = str(sp)
		row.sell_l.add_theme_color_override("font_color", UiKit.GOOD if sp > base * 1.3 else (UiKit.BAD if sp < base * 0.7 else UiKit.TEXT))
		row.have.text = str(GameState.cargo_qty(g)) if GameState.cargo_qty(g) > 0 else "-"
		var best := GameState.best_known_sell(g, town_id)
		row.best.text = "%d at %s (day %d)" % [best.price, GameState.town_name(best.town_id), best.day] if not best.is_empty() else "-"
		row.buy.disabled = m.available(g) < 1 or GameState.gold() < bp
		row.sell.disabled = GameState.cargo_qty(g) < 1
	if visible:
		_build_notices()
		_build_stable()


# --- Notices (quests) ----------------------------------------------------------

func _build_notices() -> void:
	UiKit.clear(_notices)
	var qs := GameState.quests
	var turn_ins: Array = qs.active.filter(func(q): return qs.can_turn_in(q, town_id))
	if not turn_ins.is_empty():
		_notices.add_child(UiKit.label("Ready to hand in", 16, UiKit.GOLD))
		for q in turn_ins:
			_notices.add_child(_quest_row(q, "Hand in (+%d gold)" % int(q.reward_gold), func():
				qs.turn_in(q, town_id)
				_build_notices()))
	_build_news()
	_notices.add_child(UiKit.label("Notice board", 16, UiKit.GOLD))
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


static func news_label(e: Dictionary, from_tile: Vector2) -> Label:
	var me := GameState.market_events
	var t: Dictionary = GameState.world.town_by_id[e.town_id]
	var dist := int(Vector2(t.tile).distance_to(from_tile))
	var where := "here" if dist < 1 else "%d tiles away" % dist
	var left := me.days_left(e)
	var when := "ends today" if left < 1 else ("about %d more day%s" % [left, "" if left == 1 else "s"])
	var col := UiKit.GOOD if str(me.def_of(e).get("effect", "")) == "cheap" else UiKit.GOLD
	var l := UiKit.label("%s  (%s, %s)" % [me.headline(e), where, when], 14, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _quest_row(q: Dictionary, action: String, cb: Callable) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(UiKit.label("%s  ·  %d gold" % [q.title, int(q.reward_gold)], 15))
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


# --- Inn -----------------------------------------------------------------------

func _build_inn() -> void:
	UiKit.clear(_inn)
	var cost := Content.cfg_i("economy.inn_cost", 5)
	var wake := Content.cfg_i("time.wake_hour", 7)
	_inn.add_child(UiKit.label("The inn", 18, UiKit.GOLD))
	var d := UiKit.label("Sleep safely until %02d:00 and wake fully rested. Markets keep trading while you sleep." % wake, 14, UiKit.MUTED)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_inn.add_child(d)
	var b := UiKit.button("Rest until morning (%d gold)" % cost, func():
		if GameState.gold() < cost:
			Events.message.emit("You can't afford a room.")
			return
		GameState.add_gold(-cost)
		GameClock.skip_to_hour(wake)
		GameState.heal(9999)
		Events.message.emit("You wake rested. %s." % GameClock.time_string())
		GameState.record_prices(town_id)
		_refresh()
		_build_inn())
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_inn.add_child(b)
