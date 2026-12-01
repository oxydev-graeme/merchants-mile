class_name ShipyardPanel
extends VBoxContainer
## The shipyard's tab of the town window: ships for sale, and your ships in port here: repair,
## rename, sell, marines, fishing, and their trading orders (a route of ports, what to buy at
## each and the top price, whether to use your warehouse there, and her purse). See Fleet.

var town_id := ""
var _drafts: Dictionary = {}  ## ship id -> route being planned
var _stakes: Dictionary = {}  ## ship id -> purse being planned


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Events.fleet_changed.connect(_rebuild_if_shown)


func show_town(tid: String) -> void:
	town_id = tid
	_drafts.clear()
	_stakes.clear()
	rebuild()


func _rebuild_if_shown() -> void:
	if is_visible_in_tree() and town_id != "":
		rebuild()


func _wrap(text: String, size: int = 14, color: Color = UiKit.MUTED) -> Label:
	var l := UiKit.label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func rebuild() -> void:
	UiKit.clear(self)
	if town_id == "":
		return
	add_child(UiKit.label("The shipyard", 18, UiKit.GOLD))
	add_child(_wrap("Buy a ship, give her a captain and a route, and she trades port to port on her own like a hired trader: far bigger, further and riskier. Crew and mooring are paid every morning from her purse, then from yours."))
	var why := Fleet.can_buy_in(town_id)
	if SeaLanes.neighbours(GameState.world, town_id).is_empty():
		why = "No sea lane leads out of these waters."
	if why != "":
		add_child(_wrap(why + ("" if Standing.is_at_least(town_id, Standing.TRUSTED) else " " + Standing.sentence(town_id)), 14, UiKit.GOLD))
	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 14)
	add_child(grid)
	for hd in ["Ship", "Price", "Hold", "Speed", "Crew a day", "", ""]:
		grid.add_child(UiKit.label(hd, 13, UiKit.MUTED))
	for d in Content.all("ships"):
		var nm := UiKit.label(str(d.name), 14)
		nm.mouse_filter = Control.MOUSE_FILTER_STOP
		nm.tooltip_text = str(d.get("description", ""))
		grid.add_child(nm)
		grid.add_child(UiKit.label(str(int(d.price)), 14))
		grid.add_child(UiKit.label(str(int(d.hold)), 14))
		grid.add_child(UiKit.label("%d tiles/h" % int(d.speed), 14))
		grid.add_child(UiKit.label(str(int(d.crew) + int(d.get("mooring", 1))), 14))
		var notes: Array = []
		if d.get("coastal_only", false):
			notes.append("coast only")
		if d.has("fish_per_day"):
			notes.append("fishes")
		if str(d.get("moor", "")) == "customs":
			notes.append("port cities only")
		grid.add_child(UiKit.label(", ".join(notes), 13, UiKit.MUTED))
		var bwhy := Fleet.buy_problem(town_id, str(d.id)) if why == "" else why
		var b := UiKit.button("Buy", func():
			var res := Fleet.buy(town_id, str(d.id))
			if res != "":
				Events.message.emit(res)
			rebuild())
		b.disabled = bwhy != ""
		b.tooltip_text = bwhy if bwhy != "" else str(d.get("description", ""))
		grid.add_child(b)
	for tr in Fleet.ships_in(town_id):
		_ship(tr)
	var away := Fleet.ships().filter(func(t): return Fleet.in_port(t) != town_id)
	if not away.is_empty():
		add_child(UiKit.label("\nElsewhere", 16, UiKit.GOLD))
		for tr in away:
			add_child(UiKit.label("The %s: %s." % [tr.name, Fleet.status(tr)], 14, UiKit.MUTED))


func _ship(tr: Dictionary) -> void:
	var d := Fleet.def_of(tr)
	add_child(UiKit.label("\nThe %s, a %s  ·  %s" % [tr.name, str(d.name).to_lower(), Fleet.status(tr)], 16, UiKit.GOLD))
	if not tr.route.is_empty():
		add_child(_wrap("Route: %s. Purse %d, sent home %d, lost %d.%s" % [TradingHouse.route_text(tr), int(tr.capital), int(tr.profit), int(tr.losses),
			("  Last: " + str(tr.log[-1])) if not tr.log.is_empty() else ""]))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	add_child(row)
	var name_e := LineEdit.new()
	name_e.text = str(tr.name)
	name_e.custom_minimum_size = Vector2(150, 0)
	row.add_child(name_e)
	row.add_child(UiKit.button("Rename", func():
		Fleet.rename(tr, name_e.text)
		rebuild()))
	var rc := Fleet.repair_cost(tr)
	var rb := UiKit.button("Repair (%d gold)" % int(rc.gold) if int(rc.points) > 0 else "Hull sound", func():
		var why := Fleet.repair(tr, town_id)
		if why != "":
			Events.message.emit(why)
		rebuild())
	rb.disabled = int(rc.points) <= 0 or not Ports.has(town_id, "shipyard")
	rb.tooltip_text = "Mends %d points of hull with %d rope and %d tar from your pack; the yard supplies the rest at a price." % [int(rc.points), int(rc.rope), int(rc.tar)] if int(rc.points) > 0 else ""
	row.add_child(rb)
	var mb := CheckBox.new()
	mb.text = "Marines (%d a day)" % Content.cfg_i("sea.marines_per_day", 6)
	mb.button_pressed = bool(tr.guard)
	mb.tooltip_text = "Soldiers aboard: pirates are far less likely to try her."
	mb.toggled.connect(func(on: bool):
		tr.guard = on
		Events.fleet_changed.emit())
	row.add_child(mb)
	if d.has("fish_per_day") and tr.route.is_empty():
		var fb := CheckBox.new()
		fb.text = "Fish while moored"
		fb.button_pressed = bool(tr.get("fishing", false))
		fb.tooltip_text = "Lands %d fish every morning: into your warehouse here if you rent one, else sold at the quay." % int(d.fish_per_day)
		fb.toggled.connect(func(on: bool): tr.fishing = on)
		row.add_child(fb)
	if not tr.route.is_empty():
		row.add_child(UiKit.button("Moor her here", func():
			Fleet.recall(tr)
			rebuild()))
	var sb := UiKit.button("Sell (%d)" % (Fleet.resale(tr) + maxi(0, int(tr.capital))), func():
		var why := Fleet.sell(tr, town_id)
		if why != "":
			Events.message.emit(why)
		rebuild())
	sb.disabled = not Ports.has(town_id, "shipyard")
	row.add_child(sb)
	_route_editor(tr)


func _ports_for(tr: Dictionary) -> Array:
	var out: Array = []
	for t in GameState.world.towns:
		var tid := str(t.id)
		if tid == town_id or not Ports.has(tid, "harbour") or not Fog.town_known(tid):
			continue
		if SeaLanes.route(town_id, tid, Fleet.coastal_only(tr)).is_empty():
			continue
		out.append(tid)
	out.sort_custom(func(a, b): return float(SeaLanes.route(town_id, a, Fleet.coastal_only(tr)).length) < float(SeaLanes.route(town_id, b, Fleet.coastal_only(tr)).length))
	return out


func _default_good(tid: String) -> String:
	var m: Market = GameState.markets[tid]
	for g in m.goods():
		if m.is_producer(g):
			return g
	return ""


func _default_max(tid: String, g: String) -> int:
	if g == "":
		return 0
	var seen := int(GameState.known_prices.get(tid, {}).get("buy", {}).get(g, 0))
	return maxi(1, roundi((float(seen) if seen > 0 else float(Content.get_entry("goods", g).get("base_price", 1))) * 1.15))


func _route_editor(tr: Dictionary) -> void:
	var id := int(tr.id)
	var ports := _ports_for(tr)
	if ports.is_empty():
		add_child(_wrap("She has nowhere to trade to from here yet: no harbour you know of within her reach%s. Visit the ports along the coast, or buy the sea chart from the harbour master." % (" (she keeps to coastal lanes)" if Fleet.coastal_only(tr) else "")))
		return
	if not _drafts.has(id):
		_drafts[id] = [{"town": town_id, "buy": TradingHouse.CAPTAIN, "max": 0, "wh": false}, {"town": ports[0], "buy": TradingHouse.CAPTAIN, "max": 0, "wh": false}]
		_stakes[id] = maxi(Content.cfg_i("sea.ship_min_stake", 200), int(tr.capital))
	var route: Array = _drafts[id]
	var goods: Array = Content.all("goods").filter(func(x): return x.get("tradeable", true) and not x.get("contraband", false) and not x.get("quest_item", false))
	add_child(UiKit.label("Orders", 14, UiKit.MUTED))
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 12)
	add_child(grid)
	for hd in ["Stop", "Port", "Buy here", "Top price", "Warehouse", ""]:
		grid.add_child(UiKit.label(hd, 13, UiKit.MUTED))
	for i in route.size():
		var s: Dictionary = route[i]
		grid.add_child(UiKit.label("%d." % (i + 1), 14))
		if i == 0:
			grid.add_child(UiKit.label(GameState.town_name(town_id) + " (here)", 14))
		else:
			var ob := OptionButton.new()
			for p in ports:
				ob.add_item(GameState.town_name(p))
				ob.set_item_metadata(ob.item_count - 1, p)
				if p == str(s.town):
					ob.select(ob.item_count - 1)
			ob.item_selected.connect(func(k: int):
				s.town = str(ob.get_item_metadata(k))
				s.buy = ""
				s.max = 0
				rebuild())
			grid.add_child(ob)
		var gb := OptionButton.new()
		gb.add_item("(only sell)")
		gb.set_item_metadata(0, "")
		gb.add_item("Captain's choice")
		gb.set_item_metadata(1, TradingHouse.CAPTAIN)
		gb.set_item_tooltip(1, "Sell everything, then fill the hold with whatever the next port is known to pay well for.")
		if str(s.buy) == TradingHouse.CAPTAIN:
			gb.select(1)
		for g in goods:
			gb.add_item(str(g.name))
			gb.set_item_metadata(gb.item_count - 1, str(g.id))
			if str(g.id) == str(s.buy):
				gb.select(gb.item_count - 1)
		gb.item_selected.connect(func(k: int):
			s.buy = str(gb.get_item_metadata(k))
			s.max = 0 if str(s.buy) == TradingHouse.CAPTAIN else _default_max(str(s.town), str(s.buy))
			rebuild())
		grid.add_child(gb)
		var sp := SpinBox.new()
		sp.min_value = 0
		sp.max_value = 999
		sp.value = int(s.max)
		sp.editable = str(s.buy) != "" and str(s.buy) != TradingHouse.CAPTAIN
		sp.value_changed.connect(func(val: float): s.max = int(val))
		grid.add_child(sp)
		var wb := CheckBox.new()
		wb.text = "use mine"
		wb.button_pressed = bool(s.get("wh", false))
		wb.tooltip_text = "If you rent a warehouse there: unload into it instead of selling, and load this stop's good from it before buying."
		wb.toggled.connect(func(on: bool): s.wh = on)
		grid.add_child(wb)
		if i == 0:
			grid.add_child(Control.new())
		else:
			grid.add_child(UiKit.button("Remove", func():
				route.remove_at(i)
				rebuild()))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	var add_b := UiKit.button("Add a port", func():
		for p in ports:
			if p != str(route[-1].town):
				route.append({"town": p, "buy": "", "max": 0, "wh": false})
				break
		rebuild())
	add_b.disabled = route.size() >= Content.cfg_i("sea.ship_max_stops", 4)
	row.add_child(add_b)
	row.add_child(UiKit.label("Purse:", 14))
	var stake := SpinBox.new()
	stake.min_value = Content.cfg_i("sea.ship_min_stake", 200)
	stake.max_value = 20000
	stake.step = 50
	stake.value = int(_stakes.get(id, 200))
	stake.value_changed.connect(func(val: float): _stakes[id] = int(val))
	row.add_child(stake)
	var problem := Fleet.route_problem(tr, route)
	var hours := 0.0
	for k in route.size():
		hours += TradingHouse.leg_hours(tr, str(route[k].town), str(route[(k + 1) % route.size()].town))
	var status := _wrap(problem if problem != "" else "A round voyage takes about %d hours. Upkeep %d gold a day." % [ceili(hours), Fleet.upkeep(tr)], 14, UiKit.GOLD)
	var go := UiKit.button("Set sail", func():
		var why := Fleet.set_route(tr, town_id, route, int(_stakes.get(id, 200)), bool(tr.guard))
		if why != "":
			Events.message.emit(why)
		else:
			_drafts.erase(id)
			Events.message.emit("The %s puts to sea: %s." % [tr.name, TradingHouse.route_text(tr)])
		rebuild())
	go.disabled = problem != ""
	row.add_child(go)
	add_child(status)
