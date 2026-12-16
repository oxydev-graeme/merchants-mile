class_name HarbourPanel
extends VBoxContainer
## The harbour master's tab of the town window: the passage timetable, sailing on your own ships,
## your animal in the stable, the sea chart and the lighthouse (Ports, Fleet). Booking a passage
## emits Events.voyage_booked; the town window closes and the voyage card takes over.

var town_id := ""
var _animal := true
var _insure := false
var _bond := false
var _quiet := false
var _dest := {}  ## ship id -> chosen destination index


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Events.inventory_changed.connect(_rebuild_if_shown)
	Events.fleet_changed.connect(_rebuild_if_shown)


func show_town(tid: String) -> void:
	town_id = tid
	_animal = true
	rebuild()


func _rebuild_if_shown() -> void:
	if is_visible_in_tree() and town_id != "":
		rebuild()


static func when_text(at: float) -> String:
	var day_now := GameClock.day()
	var day := floori(at / 24.0) + 1
	var hh := "%02d:%02d" % [int(fposmod(at, 24.0)), int(fposmod(at * 60.0, 60.0))]
	var d := "today" if day == day_now else ("tomorrow" if day == day_now + 1 else "day %d" % day)
	return "%s %s (in %d h)" % [d, hh, maxi(0, ceili(at - GameClock.total_hours))]


func _wrap(text: String, size: int = 14, color: Color = UiKit.MUTED) -> Label:
	var l := UiKit.label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func rebuild() -> void:
	UiKit.clear(self)
	if town_id == "":
		return
	var lv := Ports.level(town_id)
	add_child(UiKit.label("The harbour master", 18, UiKit.GOLD))
	add_child(_wrap("%s is %s." % [GameState.town_name(town_id), Ports.level_name(town_id)]))
	if Ports.is_closed(town_id):
		add_child(_wrap("The harbour is shut: nothing sails in or out until it opens again.", 14, UiKit.GOLD))
	if not lv.get("harbour", false):
		add_child(_wrap("Only the fishing boats put in here. Ships won't call until the town grows into a proper harbour."))
	else:
		_timetable()
		_own_ships()
	_stable()
	_chart(lv)
	if lv.get("harbour", false):
		_lighthouse()


func _timetable() -> void:
	var story := GameState.legacy
	if int(story.get("step", 0)) >= 9 and town_id in [story.gate, story.isle]:
		add_child(UiKit.label("Free Coast   /   %s to %s   /   Next cargo day %d" % [
			GameState.town_name(story.gate), GameState.town_name(story.isle), int(story.due)], 15, UiKit.GOLD))
		add_child(_wrap(story.get("ledger", "Trial crossing booked. See Legacies in J.")))
	var deps := Ports.departures(town_id)
	add_child(UiKit.label("\nPassage", 16, UiKit.GOLD))
	if deps.is_empty():
		add_child(_wrap("No ships sail from here today: these waters don't reach another harbour, or the harbours are shut." if not Ports.is_closed(town_id) else "No sailings while the harbour is shut."))
		return
	add_child(_wrap("You, your cargo and your animal go aboard; the clock runs on to the sailing and through the voyage. You're safe from creatures at sea, but not from the sea. Fares are by distance; freight is by weight."))
	var opts := HBoxContainer.new()
	opts.add_theme_constant_override("separation", 16)
	add_child(opts)
	if GameState.transport_id() != "":
		var cb := CheckBox.new()
		cb.text = "Take my %s" % str(GameState.transport().get("name", "animal")).to_lower()
		cb.button_pressed = _animal
		cb.tooltip_text = "Or leave it in the stable here for %d gold a day and collect it when you're back." % Content.cfg_i("sea.stabling_per_day", 3)
		cb.toggled.connect(func(on: bool):
			_animal = on
			rebuild())
		opts.add_child(cb)
	if Ports.has(town_id, "customs"):
		var ib := CheckBox.new()
		ib.text = "Insure my cargo"
		ib.button_pressed = _insure
		ib.tooltip_text = "The underwriters here pay %d%% of anything lost at sea." % roundi(Content.cfg_f("sea.insurance_payout", 0.8) * 100.0)
		ib.toggled.connect(func(on: bool):
			_insure = on
			rebuild())
		opts.add_child(ib)
	var bb := CheckBox.new()
	bb.text = "Land into bond at a customs port"
	bb.button_pressed = _bond
	bb.tooltip_text = "At a port city, your goods go straight into a bonded warehouse you rent there and pay no duty until they leave it."
	bb.toggled.connect(func(on: bool): _bond = on)
	opts.add_child(bb)
	var grid := GridContainer.new()
	grid.columns = 8
	grid.add_theme_constant_override("h_separation", 12)
	add_child(grid)
	for hd in ["To", "Sails", "Voyage", "Waters", "Fare", "Freight", "Animal", ""]:
		grid.add_child(UiKit.label(hd, 13, UiKit.MUTED))
	var o := {"animal": _animal, "insure": _insure, "bond": _bond}
	for dep in deps:
		var to := str(dep.to)
		var name_l := UiKit.label(GameState.town_name(to) + (" (customs)" if Ports.has(to, "customs") else ""), 14)
		grid.add_child(name_l)
		grid.add_child(UiKit.label(when_text(float(dep.depart)), 14))
		grid.add_child(UiKit.label("%d h" % ceili(float(dep.hours)), 14))
		grid.add_child(UiKit.label(Danger.name_of(roundi(Ports.lane_danger(int(dep.lane)))), 14))
		grid.add_child(UiKit.label(str(dep.fare), 14))
		grid.add_child(UiKit.label(str(dep.freight), 14))
		grid.add_child(UiKit.label(str(dep.animal) if _animal and GameState.transport_id() != "" else "-", 14))
		var cost := Ports.passage_cost(dep, o)
		var why := Ports.passage_problem(town_id, dep, o)
		var b := UiKit.button("Book (%d)" % cost, func():
			var plan := Ports.book(town_id, dep, {"animal": _animal, "insure": _insure, "bond": _bond})
			if plan.has("why"):
				Events.message.emit(str(plan.why))
				return
			Events.voyage_booked.emit(plan))
		b.disabled = why != ""
		b.tooltip_text = why if why != "" else ("Insurance %d of that." % Ports.passage_premium(int(dep.lane)) if _insure else "")
		grid.add_child(b)


func _own_ships() -> void:
	var here := Fleet.ships_in(town_id)
	if here.is_empty():
		return
	add_child(UiKit.label("\nYour ships in port", 16, UiKit.GOLD))
	add_child(_wrap("Sail on your own ship to any port she can reach: no fare, no freight, and your animal comes too. Her own trading waits until she's dropped you."))
	for tr in here:
		var dests := Fleet.destinations(tr, town_id)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		add_child(row)
		row.add_child(UiKit.label("The %s (%s):" % [tr.name, str(Fleet.def_of(tr).get("name", "")).to_lower()], 14))
		if dests.is_empty():
			row.add_child(UiKit.label("nowhere she can sail from here", 14, UiKit.MUTED))
			continue
		var ob := OptionButton.new()
		for d in dests:
			ob.add_item("%s (%d h)" % [GameState.town_name(str(d.to)), ceili(float(d.hours))])
		var pick := clampi(int(_dest.get(int(tr.id), 0)), 0, dests.size() - 1)
		ob.select(pick)
		ob.item_selected.connect(func(k: int): _dest[int(tr.id)] = k)
		row.add_child(ob)
		var qb := CheckBox.new()
		qb.text = "Land quietly at night"
		qb.button_pressed = _quiet
		qb.tooltip_text = "Run your cargo ashore on a dark beach outside a customs port: no duty, no search, unless the revenue men are waiting."
		qb.toggled.connect(func(on: bool): _quiet = on)
		row.add_child(qb)
		row.add_child(UiKit.button("Sail", func():
			var d: Dictionary = dests[clampi(int(_dest.get(int(tr.id), 0)), 0, dests.size() - 1)]
			var arrive := GameClock.total_hours + 0.5 + float(d.hours)
			var plan := Fleet.plan_own(tr, town_id, d, _quiet and GameClock.darkness_at(fposmod(arrive, 24.0)) > 0.5)
			if plan.has("why"):
				Events.message.emit(str(plan.why))
				return
			Events.voyage_booked.emit(plan)))


func _stable() -> void:
	var st := Ports.stabled_here(town_id)
	if st.is_empty():
		return
	var nm := str(Content.get_entry("transports", str(st.transport)).get("name", "animal")).to_lower()
	add_child(UiKit.label("\nThe harbour stable", 16, UiKit.GOLD))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	row.add_child(UiKit.label("Your %s is here. The stable is owed %d gold." % [nm, Ports.stabling_due(town_id)], 14))
	row.add_child(UiKit.button("Collect", func():
		var why := Ports.collect_animal(town_id)
		Events.message.emit(why if why != "" else "You collect your %s." % nm)
		rebuild()))


func _chart(lv: Dictionary) -> void:
	if not lv.get("jetty", false):
		return
	add_child(UiKit.label("\nSea charts", 16, UiKit.GOLD))
	if Ports.has_chart(town_id):
		add_child(_wrap("You have the chart of these waters: the lanes and ports round here are on your map."))
		return
	var row := HBoxContainer.new()
	add_child(row)
	row.add_child(UiKit.button("Buy the sea chart (%d gold)" % Ports.chart_price(town_id), func():
		var why := Ports.buy_chart(town_id)
		if why != "":
			Events.message.emit(why)
		rebuild()))


func _lighthouse() -> void:
	add_child(UiKit.label("\nThe lighthouse", 16, UiKit.GOLD))
	if Ports.sea().lights.has(town_id):
		add_child(_wrap("Your lighthouse burns at the end of the pier. Storms and night crossings on the lanes round here are safer, for every ship."))
		return
	var goods := Ports.lighthouse_cost()
	add_child(_wrap("A lighthouse on the harbour wall makes every lane round here safer from storms and night, for everyone's ships and yours. Only someone Honoured here may build one: %d gold, and %s from your pack." % [Content.cfg_i("sea.lighthouse_gold", 600), GameState.cost_text(goods)]))
	var row := HBoxContainer.new()
	add_child(row)
	row.add_child(UiKit.button("Build the lighthouse", func():
		var why := Ports.build_lighthouse(town_id)
		if why != "":
			Events.message.emit(why)
		rebuild()))
