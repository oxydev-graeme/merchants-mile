extends PanelContainer
## Compact room actions beside the cutaway, while the world clock stays paused.
const Life := preload("res://src/world/village_life.gd")
signal talk(person: Villager)
signal changed
var floor_view: Control
var tid: String
var service: String
var body := VBoxContainer.new()
var note: Label
var shelf_index := 2


func setup(view: Control, town: String, tab: String) -> void:
	floor_view = view
	tid = town
	service = tab
	floor_view.inspect.connect(inspect)
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = 374
	offset_right = 622
	offset_top = -240
	offset_bottom = 240
	add_theme_stylebox_override("panel", UiKit._box(UiKit.BG, UiKit.BORDER, 2, 12))
	body.add_theme_constant_override("separation", 9)
	add_child(body)


func _line(text: String, gold := false) -> Label:
	var label := UiKit.label(text, 16 if gold else 14, UiKit.GOLD if gold else UiKit.TEXT)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(label)
	return label


func _action(text: String, cb: Callable) -> void:
	var button := UiKit.button(text, cb)
	button.clip_text = true
	button.tooltip_text = text
	body.add_child(button)


func _start(title: String) -> void:
	UiKit.clear(body)
	_line(title, true)


func _back() -> void:
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(gap)
	_action("Around the room", overview)


func overview() -> void:
	_start(GameClock.time_string())
	var hours: Array = Life.HOURS[service]
	_line("Open all hours" if hours[1] == 24 and hours[0] == 0 else "Counter hours  %02d:00 – %02d:00" % hours)
	if not floor_view.staffed:
		_line("The shutters are down. Ring the bell for service.")
	if not floor_view.locals.is_empty():
		_line("Here with you", true)
		for i in mini(3, floor_view.locals.size()):
			var v: Villager = floor_view.locals[i]
			if is_instance_valid(v):
				_action(v.display_name, talk.emit.bind(v))
		if floor_view.locals.size() > 3:
			_action("More neighbours", _neighbours.bind(3))
	else:
		_line("Travellers come and go. Look for neighbours here after work or when it rains.")
	if service == "Tavern":
		_action("Take a seat", _join_table)
	_action("Browse displays", shelf.bind(shelf_index))
	_action("Meet a travelling trader", merchant)
	note = _line("Click a person or an object in the room.")


func _neighbours(first: int) -> void:
	_start("Neighbours")
	for i in range(first, mini(first + 6, floor_view.locals.size())):
		var v: Villager = floor_view.locals[i]
		if is_instance_valid(v):
			_action(v.display_name, talk.emit.bind(v))
	if first + 6 < floor_view.locals.size():
		_action("More neighbours", _neighbours.bind(first + 6))
	_back()


func inspect(kind: String, index: int) -> void:
	match kind:
		"visitor":
			if index < floor_view.locals.size() and is_instance_valid(floor_view.locals[index]):
				talk.emit(floor_view.locals[index])
			else:
				merchant()
		"shelf": shelf(index)
		"table": table()
		"stand": overview()
		"pet":
			overview()
			note.text = "The cat stretches into your hand and starts to purr."
		"find":
			overview()
			note.text = "A loose board! You find a little purse with 4 gold."
		"forged":
			overview()
			note.text = "The smith quenches your new %s." % str(Content.get_entry("goods", floor_view.commission).name).to_lower()


func shelf(index: int) -> void:
	shelf_index = index
	var good: String = floor_view.GOODS[service][index + 1]
	var item := Content.get_entry("goods", good)
	_start(str(item.name))
	var icon := TextureRect.new()
	icon.texture = Visuals.item(good)
	icon.custom_minimum_size.y = 48
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	body.add_child(icon)
	_line(str(item.get("desc", "")))
	var m: Market = GameState.markets[tid]
	if m.stock.has(good) and not item.get("contraband", false) and item.get("tradeable", true):
		_line("%d here   /   %d in your pack" % [m.available(good), GameState.cargo_qty(good)])
		_action("Buy one · %d gold" % m.buy_price(good), _buy.bind(good))
	else:
		_line("On display only.")
	_action("Next display", shelf.bind(2 + (index - 1) % 4))
	note = _line("%d gold in your purse" % GameState.gold())
	_back()


func _buy(good: String) -> void:
	var market: Market = GameState.markets[tid]
	if not market.stock.has(good) or GameState.gold() < market.buy_price(good):
		note.text = "You need more gold for that."
		return
	var bought := GameState.buy(tid, good, 1)
	changed.emit()
	shelf(shelf_index)
	note.text = "Added to your pack." if bought == 1 else "Check stock, gold and pack space."


func merchant() -> void:
	_start("Travelling trader")
	_line("“I buy where the carts come in full and sell where they leave empty. What have you brought?”")
	for g in GameState.cargo():
		var best := GameState.best_known_sell(g, tid)
		if not best.is_empty():
			_line("Your notes put %s at %d gold in %s." % [Content.get_entry("goods", g).name, best.price, GameState.town_name(best.town_id)])
			break
	var market: Market = GameState.markets[tid]
	var cargo: Array = market.goods().filter(func(g):
		var item := Content.get_entry("goods", g)
		return market.available(g) > 0 and item.get("tradeable", true) and not item.get("contraband", false))
	if not cargo.is_empty():
		var good: String = cargo[hash([tid, GameClock.day()]) % cargo.size()]
		_line("Today's sample from the market", true)
		_action("%s ? %d gold" % [Content.get_entry("goods", good).name, market.buy_price(good)], _sample.bind(good))
	note = _line("%d gold in your purse" % GameState.gold())
	if service == "Tavern":
		_action("Join the table", _join_table)
	_back()


func _sample(good: String) -> void:
	var m: Market = GameState.markets[tid]
	if GameState.gold() < m.buy_price(good) or GameState.buy(tid, good, 1) == 0:
		note.text = "Check your gold and pack space."
		return
	changed.emit()
	merchant()
	note.text = "One %s added to your pack." % str(Content.get_entry("goods", good).name).to_lower()


func _join_table() -> void:
	if floor_view.seated:
		table()
	else:
		floor_view.sit(0)


func table() -> void:
	_start("At the common table")
	var m: Market = GameState.markets[tid]
	_action("Listen to the carters", _order.bind("news"))
	_action("Drink · %d gold" % Content.cfg_i("tavern.drink_cost", 3), _order.bind("drink"))
	_action("Supper · %d gold" % (m.buy_price("grain") + 2), _order.bind("meal"))
	note = _line("A drink restores stamina. Supper restores up to 25 health.")
	_back()


func _order(order: String) -> void:
	var line := ""
	match order:
		"news": line = Life.overhear(tid)
		"drink": line = Tavern.drink(tid)
		"meal": line = Life.supper(tid)
	changed.emit()
	table()
	note.text = line
