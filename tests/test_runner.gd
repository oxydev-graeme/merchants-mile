extends Node
## Headless test suite. Run: tools/test.sh  (or godot --headless --path . res://tests/test_runner.tscn)
## Exit code 0 = all passed. Add a test: write a func test_<name>() and add it to TESTS.

const TESTS := [
	"test_content_valid",
	"test_world_deterministic",
	"test_world_connected",
	"test_town_tiles_walkable",
	"test_market_prices",
	"test_trading",
	"test_cargo_capacity",
	"test_transport",
	"test_sfx_fallbacks",
	"test_clock",
	"test_quests_supply",
	"test_quests_courier",
	"test_save_roundtrip",
]

var _failures := 0
var _checks := 0


func _ready() -> void:
	await get_tree().process_frame
	for t in TESTS:
		print("- ", t)
		var before := _checks
		await call(t)
		# A script error aborts the test silently; a test that made no checks probably crashed.
		check(_checks > before, "%s ran at least one check (crashed?)" % t)
	print("\n%d checks, %d failures" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func check(cond: bool, msg: String) -> void:
	_checks += 1
	if not cond:
		_failures += 1
		printerr("  FAIL: " + msg)


func test_content_valid() -> void:
	check(Content.errors.is_empty(), "content has no errors: %s" % str(Content.errors))
	check(Content.ids("goods").size() > 5, "goods loaded")
	check(Content.index_of("tiles", "road") >= 0, "road tile exists")


func test_world_deterministic() -> void:
	var a := WorldGen.generate(4242)
	var b := WorldGen.generate(4242)
	check(a.macro == b.macro, "same seed gives same macro map")
	check(a.towns.size() == b.towns.size(), "same seed gives same towns")
	check(a.chunk_tiles(Vector2i(40, 40)) == b.chunk_tiles(Vector2i(40, 40)), "same seed gives same chunk tiles")
	var c := WorldGen.generate(99)
	check(a.macro != c.macro, "different seed gives different world")


func test_world_connected() -> void:
	var w := WorldGen.generate(4242)
	check(w.towns.size() >= Content.cfg_i("world.min_towns", 6), "enough towns (%d)" % w.towns.size())
	var parent := {}
	for t in w.towns:
		parent[t.id] = t.id
	var find := func(x):
		while parent[x] != x:
			x = parent[x]
		return x
	for r in w.roads:
		parent[find.call(r.a)] = find.call(r.b)
	var roots := {}
	for t in w.towns:
		roots[find.call(t.id)] = true
	check(roots.size() == 1, "all towns connected by roads (%d groups)" % roots.size())


func test_town_tiles_walkable() -> void:
	var w := WorldGen.generate(4242)
	for t in w.towns:
		check(w.is_walkable(t.tile), "town %s centre is walkable" % t.name)
	# Every road point should be walkable (roads become bridges over water).
	var bad := 0
	for r in w.roads:
		for p in r.points:
			if not w.is_walkable(p):
				bad += 1
	check(bad == 0, "all road waypoints walkable (%d bad)" % bad)


func test_market_prices() -> void:
	GameState.new_game(4242)
	var producer: Market = null
	var consumer: Market = null
	for m in GameState.markets.values():
		if m.is_producer("grain") and producer == null:
			producer = m
		if m.is_consumer("grain") and consumer == null:
			consumer = m
	check(producer != null and consumer != null, "world has grain producers and consumers")
	if producer and consumer:
		check(producer.buy_price("grain") < consumer.sell_price("grain"), "grain: buy at producer < sell at consumer (trade is profitable)")
	var m: Market = GameState.markets.values()[0]
	var g: String = m.goods()[0]
	var before := m.sell_price(g)
	m.apply_sell(g, 50)
	check(m.sell_price(g) <= before, "flooding a market lowers its price")
	check(m.buy_price(g) >= m.sell_price(g), "buy price never below sell price")


func test_trading() -> void:
	GameState.new_game(4242)
	var tid: String = GameState.world.towns[0].id
	var m: Market = GameState.markets[tid]
	var g := ""
	for x in m.goods():
		if m.available(x) >= 5:
			g = x
			break
	check(g != "", "town has stock to buy")
	var gold0 := GameState.gold()
	var stock0 := m.available(g)
	var n := GameState.buy(tid, g, 3)
	check(n == 3, "bought 3")
	check(GameState.cargo_qty(g) == 3, "cargo has 3")
	check(GameState.gold() < gold0, "gold spent")
	check(m.available(g) == stock0 - 3, "market stock fell")
	check(GameState.known_prices.has(tid), "prices recorded on trade")
	var sold := GameState.sell(tid, g, 10)
	check(sold == 3, "can only sell what you carry")
	check(GameState.cargo_qty(g) == 0, "cargo empty after selling")


func test_cargo_capacity() -> void:
	GameState.new_game(4242)
	var added := GameState.add_cargo("stone", 1000)  # weight 4, capacity 60
	check(added == 15, "capacity limits cargo (added %d)" % added)
	check(GameState.add_cargo("grain", 1) == 0, "full pack takes nothing more")


func test_clock() -> void:
	GameClock.set_time(12.0)
	check(GameClock.darkness() == 0.0, "noon is light")
	GameClock.set_time(23.0)
	check(GameClock.darkness() == 1.0, "11pm is dark")
	check(GameClock.phase() == "night", "11pm is night")
	var hours := [0]
	var cb := func(_d, _h): hours[0] += 1
	Events.hour_changed.connect(cb)
	GameClock.set_time(10.5)
	GameClock.skip_to_hour(7.0)
	Events.hour_changed.disconnect(cb)
	check(GameClock.day() == 2 and int(GameClock.hour_f()) == 7, "skip_to_hour wraps to next day")
	check(hours[0] == 21, "skipping fires one event per hour (%d)" % hours[0])


func test_quests_supply() -> void:
	GameState.new_game(4242)
	var qs := GameState.quests
	var found := {}
	for t in GameState.world.towns:
		for q in qs.offers_for(t.id):
			if q.template == "supply" and found.is_empty():
				found = q
	check(not found.is_empty(), "some town offers a supply quest")
	if found.is_empty():
		return
	check(qs.accept(found) == "", "accepted supply quest")
	check(not qs.can_turn_in(found, found.town_id), "can't hand in without goods")
	GameState.add_cargo(found.data.good, int(found.data.qty))
	check(qs.can_turn_in(found, found.town_id), "can hand in with goods")
	var gold0 := GameState.gold()
	check(qs.turn_in(found, found.town_id), "turned in")
	check(GameState.gold() == gold0 + int(found.reward_gold), "reward paid")
	check(GameState.cargo_qty(found.data.good) == 0, "goods consumed")


func test_quests_courier() -> void:
	GameState.new_game(4242)
	var qs := GameState.quests
	var found := {}
	for t in GameState.world.towns:
		for q in qs.offers_for(t.id):
			if q.template == "courier" and found.is_empty():
				found = q
	check(not found.is_empty(), "some town offers a courier quest")
	if found.is_empty():
		return
	check(qs.accept(found) == "", "accepted courier quest")
	check(GameState.cargo_qty("parcel") == 1, "parcel added to cargo")
	check(qs.can_turn_in(found, found.data.target), "can deliver at target")
	GameState.handle_death()
	check(qs.active.is_empty(), "dying fails the courier quest")
	# Deadline failure
	GameState.new_game(4242)
	qs = GameState.quests
	for t in GameState.world.towns:
		for q in qs.offers_for(t.id):
			if q.template == "courier" and qs.active.is_empty():
				qs.accept(q)
	GameClock.advance(float(qs.active[0].duration_hours) + 1.0)
	check(qs.active.is_empty(), "courier quest fails after deadline")
	check(GameState.cargo_qty("parcel") == 0, "parcel removed on failure")


func test_save_roundtrip() -> void:
	GameState.new_game(4242)
	var tid: String = GameState.world.towns[1].id
	GameState.buy(tid, GameState.markets[tid].goods()[0], 2)
	GameState.visited[tid] = true
	var saved: Dictionary = JSON.parse_string(JSON.stringify(GameState.to_save()))
	var gold := GameState.gold()
	var stock: Dictionary = GameState.markets[tid].stock.duplicate()
	GameState.new_game(1)
	GameState.from_save(saved)
	check(GameState.world.world_seed == 4242, "seed restored")
	check(GameState.gold() == gold, "gold restored")
	check(GameState.visited.has(tid), "visited restored")
	var same := true
	for g in stock:
		if absf(GameState.markets[tid].stock[g] - stock[g]) > 0.001:
			same = false
	check(same, "market stock restored")
	check(typeof(GameState.cargo().values()[0]) == TYPE_INT, "cargo quantities are ints after load")


func test_transport() -> void:
	GameState.new_game(4242)
	var stable_town := ""
	for t in GameState.world.towns:
		if not GameState.transports_sold_in(t.id).is_empty():
			stable_town = t.id
			break
	check(stable_town != "", "some town has a stable")
	var offer: Dictionary = GameState.transports_sold_in(stable_town)[0]
	GameState.player.gold = 0
	check(GameState.buy_transport(stable_town, offer.id) != "", "can't buy a transport without gold")
	GameState.player.gold = 5000
	var base := GameState.capacity()
	check(GameState.buy_transport(stable_town, offer.id) == "", "bought %s" % offer.id)
	check(GameState.capacity() == base + float(offer.capacity), "transport adds capacity")
	check(GameState.gold() == 5000 - int(offer.price), "paid full price")
	check(GameState.buy_transport(stable_town, offer.id) != "", "can't buy the one you own")
	var not_here := ""
	for t in Content.all("transports"):
		if not GameState.transports_sold_in(stable_town).has(t):
			not_here = t.id
	if not_here != "":
		check(GameState.buy_transport(stable_town, not_here) != "", "can't buy what this stable doesn't sell")
	GameState.add_cargo("stone", 1000)
	check(GameState.cargo_weight() > GameState.base_capacity(), "loaded beyond on-foot capacity")
	check(GameState.sell_transport() != "", "can't sell the animal while it carries the overflow")
	GameState.player.cargo = {}
	var g0 := GameState.gold()
	check(GameState.sell_transport() == "", "sold the transport")
	check(GameState.gold() == g0 + floori(int(offer.price) * 0.5), "resale at half price")
	check(GameState.transport_id() == "" and GameState.capacity() == base, "back on foot")
	check(GameState.speed_mult(false) == 1.0, "no slowdown on foot")
	GameState.player.transport = "ox_wagon"
	check(GameState.speed_mult(false) < GameState.speed_mult(true), "wagons are slower off-road")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(GameState.to_save()))
	GameState.new_game(1)
	GameState.from_save(saved)
	check(GameState.transport_id() == "ox_wagon", "transport survives a save")
	GameState.handle_death()
	check(GameState.transport_id() == "ox_wagon", "death keeps the transport")
	var old := {"version": 1, "game": {"player": {"gold": 1}}}
	check(SaveSystem._migrate(old).game.player.transport == "", "v1 saves migrate to on foot")
	var w := GameState.world
	var road_pt: Vector2i = w.roads[0].points[w.roads[0].points.size() / 2]
	check(w.is_paved(road_pt), "road tiles count as paved")


func test_sfx_fallbacks() -> void:
	for id in ["coin", "step", "swing", "hit", "hurt", "mob_die", "alert", "death", "quest_done", "quest_failed", "dawn"]:
		var s := Sfx.stream_for(id)
		check(s != null and s.get_length() > 0.02, "sound '%s' has a fallback" % id)
	var amb: AudioStreamWAV = Sfx.synth("ambience_night")
	check(amb.loop_mode == AudioStreamWAV.LOOP_FORWARD and is_equal_approx(amb.get_length(), 8.0), "night ambience is an 8 s loop")
	Sfx.play("coin")  # headless: must be a harmless no-op
