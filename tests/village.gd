extends Node
## Exercise street-to-room handoff with the real town layout and economy.
const Life := preload("res://src/world/village_life.gd")
var tid: String
var street := TownNode.new()
var trade := TradeWindow.new()
var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		printerr("FAIL ", what)
		failures += 1


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	UiKit.install_theme()
	GameState.new_game(777)
	Controls.ensure()
	tid = str(GameState.player.last_town)
	for town in GameState.world.towns:
		if town.biome != "desert" and TownNode.villager_count(town) >= 6:
			tid = town.id
			break
	GameState.current_town_id = tid
	street.setup(GameState.world.town_by_id[tid], GameState.world)
	add_child(street)
	add_child(trade)
	GameClock.set_time(10)
	_advance(30)
	var work := 0
	for v in street._villagers:
		if v.inside in street._jobs:
			work += 1
	check(work > 0, "workers reached a shop")
	check(Life.staffed("Smithy", 10) and not Life.staffed("Smithy", 21), "shop hours")
	GameClock.set_time(19)
	_advance(40)
	await get_tree().process_frame
	trade.visit(tid, "Tavern")
	await _settle()
	var floor_view: Control = trade._room_floor
	check(floor_view.locals.size() > 0, "residents entered the tavern")
	if not floor_view.locals.is_empty():
		var local: Villager = floor_view.locals[0]
		check(not local.available(), "no duplicate outdoors")
		trade._meet(local)
		check(trade._conversation.visible and local.talking, "talk indoors")
		trade._conversation.close()
		check(get_tree().paused and not local.talking, "talk returns to room")
	_capture("evening")
	floor_view.sit(0)
	for i in 100:
		floor_view._process(0.04)
	check(floor_view.seated, "walk to table")
	trade._guide._order("news")
	var lead: String = trade._guide.note.text
	check(lead == Life.overhear(tid) and lead != "", "consistent daily tip")
	print(lead)
	var market: Market = GameState.markets[tid]
	GameState.player.gold = 300
	GameState.player.health = 50
	market.stock.grain = 10
	var gold := GameState.gold()
	trade._guide._order("meal")
	check(market.available("grain") == 9 and GameState.gold() < gold and GameState.health() == 75, "supper uses grain")
	trade._guide._order("drink")
	check(Tavern.rumours_left() < Content.cfg_i("tavern.rumours_per_day", 3), "drink uses tavern limits")
	trade._guide._order("news")
	await _settle()
	_capture("table")
	floor_view._object_at(Vector2(207, 56), true)
	check(floor_view.petted >= 0, "cat interaction")
	trade.close()
	Weather.forced = "rain"
	GameClock.set_time(11)
	_advance(35)
	for v in street._villagers:
		check(v.inside in ["Inn", "Tavern"], "rain shelter")
	Weather.forced = "clear"
	trade.visit(tid, "Inn")
	trade._guide.merchant()
	market.stock.berries = 10
	trade._room_floor._object_at(Vector2(209, 94), true)
	check(trade._guide.shelf_index == 5, "click the berries")
	await _settle()
	_capture("shelf")
	trade._guide._buy("berries")
	check(market.available("berries") == 9, "display purchase")
	trade.close()
	GameClock.set_time(21)
	GameState.add_cargo("axe", 1)
	GameState.add_cargo("iron_ore", 4)
	trade.visit(tid, "Smithy")
	check(not trade._room_floor.staffed, "night bell")
	trade._use_room("counter")
	check(trade._shop.visible, "night counter access")
	for row in trade._smithy.get_children():
		if row is HBoxContainer and row.get_child(-1) is Button:
			var button := row.get_child(-1) as Button
			if button.text == "Forge" and not button.disabled:
				button.pressed.emit()
				break
	var made: String = trade._room_floor.commission
	check(made != "" and GameState.cargo_qty(made) > 0 and trade._interior.visible, "commission awarded and on the anvil")
	await _settle()
	_capture("forge")
	for i in 120:
		trade._room_floor._process(0.04)
	check(trade._room_floor.commission == "", "forge finished")
	trade.close()
	var treasure: String = ["Inn", "Tavern", "Traders"][hash(tid) % 3]
	trade.visit(tid, treasure)
	var purse := GameState.gold()
	trade._room_floor._object_at(trade._room_floor.find_at, true)
	check(GameState.gold() == purse + 4, "found purse")
	trade.close()
	trade.visit(tid, treasure)
	check(not trade._room_floor.find_visible, "one find per town")
	trade.close()
	print("Village checks finished, failures ", failures)
	get_tree().quit(1 if failures else 0)


func _advance(seconds: int) -> void:
	for tick in seconds * 10:
		street._schedule(0.1, GameClock.hour_f())
		for v in street._villagers:
			v._process(0.1)


func _settle() -> void:
	for i in 5:
		await get_tree().process_frame
	if "--capture" in OS.get_cmdline_user_args():
		await get_tree().create_timer(0.65).timeout
		await RenderingServer.frame_post_draw


func _capture(label: String) -> void:
	if "--capture" in OS.get_cmdline_user_args():
		get_viewport().get_texture().get_image().save_png("res://screenshots/Village-" + label + ".png")
