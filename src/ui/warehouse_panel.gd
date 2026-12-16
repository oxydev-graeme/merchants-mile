class_name WarehousePanel
extends VBoxContainer
## The harbour warehouse tab (and, at a port city, the bonded warehouse): rent storage by the
## day, move goods between it and your pack. Ships told to use it unload into it and load from
## it (TradingHouse._unload/_load). Out of bond, goods pay the import duty as they leave.

var town_id := ""
var customs := false  ## this tab is the customs house's bonded store


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Events.inventory_changed.connect(_rebuild_if_shown)


func show_town(tid: String) -> void:
	town_id = tid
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
	if customs:
		_customs()
		_store(true)
	else:
		add_child(UiKit.label("The harbour warehouse", 18, UiKit.GOLD))
		add_child(_wrap("Rent a bay here by the day: storage you don't have to build or guard. Ships of yours told to use it unload into it and load from it, so your caravans can bring goods to the coast and your ships carry them away."))
		_store(false)


func _customs() -> void:
	add_child(UiKit.label("The customs house", 18, UiKit.GOLD))
	add_child(_wrap("Goods landed here from the sea pay import duty: %d%% of their value (tolls on the roads go by weight; duty goes by worth). Contraband found aboard is seized. Goods landed into bond pay nothing until they leave the bonded warehouse into the town, and nothing at all if a ship takes them away again." % roundi(Content.cfg_f("sea.duty_rate", 0.1) * 100.0)))
	add_child(UiKit.label("\nInsurance", 16, UiKit.GOLD))
	add_child(_wrap("The underwriters pay %d%% of what's lost at sea. A voyage's premium is %.1f%% of the cargo's cost, plus %.1f%% for every step of danger in the waters, plus %.1f%% for every claim you've made (you've made %d). A ship's premium also covers her hull. Sail with your passage insured from any port city; insure your ships here." % [
		Content.cfg_f("sea.insurance_payout", 0.8) * 100.0, Content.cfg_f("sea.insurance_rate", 0.03) * 100.0, Content.cfg_f("sea.insurance_per_danger", 0.015) * 100.0,
		Content.cfg_f("sea.insurance_per_claim", 0.01) * 100.0, int(Ports.sea().claims)]))
	for tr in Fleet.ships():
		var cb := CheckBox.new()
		cb.text = "Insure the %s (about %d gold a voyage at the moment)" % [tr.name, Fleet.premium(tr, 2.0)]
		cb.button_pressed = bool(tr.get("insured", false))
		cb.toggled.connect(func(on: bool):
			tr.insured = on
			Events.fleet_changed.emit())
		add_child(cb)
	add_child(UiKit.label("\nThe bonded warehouse", 16, UiKit.GOLD))


func _store(bond: bool) -> void:
	if not bond and GameState.community.stores.has(town_id):
		add_child(_wrap("Public granary. Check Community in your journal for the grain reserve."))
		return
	if not Ports.has_warehouse(town_id, bond):
		var row := HBoxContainer.new()
		add_child(row)
		row.add_child(UiKit.button("Rent it (%d gold a day)" % Ports.rent(bond), func():
			var why := Ports.rent_warehouse(town_id, bond)
			if why != "":
				Events.message.emit(why)
			rebuild()))
		return
	var cap := Content.cfg_f("sea.warehouse_capacity", 400.0)
	add_child(UiKit.label("%d of %d weight used. Rent %d gold a day." % [roundi(Ports.warehouse_weight(town_id, bond)), roundi(cap), Ports.rent(bond)], 14))
	var owed := int(Ports._store_of(town_id, bond).get("owed", 0))
	if owed > 0:
		var row := HBoxContainer.new()
		add_child(row)
		row.add_child(UiKit.label("The rent is %d gold behind: the doors stay locked until it's paid." % owed, 14, UiKit.GOLD))
		row.add_child(UiKit.button("Pay", func():
			var why := Ports.pay_warehouse(town_id, bond)
			if why != "":
				Events.message.emit(why)
			rebuild()))
		return
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	add_child(grid)
	for hd in ["Good", "Stored", "You carry", ""]:
		grid.add_child(UiKit.label(hd, 13, UiKit.MUTED))
	var stored := Ports.warehouse_goods(town_id, bond)
	var goods := {}
	for g in stored:
		goods[g] = true
	for g in GameState.cargo():
		var e := Content.get_entry("goods", g)
		if e.get("tradeable", true) and not e.get("quest_item", false) and not (bond and e.get("contraband", false)):
			goods[g] = true
	for g in goods:
		grid.add_child(UiKit.item(g, str(Content.get_entry("goods", g).get("name", g))))
		grid.add_child(UiKit.label(str(int(stored.get(g, 0))), 14))
		grid.add_child(UiKit.label(str(GameState.cargo_qty(g)), 14))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var gg := str(g)
		var put := UiKit.button("Store all", func():
			Ports.store(town_id, gg, GameState.cargo_qty(gg), bond)
			rebuild())
		put.disabled = GameState.cargo_qty(gg) <= 0
		row.add_child(put)
		var take := UiKit.button("Take all", func():
			Ports.take(town_id, gg, int(Ports.warehouse_goods(town_id, bond).get(gg, 0)), bond)
			rebuild())
		take.disabled = int(stored.get(g, 0)) <= 0
		if bond and int(stored.get(g, 0)) > 0:
			take.tooltip_text = "Duty %d gold a unit as it leaves bond." % Ports.duty_due({gg: 1})
		row.add_child(take)
		grid.add_child(row)
	if stored.is_empty():
		var row2 := HBoxContainer.new()
		add_child(row2)
		row2.add_child(UiKit.button("Give it up", func():
			Ports.release_warehouse(town_id, bond)
			rebuild()))
