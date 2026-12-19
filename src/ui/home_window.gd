extends Control
signal leave
const Home := preload("res://src/world/home.gd")
const FloorView := preload("res://src/ui/home_floor.gd")
var floor_view: FloorView
var tid: String
var room: Dictionary
var menu: VBoxContainer
var title: Label
var message: Label
var prompt: Label
var page := "Home"
var rules: Dictionary
var scroll: ScrollContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	room = Home.local(tid)
	rules = Content.single("travel")
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(black)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	center.add_child(row)
	floor_view = FloorView.new()
	floor_view.room = room
	floor_view.interact.connect(_interact)
	floor_view.place.connect(_place)
	row.add_child(floor_view.framed())
	var panel := UiKit.panel()
	panel.custom_minimum_size = Vector2(466, 600)
	row.add_child(panel)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	panel.add_child(body)
	title = UiKit.label("", 20, UiKit.GOLD)
	body.add_child(title)
	var tabs := GridContainer.new()
	tabs.columns = 3
	body.add_child(tabs)
	for tab in ["Home", "Furnish", "Chest", "Kitchen", "Gallery", "Grounds"]:
		var button := UiKit.button(tab, select_page.bind(tab))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(button)
	scroll = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(372, 260)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	menu = VBoxContainer.new()
	menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu.add_theme_constant_override("separation", 8)
	scroll.add_child(menu)
	prompt = UiKit.label("", 14, UiKit.MUTED)
	body.add_child(prompt)
	message = UiKit.label("", 14, UiKit.GOLD)
	body.add_child(message)
	for line in [title, prompt, message]:
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(UiKit.button("Back to inn", leave.emit))
	_refresh()


func _process(_delta: float) -> void:
	var near := floor_view.nearby()
	prompt.text = "Click or WASD to walk    /    E to interact    /    Esc to return to the inn"
	if near != "":
		prompt.text += "    /    Nearby: " + near.capitalize()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		leave.emit()
	elif event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_interact(floor_view.nearby())


func _interact(station: String) -> void:
	if station == "exit":
		leave.emit()
	elif station == "":
		message.text = "Walk closer to the bed, chest, stove or trophy shelf."
	else:
		select_page({"bed":"Home", "chest":"Chest", "stove":"Kitchen", "gallery":"Gallery"}[station])


func select_page(tab: String) -> void:
	floor_view.walk.stop()
	page = tab
	floor_view.brush = ""
	message.text = ""
	scroll.scroll_vertical = 0
	_refresh()


func _line(text: String, gold := false) -> void:
	var label := UiKit.label(text, 16 if gold else 14, UiKit.GOLD if gold else UiKit.MUTED)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu.add_child(label)


func _button(text: String, action: Callable) -> void:
	menu.add_child(UiKit.button(text, action))


func _refresh() -> void:
	UiKit.clear(menu)
	var home := Home.definition(room)
	if page == "Gallery" and room.get("display", "") != "":
		_line("On display: " + str(GameState.player.relics[room.display].name), true)
	var level := int(room.get("level", 0))
	title.text = "%s   /   %s\n%d gold   /   Day %d" % [GameState.town_name(tid), home.name, GameState.gold(), GameClock.day()]
	match page:
		"Home":
			_line("Hearth and home", true)
			_line("%d chest spaces and %d garden plots. Your belongings stay here when you travel." % [home.storage, home.plots])
			_button("Rest until morning", _rest)
			if level < 2:
				var next: Dictionary = rules.homes[level + 1]
				_line("%s adds space for %d goods and %d plots in total." % [next.name, next.storage, next.plots])
				_button("Upgrade to %s (%d gold)" % [next.name, next.price], _buy.bind("upgrade"))
			if GameState.player.get("dog", "") == "":
				_button("Adopt Pip (%d gold)" % rules.dog_fee, _buy.bind("dog"))
			else:
				_button("Take Pip along" if GameState.player.get("dog_home", false) else "Let Pip stay home", _toggle_dog)
		"Furnish":
			_line("Choose a piece, then click a floor tile. Packed pieces are free to place again.")
			for item in rules.furniture:
				var n := int(room.get("furniture", {}).get(item, 0))
				var cost := "%d packed" % n if n else "%d gold" % rules.furniture[item]
				_button("%s   /   %s" % [item.capitalize(), cost], _brush.bind(item))
			_button("Pack away", _brush.bind("pack"))
		"Chest":
			_line("Stored %d / %d" % [Home.used(room), home.storage], true)
			_line("Durable goods only. Hold Shift to move up to ten. Food that spoils, gear and quest items stay in your pack.")
			for g in Content.ids("goods"):
				var held := GameState.cargo_qty(g)
				var saved := int(room.get("store", {}).get(g, 0))
				if held + saved == 0 or not Home.storable(g):
					continue
				_line("%s   /   %d carried   /   %d stored" % [Content.get_entry("goods", g).name, held, saved])
				var row := HBoxContainer.new()
				menu.add_child(row)
				if held:
					row.add_child(UiKit.button("Store", _move.bind(g, true)))
				if saved:
					row.add_child(UiKit.button("Take", _move.bind(g, false)))
		"Kitchen":
			_line("Health %d / %d" % [GameState.health(), GameState.health_max()], true)
			for i in rules.recipes.size():
				var recipe: Dictionary = rules.recipes[i]
				_line(GameState.cost_text(recipe.cost))
				_button(recipe.name + ("   +%d health" % recipe.heal if recipe.has("heal") else "   /   Keeps indefinitely"), _cook.bind(i))
		"Gallery":
			_line("Trophy shelf", true)
			_line("Display a relic without giving up its equipment bonuses.")
			var relics: Dictionary = GameState.player.relics
			if relics.is_empty():
				_line("Ask for a treasure chart in the tavern.")
			for id in relics:
				_button(("* " if id == room.get("display", "") else "") + str(relics[id].name), _display.bind(id))
		"Grounds":
			_line("%d plots   /   %d apples" % [home.plots, int(room.get("apples", 0))], true)
			_line("One seed plants all plots. Winter pauses growth.")
			var bed := preload("res://src/ui/garden_bed.gd").new()
			bed.room = room
			var garden := Control.new()
			garden.custom_minimum_size = Vector2(346, 72)
			menu.add_child(garden)
			garden.add_child(bed)
			bed.scale = Vector2(0.75, 0.75)
			if int(room.get("left", 0)) > 0:
				_button("Harvest %d %s" % [room.left, room.crop], _tend.bind(""))
			elif room.has("crop"):
				_line("%s   /   %d of %d growing days" % [str(room.crop).capitalize(), room.growth, rules.crops[room.crop].days])
			else:
				for good in rules.crops:
					_button("Plant 1 %s (%d days)" % [good, rules.crops[good].days], _tend.bind(good))
			if level > 0:
				_line("A caretaker stores ripe crops and replants one seed. Work waits if the chest or purse is short.")
				_button("Dismiss caretaker" if room.get("keeper", false) else "Hire caretaker (%d gold per harvest)" % rules.caretaker_fee, _toggle_keeper)
			else:
				_line("A townhouse unlocks the caretaker.")
			if room.has("orchard"):
				_line("The orchard produces two apples each autumn day, up to 30. Cook three into preserves to restore 35 health.")
				_button("Make and eat apple preserves", _apples)
			elif level == 2:
				_button("Plant orchard (%d gold)" % rules.orchard_cost, _buy.bind("orchard"))
			else:
				_line("An estate unlocks the apple orchard.")


func _done(result: String) -> void:
	message.text = result
	var offset := scroll.scroll_vertical
	_refresh()
	scroll.set_deferred("scroll_vertical", offset)


func _rest() -> void:
	GameClock.skip_to_hour(Content.cfg_i("time.wake_hour", 7))
	GameState.heal(GameState.health_max())
	GameState.record_prices(tid)
	_done("You wake fully rested.")


func _buy(what: String) -> void:
	_done(Home.purchase(tid, what))


func _toggle_dog() -> void:
	GameState.player.dog_home = not GameState.player.get("dog_home", false)
	_done("Pip is staying home." if GameState.player.dog_home else "Pip will follow you.")


func _toggle_keeper() -> void:
	room.keeper = not room.get("keeper", false)
	_done("Caretaker hired." if room.keeper else "Caretaker dismissed.")


func _tend(good: String) -> void:
	_done(GameState.Almanac.harvest(tid) if good == "" else GameState.Almanac.plant(tid, good))


func _apples() -> void:
	if int(room.get("apples", 0)) < 3 or GameState.health() >= GameState.health_max():
		message.text = "You need three apples and missing health."
		return
	room.apples -= 3
	GameState.heal(35)
	_done("You eat warm apple preserves.")


func _display(id: String) -> void:
	room.display = "" if room.get("display", "") == id else id
	_done("Trophy shelf updated.")


func _brush(item: String) -> void:
	floor_view.walk.stop()
	floor_view.brush = item
	message.text = "Selected: " + item.capitalize()


func _place(t: Vector2i) -> void:
	_done(Home.arrange(tid, t, floor_view.brush, floor_view.feet))
	floor_view.walk.resolve_overlap()


func _move(g: String, deposit: bool) -> void:
	_done(Home.transfer(tid, g, deposit, 10 if Input.is_key_pressed(KEY_SHIFT) else 1))


func _cook(i: int) -> void:
	_done(Home.cook(tid, i))
