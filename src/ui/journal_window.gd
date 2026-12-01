class_name JournalWindow
extends Control
## Active quests, news, your trading house (hired traders), your workshops, where you stand in
## each town, and a few run stats. Pauses the game while open.

signal closed

var _list: VBoxContainer
var _player_pos := Vector2.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var m := UiKit.modal(Vector2(820, 560))
	add_child(m[0])
	var v: VBoxContainer = m[1]
	v.add_child(UiKit.label("Journal", 22))
	var s := ScrollContainer.new()
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(s)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 10)
	s.add_child(_list)
	v.add_child(UiKit.label("Esc or J closes", 12, UiKit.MUTED))


func open(player_pos: Vector2 = Vector2.ZERO) -> void:
	_player_pos = player_pos
	UiKit.clear(_list)
	var qs := GameState.quests
	if qs.active.is_empty():
		_list.add_child(UiKit.label("No active quests. Check the notice board in any town (E, then Notices).", 14, UiKit.MUTED))
	for q in qs.active:
		_list.add_child(UiKit.label("%s  ·  %d gold  ·  %d hours left" % [q.title, int(q.reward_gold), int(qs.hours_left(q))], 15))
		var d := UiKit.label(qs.describe(q), 13, UiKit.MUTED)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_list.add_child(d)
	var news: Array = GameState.market_events.heard_events()
	if not news.is_empty():
		_list.add_child(UiKit.label("\nNews you've heard", 16, UiKit.GOLD))
		var here := Vector2(GameState.world.tile_of(_player_pos))
		for e in news:
			_list.add_child(TradeWindow.news_label(e, here))
	_trading_house()
	_workshops()
	_standing()
	var st := GameState.stats
	_list.add_child(UiKit.label("\nTrades %d · Net trading %+d gold · Quests done %d · Creatures slain %d · Times knocked out %d" % [
		int(st.get("trades", 0)), int(st.get("profit", 0)), int(st.get("quests_done", 0)), int(st.get("kills", 0)), int(st.get("deaths", 0))], 13, UiKit.MUTED))
	visible = true
	get_tree().paused = true


func _heading(text: String) -> void:
	_list.add_child(UiKit.label("\n" + text, 16, UiKit.GOLD))


func _trading_house() -> void:
	if GameState.traders.is_empty():
		return
	var total := 0
	for tr in GameState.traders:
		total += int(tr.profit)
	_heading("Trading house  ·  %d gold sent home so far" % total)
	for tr in GameState.traders:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var ship := Fleet.is_ship(tr)
		var title := "%s%s  ·  %s" % [tr.name, " (with a guard)" if tr.guard else "", TradingHouse.status(tr)]
		if ship:
			title = "The %s, a %s%s  ·  %s" % [tr.name, str(Fleet.def_of(tr).get("name", "")).to_lower(), ", marines aboard" if tr.guard else "", Fleet.status(tr)]
		v.add_child(UiKit.label(title, 15))
		var cargo: Array = []
		for g in tr.cargo:
			cargo.append("%d %s" % [int(tr.cargo[g]), str(Content.get_entry("goods", g).get("name", g)).to_lower()])
		var d := UiKit.label("%s\n%s %d (holding %d gold%s) · Sent home %d (%.0f a day) · Lost to %s %d · Costs %d a day%s" % [
			TradingHouse.route_text(tr), "Purse" if ship else "Stake", int(tr.stake), int(tr.capital), (", carrying " + ", ".join(cargo)) if not cargo.is_empty() else "",
			int(tr.profit), TradingHouse.profit_per_day(tr), "the sea" if ship else "robbers", int(tr.losses), TradingHouse.wage_of(tr),
			" · Insured" if ship and bool(tr.get("insured", false)) else ""], 13, UiKit.MUTED)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(d)
		if not tr.get("log", []).is_empty():
			v.add_child(UiKit.label(str(tr.log[-1]), 12, UiKit.MUTED))
		h.add_child(v)
		if ship:
			if not tr.route.is_empty() and not bool(tr.get("recall", false)):
				var rb := UiKit.button("Bring her in", func():
					Fleet.recall(tr)
					open(_player_pos))
				rb.tooltip_text = "She moors at the next port she reaches and sends her purse home. Sell or refit her at a shipyard."
				h.add_child(rb)
			_list.add_child(h)
			continue
		var label := "Dismiss (+%d)" % int(tr.capital)
		var b := UiKit.button(label, func():
			TradingHouse.dismiss(tr)
			open(_player_pos))
		b.tooltip_text = "They hand back their stake. On the road, they keep what they carry."
		h.add_child(b)
		_list.add_child(h)


func _workshops() -> void:
	var owned := Workshops.owned()
	if owned.is_empty():
		return
	_heading("Workshops")
	for o in owned:
		Workshops.update(o.def.workshop, o.ws)
		var l := UiKit.label("%s (%s): %s" % [o.def.name, o.where, Workshops.status_text(o.def.workshop, o.ws)], 13)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_list.add_child(l)


func _standing() -> void:
	var known: Array = GameState.world.towns.filter(func(t): return Standing.points(t.id) > 0.0 or Standing.debt(t.id) > 0)
	if known.is_empty():
		return
	known.sort_custom(func(a, b): return Standing.points(a.id) > Standing.points(b.id))
	_heading("Where you stand")
	for t in known:
		var owed := Standing.debt(t.id)
		_list.add_child(UiKit.label("%s, %s: %s%s" % [t.name, Prosperity.size_name(t.id), Standing.summary(t.id),
			("  ·  you owe %d%s" % [owed, " (overdue)" if Standing.is_late(t.id) else ""]) if owed > 0 else ""], 13))


func close() -> void:
	visible = false
	get_tree().paused = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("journal")):
		close()
		get_viewport().set_input_as_handled()
