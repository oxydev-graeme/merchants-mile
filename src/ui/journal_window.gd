class_name JournalWindow
extends Control
## Active quests, news, your trading house (hired traders), your workshops, where you stand in
## each town, and a few run stats. Pauses the game while open.

signal closed

const Community = preload("res://src/quests/community.gd")
const Settlement = preload("res://src/quests/settlement.gd")
var _settlement := false
var _public := false
var _accounts := false
var _ledger := false
var _town_id := ""
var _good_id := ""
var _records := false
var _scroll: ScrollContainer
var _confirm := ""
var _notice := ""
var _list: VBoxContainer
var _player_pos := Vector2.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var m := UiKit.modal(Vector2(820, 560))
	add_child(m[0])
	var v: VBoxContainer = m[1]
	var header := HBoxContainer.new()
	v.add_child(header)
	var title := UiKit.label("Journal", 22)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	header.add_child(UiKit.button("Legacies", _switch_page.bind(false)))
	header.add_child(UiKit.button("Town ledger", _show_ledger))
	header.add_child(UiKit.button("Accounts", _show_accounts))
	header.add_child(UiKit.button("Community", _show_public))
	header.add_child(UiKit.button("Quests and trading house", _switch_page.bind(true)))
	var s := ScrollContainer.new()
	_scroll = s
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(s)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 10)
	s.add_child(_list)
	v.add_child(UiKit.label("Esc or J closes", 12, UiKit.MUTED))


func _show_accounts() -> void:
	_settlement = false
	_public = false
	_accounts = true
	_confirm = ""
	_notice = ""
	_scroll.scroll_vertical = 0
	open(_player_pos)


func _switch_page(records: bool) -> void:
	_settlement = false
	_public = false
	_accounts = false
	_ledger = false
	_records = records
	_confirm = ""
	_notice = ""
	_scroll.scroll_vertical = 0
	open(_player_pos)


func open(player_pos: Vector2 = Vector2.ZERO) -> void:
	_player_pos = player_pos
	UiKit.clear(_list)
	visible = true
	get_tree().paused = true
	if _settlement:
		_settlement_page()
		return
	if _public:
		_community()
		return
	if _accounts:
		_list.add_child(preload("res://src/ui/accounts_page.gd").new())
		return
	if _ledger:
		_town_ledger()
		return
	if not _records:
		var tracking := HBoxContainer.new()
		_list.add_child(tracking)
		tracking.add_child(UiKit.label("Track", 14, UiKit.GOLD))
		var picker := OptionButton.new()
		var choices := ["coast", "atlas", "village", "off"]
		var titles := ["The Free Coast", "The Last Atlas", "A Town of Our Own", "Nothing"]
		if FirstMile.active():
			choices.push_front("mile")
			titles.push_front("The First Mile")
		for title in titles:
			picker.add_item(title)
		picker.select(choices.find(Legacies.tracking()))
		picker.item_selected.connect(func(i):
			GameState.player.tracking = choices[i]
			open(_player_pos))
		tracking.add_child(picker)
		tracking.add_child(UiKit.label("M opens the map. Press L there to find your goal.", 13, UiKit.MUTED))
		_priorities()
		_finch()
		_campaign()
		_other_stories()
		return
	var qs := GameState.quests
	if qs.active.is_empty():
		_list.add_child(UiKit.label("No active quests. Check the notice board in any town (E, then Notices).", 14, UiKit.MUTED))
	for q in qs.active:
		_list.add_child(UiKit.label("%s  ·  %d gold  ·  %d hours left" % [q.title, qs.reward_for(q), int(qs.hours_left(q))], 15))
		var d := UiKit.label(qs.describe(q), 13, UiKit.MUTED)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_list.add_child(d)
	_contacts()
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


func _show_public() -> void:
	_settlement = false
	_public = true
	_confirm = ""
	_notice = ""
	_scroll.scroll_vertical = 0
	open(_player_pos)


func _decision(id: String, label: String, action: Callable) -> void:
	if _confirm == id:
		_list.add_child(UiKit.button("Confirm permanently   /   " + label, func():
			_notice = action.call()
			_confirm = ""
			open(_player_pos)
			_scroll.scroll_vertical = 0))
		_list.add_child(UiKit.button("Cancel", _show_public))
	else:
		_list.add_child(UiKit.button(label, func():
			_confirm = id
			_notice = ""
			open(_player_pos)))


func open_settlement(pos: Vector2) -> void:
	_settlement = true
	_confirm = ""
	_notice = ""
	_scroll.scroll_vertical = 0
	open(pos)


func _market_trade(g: String, buying: bool) -> void:
	_notice = Settlement.exchange(_player_pos, g, buying)
	open(_player_pos)


func _settlement_page() -> void:
	var v := Settlement.data()
	var row := HBoxContainer.new()
	_list.add_child(row)
	var field := LineEdit.new()
	field.max_length = 24
	field.text = Settlement.title()
	field.custom_minimum_size.x = 230
	row.add_child(field)
	var rename := func():
		_notice = Settlement.rename_to(field.text)
		open(_player_pos)
	field.text_submitted.connect(func(_value): rename.call())
	row.add_child(UiKit.button("Rename", rename))
	row.add_child(UiKit.label("   %s   /   %d residents   /   %d markets" % [Settlement.stage(), Settlement.population(), int(v.days)], 15, UiKit.GOLD))
	if _notice != "":
		_line(_notice, UiKit.GOLD)
	if int(v.days) < 4:
		_line("Complete four market days to start building cottages. Follow A Town of Our Own under Legacies.")
		_line(v.get("note", ""))
		return
	var next := Settlement.next_trade()
	if next != "":
		var plan := HBoxContainer.new()
		_list.add_child(plan)
		plan.add_child(UiKit.label("Next cottage", 15, UiKit.GOLD))
		if Settlement.homes().is_empty():
			plan.add_child(UiKit.label("Founding family   /   " + next.capitalize(), 14))
		else:
			for trade in Settlement.available():
				var b := UiKit.button(str(trade).capitalize(), func():
					v.next_trade = trade
					open(_player_pos))
				b.disabled = trade == next
				plan.add_child(b)
		_line("B   /   Place a cottage for the %s within %d tiles of the flag. Bring %s. The house and street are permanent." % [next, int(Settlement.config().radius), GameState.cost_text(Content.get_entry("structures", "cottage").cost)])
	if Settlement.homes().is_empty():
		return
	_line("Each household grows after %d batches. Two homes form a village. Reach ten residents to become a prosperous town." % int(Settlement.config().growth_batches), UiKit.MUTED)
	_line("Local market   /   %d gold   /   %.1f free capacity" % [GameState.gold(), GameState.free_capacity()], UiKit.GOLD)
	var local := Settlement.nearby(_player_pos)
	if not local:
		_line("Visit the founding chest or a cottage to trade.")
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 8)
	_list.add_child(grid)
	for home in Settlement.homes():
		var recipe: Dictionary = Settlement.config().families[home.trade]
		var info := UiKit.label("%s   /   %s   /   %d batches" % [home.family, str(home.trade).capitalize(), int(home.batches)], 14)
		grid.add_child(info)
		for buying in [false, true]:
			var g := str(recipe.product if buying else recipe.raw)
			var n := int(v.stock.get(g, 0))
			var cost := Settlement.price(g, buying)
			var label := "%s %s   %dg   (%d)" % ["Buy" if buying else "Sell", Content.get_entry("goods", g).name, cost, n]
			var button := UiKit.button(label, _market_trade.bind(g, buying))
			button.disabled = not local or (n == 0 or GameState.gold() < cost if buying else GameState.cargo_qty(g) < 1 or n >= int(Settlement.config().stock_limit))
			grid.add_child(button)
		_line("%s   /   %s" % [home.family, home.status], UiKit.MUTED)
	_line("Numbers in brackets show local stock. Families use local materials first, then buy from %s when affordable. Surplus goes back to that market." % GameState.town_name(v.town), UiKit.MUTED)


const Promises := preload("res://src/quests/promises.gd")


func _promises() -> void:
	_line("People and Promises", UiKit.GOLD)
	_line("Complete an errand, then ask your friend about a promise. Deliver on time for %d extra gold if they later send emergency funds. Late delivery suspends their aid until you make amends." % int(Promises.cfg().relief_bonus))
	for p in GameState.contacts.values():
		_line("%s in %s   /   %s   /   Favours %d" % [Errands.person_name(p.town, int(p.index)), GameState.town_name(p.town), Promises.bond(p), int(p.count)])
		_line(Promises.reminder(p), UiKit.GOLD if Promises.status(p) in ["open", "late"] else UiKit.MUTED)


func _personal_stories() -> void:
	const Stories = preload("res://src/quests/stories.gd")
	_line("Personal stories", UiKit.GOLD)
	_line("Talk to a friend and choose Personal. Each story belongs to the first person you ask about it. Pick a different friend for each.", UiKit.MUTED)
	for id in Stories.definitions():
		var d: Dictionary = Stories.definitions()[id]
		var s: Dictionary = Stories.records().get(id, {})
		if s.is_empty():
			var who := "an established cloth merchant" if id == "loom" else "a friend"
			if d.get("trusted", false):
				who = "a friend whose promise you kept or repaired"
			_line("%s   /   Bring %s to %s." % [d.title, Stories.delivery(id), who])
		else:
			var name := Errands.person_name(s.town, int(s.index))
			var outcome := "   /   " + str(d.options[s.choice].label) if s.has("choice") else ""
			_line("%s   /   %s in %s%s" % [d.title, name, GameState.town_name(s.town), outcome])
			_line(Stories.hint(id), UiKit.MUTED)


func _community() -> void:
	var c := GameState.community
	var cfg := Community.cfg()
	var here := GameState.current_town_id
	if _notice != "":
		_line(_notice, UiKit.GOLD)
	if not Settlement.data().is_empty():
		_list.add_child(UiKit.button("Manage " + Settlement.title(), open_settlement.bind(_player_pos)))
	_promises()
	_personal_stories()
	_line("Friends and neighbours", UiKit.GOLD)
	_line("Help someone %d times and visit their town to fund a cloth stall. Friends can send medicine or gold in a later crisis. Established merchants can spare %d extra gold." % [int(cfg.favours), int(cfg.merchant_bonus)])
	for key in GameState.contacts:
		var p: Dictionary = GameState.contacts[key]
		var name := Errands.person_name(p.town, int(p.index))
		if Community.can_help(p):
			var help := "healing" if Community.needs_medicine() else "%d gold" % Community.relief_amount(p)
			_list.add_child(UiKit.button("Accept " + help + " from " + name + " (once)", func():
				_notice = Community.aid(p)
				open(_player_pos)))
		if p.has("shop"):
			_line("%s in %s   /   %s   /   %d cloth sold" % [name, GameState.town_name(p.town), "Established merchant" if Community.established(p) else "New stall", int(p.sales)])
		elif int(p.count) >= int(cfg.favours):
			_line("%s in %s needs %d gold. The stall turns local wool into cloth each dawn. You receive no rent." % [name, GameState.town_name(p.town), int(cfg.shop_cost)])
			if p.town == here:
				_decision("shop" + key, "Fund the stall for " + name, Community.sponsor.bind(p))
	_heading("Independent routes")
	_line("After %d trips a road trader can take ownership. You give up their capital, cargo and future income. They pay their own costs." % int(cfg.trips))
	for tr in GameState.traders:
		if Fleet.is_ship(tr):
			continue
		_line("%s   /   %d trips   /   %d gold   /   %s" % [tr.name, int(tr.trips), int(tr.capital), TradingHouse.route_text(tr)])
		var cargo: Array = []
		for g in tr.cargo:
			cargo.append("%d %s" % [int(tr.cargo[g]), Content.get_entry("goods", g).get("name", g)])
		if not cargo.is_empty():
			_line("Cargo included   /   " + ", ".join(cargo), UiKit.MUTED)
		if int(tr.trips) >= int(cfg.trips):
			_decision("route%d" % int(tr.id), "Give the business to " + str(tr.name), Community.release.bind(tr))
	for tr in c.routes:
		_line("Day %d   /   %s took over %s   /   %d trips since" % [int(tr.released), tr.name, TradingHouse.route_text(tr), int(tr.trips) - int(tr.baseline)])
	_heading("Public works")
	_line("Give up an empty, paid-up harbour warehouse forever. The town saves surplus grain and releases it in shortages.")
	if here != "" and Ports.has_warehouse(here):
		_decision("store" + here, "Donate the warehouse at " + GameState.town_name(here), Community.dedicate.bind(here))
	for tid in c.stores:
		var store: Dictionary = c.stores[tid]
		_line("Day %d   /   %s granary   /   %d stored, %d distributed" % [int(store.day), GameState.town_name(tid), int(store.grain), int(store.served)])
	if c.has("station"):
		_line("Day %d   /   Waystation serving %s. Road traders face less danger at night." % [int(c.station.day), GameState.town_name(c.station.town)])
	else:
		_line("After four markets, stand by the empty founding chest. Give up its storage and the right to dismantle the chest, nearest tent and fire. Night robbery risk falls by half on routes serving the neighbouring town.")
		if int(GameState.player.get("village", {}).get("days", 0)) >= 4:
			_decision("station", "Open the camp to travellers", Community.station.bind(_player_pos))
	if c.has("rival"):
		var r: Dictionary = c.rival
		_line("Day %d   /   A rival used your atlas to carry %s from %s to %s." % [int(r.day), r.good, GameState.town_name(r.from), GameState.town_name(r.to)])


## Copper Finch's ledger: what you owe and buttons to pay it from anywhere.
func _finch() -> void:
	var d := FirstMile.debt()
	if d.is_empty():
		return
	_heading("Copper Finch's ledger")
	if _debt_note != "":
		_line(_debt_note, UiKit.GOLD)
		_debt_note = ""
	if FirstMile.owed() == 0:
		_line("Settled on day %d%s." % [int(d.cleared), ", late" if bool(d.late) else ", on time"], UiKit.MUTED)
		return
	var loan := FirstMile.cfg("loan")
	_line("Lent %d   /   Paid %d   /   Still owed %d   /   Due by the end of day %d" % [int(loan.lent), int(d.paid), FirstMile.owed(), int(d.due)], UiKit.BAD if bool(d.late) else Color.WHITE)
	_line("Late payment adds %d gold a day until the total reaches %d. Finch also takes one local job a week until you pay." % [int(loan.late_fee_per_day), int(loan.cap)], UiKit.MUTED)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_list.add_child(row)
	var icon := TextureRect.new()
	icon.texture = Visuals.item("debt_ledger")
	icon.custom_minimum_size = Vector2(32, 32)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	row.add_child(icon)
	var most := mini(FirstMile.owed(), GameState.gold())
	for n in [10, 50, most]:
		if n > 0 and (n < most or n == most) and not (n == most and row.has_meta("all")):
			if n == most:
				row.set_meta("all", true)
			row.add_child(UiKit.button("Pay all %d" % n if n == FirstMile.owed() else "Pay %d" % n, func():
				_debt_note = FirstMile.pay(n)
				open(_player_pos)))


var _debt_note := ""


func _priorities() -> void:
	var first := {}
	for p in GameState.contacts.values():
		if Promises.status(p) == "open" and (first.is_empty() or int(p.promise.due) < int(first.promise.due)):
			first = p
	if not first.is_empty():
		_line("Promise   /   %s in %s   /   %s" % [Errands.person_name(first.town, int(first.index)), GameState.town_name(first.town), Promises.reminder(first)], UiKit.GOLD)
	var qs := GameState.quests
	var next: Dictionary = {}
	for q in qs.active:
		if next.is_empty() or qs.hours_left(q) < qs.hours_left(next):
			next = q
	if not next.is_empty():
		var left := maxi(0, ceili(qs.hours_left(next) * 60))
		_line("Due first   /   %s   /   %dh %02dm left   /   %d gold" % [
			next.title, floori(left / 60.0), left % 60, qs.reward_for(next)], UiKit.GOLD)
		_line(qs.describe(next))
	var goal := Legacies.objective(_player_pos)
	if not goal.is_empty():
		_line("Next step   /   " + str(goal.text).trim_prefix("J   /   ").trim_prefix("Legacies   /   ").replace("\n", "   /   "), UiKit.GOLD)
	if Legacies.tracking() == "coast":
		var step := int(GameState.legacy.get("step", 0))
		if step < 10:
			var chapter := "Open a smokehouse or a grain depot" if step <= 3 else ("Complete the first mainland exchange" if step <= 5 else "Send the first island shipment")
			_line("This chapter   /   " + chapter + ". The Free Coast needs a route that can run without you.", UiKit.MUTED)
		else:
			var later: Array = []
			if not GameState.player.get("atlas", {}).has("ending"):
				later.append("finish the atlas")
			if int(GameState.player.get("village", {}).get("days", 0)) < 4:
				later.append("establish an independent settlement")
			if not later.is_empty():
				_line("After the crossing   /   " + " or ".join(later) + ". Choose a story above to follow it.", UiKit.MUTED)
	if not GameState.contacts.is_empty():
		if GameState.contacts.values().any(Community.can_help):
			_line("A friend has offered emergency help. Open Community.", UiKit.GOLD)
		else:
			_line("Quests lists your friends. Community shows their businesses and offers of help.", UiKit.MUTED)


func _contacts() -> void:
	var people := GameState.contacts.values()
	if people.is_empty():
		return
	people.sort_custom(func(a, b): return a.day > b.day)
	_line("People you know", UiKit.GOLD)
	_line("Visit friends for personal stories, market news or another errand. See Community for progress.", UiKit.MUTED)
	for person in people:
		_line("%s in %s   /   Favours %d   /   Day %d" % [
			Errands.person_name(person.town, int(person.index)), GameState.town_name(person.town), int(person.count), int(person.day)])
		_line(str(person.detail), UiKit.MUTED)


func _show_ledger() -> void:
	_settlement = false
	_public = false
	_accounts = false
	_ledger = true
	_confirm = ""
	_notice = ""
	_scroll.scroll_vertical = 0
	open(_player_pos)


func _town_ledger() -> void:
	var towns := GameState.world.towns.filter(func(t): return Fog.town_known(t.id))
	towns.sort_custom(func(a, b): return str(a.name) < str(b.name))
	if towns.is_empty():
		_line("Discover a town to start your ledger.")
		return
	var ids := towns.map(func(t): return str(t.id))
	if not ids.has(_town_id):
		_town_id = GameState.current_town_id if ids.has(GameState.current_town_id) else ids[0]
	var filters := HBoxContainer.new()
	_list.add_child(filters)
	var picker := OptionButton.new()
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for t in towns:
		picker.add_item(str(t.name) + ("  (here)" if t.id == GameState.current_town_id else ""))
	picker.select(ids.find(_town_id))
	picker.item_selected.connect(func(i: int):
		_town_id = ids[i]
		_good_id = ""
		_show_ledger())
	filters.add_child(picker)
	var goods := OptionButton.new()
	goods.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	goods.add_item("Compare a good across towns")
	var keys: Array = [""]
	for g in Content.ids("goods"):
		if GameState.known_prices.values().any(func(k): return k.buy.has(g)):
			keys.append(g)
			goods.add_item(str(Content.get_entry("goods", g).name))
	goods.select(maxi(0, keys.find(_good_id)))
	goods.item_selected.connect(func(i: int):
		_good_id = keys[i]
		_show_ledger())
	filters.add_child(goods)
	if _good_id != "" and keys.has(_good_id):
		_heading(str(Content.get_entry("goods", _good_id).name) + "   /   Last known prices")
		var prices := _price_grid("Town")
		var sorted_ids := ids.duplicate()
		sorted_ids.sort_custom(func(a, b): return int(GameState.known_prices.get(a, {}).get("sell", {}).get(_good_id, 0)) > int(GameState.known_prices.get(b, {}).get("sell", {}).get(_good_id, 0)))
		for tid in sorted_ids:
			_price_row(prices, tid, _good_id, GameState.town_name(tid))
		return
	var tid := _town_id
	_heading("%s   /   %s   /   %d reputation" % [GameState.town_name(tid), GameState.town_type_name(tid), floori(Standing.points(tid))])
	_line(Standing.sentence(tid) + "   Credit left: %d   Debt: %d" % [Standing.credit_left(tid), Standing.debt(tid)])
	if GameState.visited.has(tid):
		var tt := Content.get_entry("town_types", GameState.world.town_by_id[tid].type)
		for k in ["produces", "consumes"]:
			var flow := HFlowContainer.new()
			_list.add_child(flow)
			flow.add_child(UiKit.label("Produces  " if k == "produces" else "Needs  ", 14, UiKit.GOLD))
			for g in tt.get(k, {}):
				flow.add_child(UiKit.item(g, str(Content.get_entry("goods", g).name)))
		for q in GameState.quests.active:
			if q.town_id == tid:
				_line("Accepted   /   %s   /   %d gold remaining   /   %d hours left" % [q.title, GameState.quests.reward_for(q), int(GameState.quests.hours_left(q))], UiKit.GOLD)
		var board: Dictionary = GameState.quests.offers.get(tid, {})
		if int(board.get("day", -1)) == GameClock.day():
			for q in board.list:
				_line("Notice   /   %s   /   %d gold remaining   /   %s" % [q.title, GameState.quests.reward_for(q), GameState.quests.describe(q)], UiKit.GOLD)
		for q in GameState.quests._event_offers.values():
			if q.town_id == tid and float(q.event_end_hour) > GameClock.total_hours:
				_line("%s   /   %d gold remaining   /   %s" % [q.title, GameState.quests.reward_for(q), GameState.quests.describe(q)], UiKit.GOLD)
	for e in GameState.market_events.heard_events():
		if e.town_id == tid:
			_line(GameState.market_events.headline(e), UiKit.GOLD)
	var rec: Dictionary = GameState.known_prices.get(tid, {})
	if rec.is_empty():
		_line("No prices recorded yet. Visit the market or ask at a tavern.")
		return
	var grid := _price_grid("Goods")
	for g in rec.buy:
		_price_row(grid, tid, g, str(Content.get_entry("goods", g).name))


func _price_grid(first: String) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 22)
	_list.add_child(grid)
	for heading in [first, "Buy", "Sell", "Stock", "Seen"]:
		var label := UiKit.label(heading, 14, UiKit.GOLD)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(label)
	return grid


func _price_row(grid: GridContainer, tid: String, g: String, title: String) -> void:
	var rec: Dictionary = GameState.known_prices.get(tid, {})
	if rec.is_empty() or not rec.buy.has(g):
		return
	var age := GameState.price_age(tid)
	for value in [title, GameState.price_text(int(rec.buy[g]), age), GameState.price_text(int(rec.sell[g]), age), str(int(rec.get("stock", {}).get(g, 0))), GameState.age_text(age)]:
		grid.add_child(UiKit.label(value, 14, GameState.age_color(age)))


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
			var recent := UiKit.label(str(tr.log[-1]), 12, UiKit.MUTED)
			recent.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			v.add_child(recent)
			if tr.log.size() > 1:
				var history := UiKit.label("\n".join(tr.log.slice(0, tr.log.size() - 1)), 12, UiKit.MUTED)
				history.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				history.hide()
				v.add_child(UiKit.button("Earlier reports", func(): history.visible = not history.visible))
				v.add_child(history)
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
	_settlement = false
	_public = false
	_accounts = false
	_ledger = false
	_records = false
	_town_id = ""
	_good_id = ""
	_scroll.scroll_vertical = 0
	_confirm = ""
	_notice = ""
	visible = false
	get_tree().paused = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("journal")):
		close()
		get_viewport().set_input_as_handled()


func _line(text: String, tint: Color = Color.WHITE) -> void:
	var item := UiKit.label(text, 14, tint)
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_list.add_child(item)


func _choose(key: String) -> void:
	_notice = ""
	if key in ["found", "publish", "shelter", "weavers", "brewers"] and _confirm != key:
		_confirm = key
		_notice = "Select the same choice again to confirm permanently, or close the journal to cancel."
		open(_player_pos)
		_scroll.scroll_vertical = 0
		return
	if _confirm in ["found", "publish", "shelter", "weavers", "brewers"]:
		_confirm = ""
	if key in ["survey", "shelter", "publish"]:
		_notice = Legacies.survey(_player_pos, key)
	elif key in ["found", "weavers", "brewers"]:
		_notice = Legacies.found(_player_pos, key)
	elif key == "rest":
		var book: Dictionary = GameState.player.atlas
		if int(book.get("rest", -1)) != GameClock.day():
			GameState.heal(GameState.health_max())
			book.rest = GameClock.day()
	elif key == "begin":
		_notice = Legacies.begin()
	elif key == "share":
		var s := GameState.legacy
		if GameState.current_town_id == s.gate and int(s.get("share", 0)) > 0:
			s.share = int(s.share) - GameState.add_cargo(s.export, int(s.share))
			if int(s.share) > 0:
				_notice = "Make room for the remaining exports."
	elif key == "service":
		_notice = Legacies.service()
	elif key == "cancel":
		_confirm = ""
	elif key in ["smokehouse", "depot", "store", "freight", "council", "merchants", "retire"] and _confirm != key:
		_confirm = key
	else:
		_confirm = ""
		_notice = Legacies.act(key)
	if _notice == "" and key not in ["cancel", "rest", "share", "service"]:
		if key in ["survey", "publish", "shelter"]:
			GameState.player.tracking = "atlas"
		elif key in ["found", "weavers", "brewers"]:
			GameState.player.tracking = "village"
		else:
			GameState.player.tracking = "coast"
	open(_player_pos)
	if _notice != "":
		_scroll.scroll_vertical = 0


func _campaign() -> void:
	var s := GameState.legacy
	if _notice != "":
		_line(_notice, UiKit.GOLD)
	if s.is_empty():
		_heading("The Free Coast   /   The Salt Road")
		_line("A fish seller needs a buyer. Start with a sack of salt and build a route that can sail without you. No deadline.")
		_list.add_child(UiKit.button("Find the fish seller on the map", _choose.bind("begin")))
		return
	var row := Legacies.row()
	var step := int(s.step)
	var target := Legacies.destination()
	var here := GameState.current_town_id
	var port := GameState.town_name(s.port)
	var farm := GameState.town_name(s.farm)
	var gate := GameState.town_name(s.gate)
	var isle := GameState.town_name(s.isle)
	var chapter := int(row[0])
	_heading("The Free Coast   /   %d of 4   /   %s" % [chapter + 1, Content.single("legacies").chapters[chapter]] if chapter < 4 else "The Free Coast   /   Founder's chronicle")
	var seller := Errands.person_name(s.port, 0)
	var carter := Errands.person_name(s.farm, 0)
	if step < 6:
		_line("%s, fish seller at %s   /   %s, carter at %s" % [seller, port, carter, farm], UiKit.MUTED)
	elif step == 6:
		_line("Letter from %s: Our first cart made it from %s to %s. Will you take our goods to %s?" % [carter, farm, port, isle])
	elif step >= 10:
		_line("Day %d to day %d   /   %s and %s opened the %s at %s. The %s at %s now serves %s under the %s agreement." % [int(s.day), int(s.finished), seller, carter, s.yard, port, s.link, gate, isle, s.partner])
		_line("%s: %s" % [seller, Legacies.memory(s.port)])
		_line("%s: %s" % [carter, Legacies.memory(s.farm)])
		var c := GameState.community
		_line("Your mark on the coast   /   %d friends, %d sponsored shops, %d independent traders and %d granaries." % [
			GameState.contacts.size(), GameState.contacts.values().filter(func(p): return p.has("shop")).size(), c.routes.size(), c.stores.size()])
		if s.get("ending") == "retire":
			_line("Retired as founder. The crew has taken over.", UiKit.GOLD)
	if row[2] != "":
		_line(row[2])
	if int(s.get("exchange_day", -1)) == GameClock.day():
		_line("Salt Road cart   /   Leaves %s at 06:00, unloads at %s from noon, returns at 14:00." % [port, farm], UiKit.MUTED)
	if int(s.get("voyage_day", -1)) == GameClock.day():
		_line("Coast freight   /   Sails from %s at 06:00 and from %s at 14:00." % [gate, isle], UiKit.MUTED)
	if step == 7:
		_line("Sail from %s to %s. The council pays your passenger fare on this lane after the trial." % [gate, isle])
	if step == 8:
		_line("Bring %d grain. Backup: %s." % [Legacies.need(), "2 smoked fish" if s.yard == "smokehouse" else "grain forwarded from " + farm])
	if target != "":
		_line(("Here in " if here == target else "Next stop   /   ") + GameState.town_name(target) + "   /   Gold ring on map (M)", UiKit.GOLD)
	if s.has("due"):
		_line("%s to %s   /   Day %d   /   %d crossings" % [gate, isle, int(s.due), int(s.get("sailings", 0))])
	if int(s.get("share", 0)) > 0:
		_line("Your share at %s   /   %d %s   /   space for 3" % [gate, int(s.share), s.export])
		if here == s.gate:
			_list.add_child(UiKit.button("Collect reserved exports", _choose.bind("share")))
	if s.has("ledger"):
		_line(s.ledger, UiKit.MUTED)
	if here == target or target == "":
		var buttons := HBoxContainer.new()
		_list.add_child(buttons)
		if _confirm != "" and row[3].has(_confirm):
			buttons.add_child(UiKit.button("Confirm permanently: " + str(row[3][_confirm]), _choose.bind(_confirm)))
			buttons.add_child(UiKit.button("Go back", _choose.bind("cancel")))
		else:
			for key in row[3]:
				buttons.add_child(UiKit.button(row[3][key], _choose.bind(key)))
	if s.has("yard"):
		_line("Salt Road   /   %s to %s   /   %s   /   %d exchanges" % [farm, port, str(s.yard).capitalize(), int(s.runs)], UiKit.MUTED)
		var service := ""
		if s.yard == "smokehouse" and here == s.port:
			service = "Cure 1 fish with 1 salt"
		elif s.yard == "depot":
			if s.has("cart"):
				_line("%d grain ready at %s on day %d" % [int(s.cart), port, int(s.arrival)])
				if here == s.port and GameClock.day() >= int(s.arrival):
					service = "Collect grain"
			elif here == s.farm:
				service = "Send up to 5 grain overnight"
		if service != "":
			_list.add_child(UiKit.button(service, _choose.bind("service")))


func _other_stories() -> void:
	var book: Dictionary = GameState.player.get("atlas", {})
	var pages: Array = book.get("pages", [])
	_heading("The Last Atlas   /   %d of 3 landmarks" % pages.size())
	if book.is_empty():
		_line("Follow an old pilgrim road from a fallen tower to a roadside shrine. Decide who gets the map.")
		_list.add_child(UiKit.button("Look for the tower", _choose.bind("survey")))
	else:
		for page in pages:
			_line("%s   /   %d, %d" % [page.name, int(page.x), int(page.y)], UiKit.MUTED)
		if book.has("ending"):
			if book.ending == "publish":
				_line("Published. Rivals now use your roads. See Community for the latest shipment.")
			else:
				_line("The shrine stays hidden. Its keeper left you a daily healing draught.")
				if int(book.get("rest", -1)) != GameClock.day():
					_list.add_child(UiKit.button("Drink the draught", _choose.bind("rest")))
		elif pages.size() == 3:
			_line("Publishing reveals every town and lets rivals trade on one road each day. Keeping the shrine secret gives you daily healing. This choice is permanent.")
			_list.add_child(UiKit.button("Publish and reveal every town", _choose.bind("publish")))
			_list.add_child(UiKit.button("Keep the shrine secret for daily healing", _choose.bind("shelter")))
		else:
			var site := Legacies.survey_target()
			if not site.is_empty():
				_line("Find the %s at the blue survey ring on M. Investigate with E, then record it here." % Sites.name_of(site))
			_list.add_child(UiKit.button("Record this landmark", _choose.bind("survey")))
	_heading("A Town of Our Own")
	if not Settlement.data().is_empty():
		_list.add_child(UiKit.button("Manage " + Settlement.title(), open_settlement.bind(_player_pos)))
	var v: Dictionary = GameState.player.get("village", {})
	if v.is_empty():
		_line("Build a chest outside town, with a tent and campfire within six tiles. Stand beside the chest to dedicate it permanently to Market Square.")
		_list.add_child(UiKit.button("Found Market Square at this chest", _choose.bind("found")))
	elif not v.has("trade"):
		_line("Visit %s. Invite one family to the green marker. They will consume supplies from the founding chest each dawn." % GameState.town_name(v.town))
		if GameState.current_town_id == v.town:
			_list.add_child(UiKit.button("Invite weavers who use wool", _choose.bind("weavers")))
			_list.add_child(UiKit.button("Invite brewers who use grain", _choose.bind("brewers")))
	else:
		_line("%s   /   %s and the %s   /   %d markets   /   %s" % [Settlement.title(), v.family, v.trade, int(v.days), GameState.town_name(v.town)])
		if int(v.days) >= 4:
			_line("Use B to place a family cottage near the flag. Manage your settlement to plan the next household and trade.")
		if int(v.days) < 3:
			_line("Stock the chest for three dawns. Each needs 2 %s and 1 smoked fish." % ("wool" if v.trade == "weavers" else "grain"))
		else:
			_line("The family now buys its own materials." if int(v.days) == 3 else "Independent settlement. The family trades without you.")
		_line(v.get("note", ""), UiKit.MUTED)
