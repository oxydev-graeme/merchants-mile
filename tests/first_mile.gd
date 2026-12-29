extends Node
## The guided opening (FirstMile): tips over many seeds, the whole path, the debt, the carter,
## saves and the real scene. Run: godot --headless --path . res://tests/first_mile.tscn
## Arguments after --: a seed range such as 1-50 runs only the tips for those seeds.

const LAST_SEED := 12  ## the everyday run; use -- 1-100 for the full sweep
var failures := 0
var checks := 0
var log_lines: Array[String] = []


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("  FAIL: ", label)


func _ready() -> void:
	await get_tree().process_frame
	SaveSystem.slot_prefix = "user://test_mile_"
	SaveSystem.save_path = "user://test_mile_1.json"
	Events.message.connect(func(text): log_lines.append(text))
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or args[0] != "scene":
		var span := args[0].split("-") if not args.is_empty() else PackedStringArray(["1", str(LAST_SEED)])
		_tips(int(span[0]), int(span[1]))
	if args.is_empty() or args[0] == "scene":
		_path()
		_delivery()
		_debt()
		_carter()
		_saves()
		await _scene()
	print("%d checks, %d failures" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)


## On every seed the tip pays what Finch said, bought at the start and sold a day and a half later.
func _tips(first: int, last: int) -> void:
	var trades := 0
	var carts := 0
	for seed_id in range(first, last + 1):
		GameState.new_game(seed_id)
		FirstMile.begin()
		var f := FirstMile.state()
		var tip: Dictionary = f.tip
		carts += 0 if FirstMile.cart().is_empty() else 1
		check(not tip.is_empty(), "seed %d has a tip" % seed_id)
		if tip.is_empty():
			continue
		check(float(TradingHouse.path(tip.from, tip.to).get("length", INF)) < INF, "seed %d: the towns are joined by road" % seed_id)
		if tip.kind == "delivery":
			check(FirstMile.parcel().get("state", "") == "offer" and int(tip.reward) >= 30, "seed %d: a parcel is on the board" % seed_id)
			check(GameState.quests.accept(FirstMile.parcel()) == "" and FirstMile.parcel().state == "active", "seed %d: the parcel can be taken" % seed_id)
			continue
		trades += 1
		check(int(tip.profit) >= 20, "seed %d promises %d" % [seed_id, tip.profit])
		f.met = true
		f.step = "tip"
		GameClock.advance(3.0)  # dawdling in town doesn't move the price
		var before := GameState.gold()
		var got := GameState.buy(tip.from, tip.good, int(tip.qty))
		check(got == int(tip.qty), "seed %d: can afford and carry the load (%d of %d)" % [seed_id, got, tip.qty])
		var toll := FirstMile.tolls(FirstMile.toll_posts(tip.from, tip.to), GameState.cargo_weight())
		check(GameState.gold() >= toll, "seed %d: %d gold left covers %d toll" % [seed_id, GameState.gold(), toll])
		var walk := float(TradingHouse.path(tip.from, tip.to).length) / 100.0
		print("  tip %d %s x%d, %d tiles, profit %d" % [seed_id, tip.good, tip.qty, walk * 100.0, tip.profit])
		GameClock.advance(walk if Perish.is_perishable(tip.good) else 34.0)
		GameState.sell(tip.to, tip.good, 999)
		check(GameState.gold() - before - toll >= 20, "seed %d: %d %s made %d after tolls" % [seed_id, got, tip.good, GameState.gold() - before - toll])
		check(f.step == "sold", "seed %d: the sale counts" % seed_id)
	print("seeds %d-%d: %d trades, %d carts" % [first, last, trades, carts])


func _fresh(seed_id: int = 4242) -> Dictionary:
	GameState.new_game(seed_id)
	FirstMile.begin()
	GameState.current_town_id = str(FirstMile.state().start)
	return FirstMile.state()


func _enter(tid: String) -> void:
	GameState.current_town_id = tid
	GameState.visited[tid] = true
	GameState.player.last_town = tid
	FirstMile.refresh()


func _trade_seed() -> int:
	for seed_id in [4242, 1, 2, 53]:  # worlds the legacy tests know have a Salt Road
		if _fresh(seed_id).tip.get("kind", "") == "trade":
			return seed_id
	return 1


func _path() -> void:
	var f := _fresh(_trade_seed())
	var home: String = f.start
	check(GameState.gold() == 200 and FirstMile.owed() == 150, "200 gold, 150 owed")
	check(Legacies.tracking() == "mile" and Legacies.objective(Vector2.ZERO).text == "Talk to Copper Finch", "the HUD points at Finch")
	check(FirstMile.calls(), "Finch has something to say")
	var page := FirstMile.finch_page()
	while page.has("buttons") and not page.buttons.is_empty():
		check(str(page.line) != "" and not str(page.line).contains("{"), "line is filled in: " + str(page.line))
		page = page.buttons[0][1].call()
	check(f.step == "tip" and not FirstMile.calls(), "met once")
	var tip: Dictionary = f.tip.duplicate()
	check(GameState.known_prices.has(tip.to) and Fog.town_known(tip.to), "the town is on the map with its prices")
	check(str(Legacies.objective(Vector2.ZERO).text).begins_with("Buy %d" % int(tip.qty)), "the HUD says what to buy")
	GameState.buy(home, tip.good, int(tip.qty))
	check(Legacies.objective(Vector2.ZERO).town == tip.to, "loaded: the HUD points at the buyer")
	check(FirstMile.wants_town() == tip.to, "Finch goes on ahead")
	f.at = tip.to
	_enter(tip.to)
	GameState.sell(tip.to, tip.good, 1)
	check(f.step == "sold", "the first profitable sale")
	GameState.sell(tip.to, tip.good, 999)
	log_lines.clear()
	FirstMile.settle()
	check(int(f.sale.made) > 0 and log_lines.any(func(x): return x.begins_with("Trip profit")), "the trip's profit in one line")
	check(f.step == "return" and f.tip.from == tip.to and f.tip.to == home, "a load for the way home")
	check(FirstMile.calls(), "Finch comments on it")
	page = FirstMile.finch_page()
	check(not str(page.line).contains("{") and not FirstMile.calls(), "...once: " + str(page.line))
	if f.tip.kind == "trade":
		var back: Dictionary = f.tip.duplicate()
		GameState.buy(tip.to, back.good, int(back.qty))
		GameClock.advance(4.0)
		_enter(home)
		GameState.sell(home, back.good, 999)
	else:
		check(GameState.quests.accept(FirstMile.parcel()) == "", "take the parcel home")
		_enter(home)
		check(GameState.quests.turn_in(FirstMile.parcel(), home), "hand it in")
	check(f.step == "road", "ready for The Salt Road")
	var intro := FirstMile.introduce()
	check(intro.contains(GameState.town_name(GameState.legacy.port)), "a resident names the fish seller")
	check(not FirstMile.active() and Legacies.tracking() == "coast" and not GameState.legacy.is_empty(), "The Salt Road is tracked")

	# Losing the load, or ignoring the tip, never strands the player.
	f = _fresh(_trade_seed())
	FirstMile.finch_page()
	GameState.buy(f.start, f.tip.good, 3)
	GameState.handle_death()
	var other: String = f.tip.to
	_enter(other)
	check(f.step == "tip" and f.tip.from == other, "a lost load gets a new tip in the next town")
	f = _fresh(_trade_seed())
	FirstMile.finch_page()
	GameClock.advance(24.0 * 4.0)
	check(f.step == "tip" and GameClock.day() <= int(f.tip.until), "an old tip is replaced")
	# Starting The Salt Road alone ends the guide when it reaches that step.
	f.step = "road"
	Legacies.begin()
	FirstMile.refresh()
	check(not FirstMile.active(), "an early Salt Road isn't introduced twice")


func _delivery() -> void:
	var f := _fresh()
	GameState.player.gold = 11  # nothing on the market is affordable
	FirstMile._new_tip(f.start)
	check(f.tip.kind == "delivery", "no trade: a paid delivery")
	FirstMile.finch_page()
	var page := FirstMile._tip_page()
	check(page.buttons.size() == 2, "Finch offers the parcel")
	check(page.buttons[0][1].call().is_empty() and GameState.cargo_qty("parcel") == 1, "carrying it")
	var target: String = f.tip.to
	check(Legacies.objective(Vector2.ZERO).town == target, "the HUD points at the addressee")
	_enter(target)
	check(GameState.quests.turn_in(FirstMile.parcel(), target) and f.step == "sold", "delivered")
	FirstMile.settle()
	check(int(f.sale.made) >= 30 and f.step in ["return", "road"], "the delivery counts as the first trip")
	f = _fresh()
	GameState.player.gold = 11
	FirstMile._new_tip(f.start)
	FirstMile.finch_page()
	GameState.quests.accept(FirstMile.parcel())
	GameState.quests.fail(FirstMile.parcel(), "lost")
	FirstMile.refresh()
	check(f.step == "tip" and not f.tip.is_empty(), "a lost parcel gets a new tip")


func _debt() -> void:
	var f := _fresh()
	check(FirstMile.pay(30) != "" and FirstMile.owed() == 120 and GameState.gold() == 170, "part payment")
	check(FirstMile.pay(999) == FirstMile.say("paid_on_time") and FirstMile.owed() == 0 and GameState.gold() == 50 and int(f.wins) == 1, "paid on time is a win")
	GameClock.advance(24.0 * 12.0)
	check(FirstMile.owed() == 0 and not f.debt.late, "a settled debt stays settled")
	f = _fresh()
	GameClock.advance(24.0 * 9.0 + 15.0)
	check(GameClock.day() == 10 and FirstMile.owed() == 150, "nothing extra through day 10")
	log_lines.clear()
	GameClock.advance(2.0)
	check(f.debt.late and FirstMile.owed() == 155, "overdue on day 11")
	check(log_lines.any(func(x): return x.contains("first pick")), "Finch takes a contract")
	GameClock.advance(24.0 * 6.0)
	check(log_lines.filter(func(x): return x.contains("first pick")).size() == 1, "one a week")
	GameClock.advance(24.0)
	check(log_lines.filter(func(x): return x.contains("first pick")).size() == 2, "and another the next week")
	GameClock.advance(24.0 * 20.0)
	check(FirstMile.owed() == 180, "it stops at 180")
	GameState.player.gold = 500
	check(FirstMile.pay(999) == FirstMile.say("paid_late") and GameState.gold() == 320 and int(f.wins) == 0, "late payment settles it without a win")
	f = _fresh()
	GameState.player.gold = 0
	check(FirstMile.pay(50) == "You have no gold to spare." and FirstMile.owed() == 150, "can't pay with nothing")


func _carter() -> void:
	for choice in 3:
		var seed_id := 1
		var f := _fresh(seed_id)
		while f.get("cart", {}).is_empty() or f.tip.kind != "trade":
			seed_id += 1
			f = _fresh(seed_id)
		var c: Dictionary = f.cart
		var tile := Vector2i(int(c.x), int(c.y))
		check(GameState.world.is_walkable(tile) and not GameState.world.is_paved(tile), "the cart is off the road")
		check(FirstMile.carter_page().buttons.size() == 1, "nothing to spare, nothing asked")
		GameState.buy(f.tip.from, f.tip.good, 3)
		var gold := GameState.gold()
		var page := FirstMile.carter_page()
		var reply: Dictionary = page.buttons[choice][1].call()
		check(not str(page.line).contains("{") and not str(reply.line).contains("{"), "carter lines: " + str(reply.line))
		check(GameState.cargo_qty(f.tip.good) == (3 if choice == 2 else 2), "one unit at most")
		check((GameState.gold() > gold) == (choice == 1), "paid only for a sale")
		check(GameState.contacts.size() == (1 if choice == 0 else 0), "a gift makes a friend")
		check(f.step == "meet", "the carter isn't the first sale")
		check(FirstMile.memory(c.town, int(c.idx)) != "" and FirstMile.memory(f.start, int(c.idx)) == "", "the carter remembers")


func _saves() -> void:
	var f := _fresh(_trade_seed())
	FirstMile.finch_page()
	FirstMile.pay(20)
	var copy: Dictionary = JSON.parse_string(JSON.stringify({"version": SaveSystem.VERSION, "game": GameState.to_save()}))
	GameState.from_save(SaveSystem._migrate(copy).game)
	GameState.current_town_id = str(f.start)
	check(FirstMile.owed() == 130 and FirstMile.step() == "tip" and FirstMile.state().tip.good == f.tip.good, "the opening survives a save")
	check(not str(FirstMile.hub_page().line).contains(".0"), "whole numbers after loading: " + str(FirstMile.hub_page().line))
	check(not str(FirstMile._tip_page().line).contains(".0"), "tip after loading: " + str(FirstMile._tip_page().line))
	GameState.new_game(4242)
	var old: Dictionary = JSON.parse_string(JSON.stringify({"version": 24, "game": GameState.to_save()}))
	old.game.player.erase("finch")
	GameState.from_save(SaveSystem._migrate(old).game)
	GameClock.set_time(200.0)
	check(FirstMile.owed() == 0 and not FirstMile.active() and Legacies.tracking() == "coast", "a v24 save owes nothing")
	log_lines.clear()
	GameClock.advance(24.0)
	check(str(GameState.player.country.mail[0]).contains("Copper Finch") and log_lines.any(func(x): return x.begins_with("Letter from Copper Finch")), "Finch writes at the next dawn")
	GameClock.advance(48.0)
	check(GameState.player.country.mail.size() == 1, "once")
	GameState.new_game(4242)
	FirstMile.by_letter(3)
	GameClock.advance(24.0)
	check(not GameState.player.has("country"), "skipped opening: no letter on day 2")
	GameClock.advance(24.0)
	check(GameState.player.country.mail.size() == 1 and GameState.gold() == 200, "the letter comes on day 3")
	GameState.new_game(4242)
	check(FirstMile.state().is_empty() and not FirstMile.active(), "new_game alone never starts it")


func _wait(done: Callable, seconds: float) -> bool:
	var until := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < until:
		if done.call():
			return true
		await get_tree().process_frame
	return done.call()


func _press(main: Node, text: String) -> void:
	for b in main.talk_window._buttons.get_children():
		if b is Button and b.text.begins_with(text):
			b.pressed.emit()
			return
	check(false, "button '%s' is offered" % text)


## The real scene: Finch walks over, the dialogue works, the cart stands by the road and Finch is
## waiting in the next town.
func _scene() -> void:
	var seed_id := 1
	var f := _fresh(seed_id)
	while f.get("cart", {}).is_empty() or f.tip.kind != "trade":
		seed_id += 1
		f = _fresh(seed_id)
	GameState.current_town_id = ""
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var talk: TalkWindow = main.talk_window
	var walked: bool = await _wait(func(): return talk.visible, 15.0)
	check(walked and get_tree().paused, "Finch walks over and speaks")
	_press(main, "What do I owe")
	_press(main, "And if")
	_press(main, "Then I won't")
	_press(main, "I'm on my way")
	check(not talk.visible and not get_tree().paused, "the talk ends")
	await get_tree().create_timer(0.5).timeout
	check(not talk.visible, "Finch doesn't start again")
	main._talk_finch()
	_press(main, "Pay 10")
	check(FirstMile.owed() == 140, "pay in person")
	talk.close()
	main.journal.open(main.player.global_position)
	check(main.journal._list.get_children().any(func(n): return n is Label and n.text.contains("Still owed 140")), "the ledger is in the journal")
	main.journal.close()
	GameState.buy(f.start, f.tip.good, 5)
	var c := FirstMile.cart()
	main.teleport(GameState.world.tile_center(Vector2i(int(c.x) - 1, int(c.y) + 2)))
	var there: bool = await _wait(func(): return main.finches.cart != null, 5.0)
	check(there and main.finches.cart_near(main.TALK_PX + 8.0), "the cart is by the road")
	check(main.use_at(main.finches.cart.global_position + Vector2(0, -8)).has("use"), "the cart can be clicked")
	main._talk_carter()
	_press(main, "Give it")
	_press(main, "Goodbye")
	check(c.choice == "give" and not get_tree().paused, "helped the carter")
	var buyer: String = f.tip.to
	var good: String = f.tip.good
	check(f.at == buyer, "Finch has gone ahead")
	main.teleport(GameState.world.town_position(buyer) + Vector2(0, 24))
	await _wait(func(): return main.finches.finch != null, 5.0)
	check(main.finches.finch != null and not talk.visible, "Finch waits in the buyer's town")
	main.trade.visit(buyer, "Market")
	GameState.sell(buyer, good, 99)
	main.trade.close()
	check(f.step == "return", "closing the market counts the trip")
	var again: bool = await _wait(func(): return talk.visible, 15.0)
	check(again and str(talk._line.text).contains("yesterday"), "Finch walks over with a load home")
	talk.close()
	f.step = "road"
	var people := get_tree().get_nodes_in_group("villagers").filter(func(v): return v.town_id == buyer)
	talk.open(people[1])
	check(str(talk._line.text).contains("got me home"), "the carter remembers the gift")
	_press(main, "Other news")
	_press(main, "Who is it")
	check(Legacies.tracking() == "coast" and not FirstMile.active(), "a resident starts The Salt Road")
	talk.close()
	main.queue_free()
	await get_tree().process_frame
