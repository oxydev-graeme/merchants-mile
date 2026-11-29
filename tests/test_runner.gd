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
	"test_building",
	"test_campfire",
	"test_storage",
	"test_market_events",
	"test_market_events_save",
	"test_pathfinding",
	"test_torch_good",
	"test_terrain_blend",
	"test_props",
	"test_mining",
	"test_towns",
	"test_tavern",
	"test_pedlars",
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


## A buildable open tile a little way out of the first town (off-road, no trees).
func _open_tile(w: WorldModel) -> Vector2i:
	var c: Vector2i = w.towns[0].tile
	for r in range(14, 40):
		for dx in range(-r, r + 1):
			for t in [c + Vector2i(dx, r), c + Vector2i(dx, -r)]:
				if GameState.build_blocker("palisade", t) in ["", "You need 1 timber."] and not w.is_override(t + Vector2i.RIGHT) \
						and w.is_walkable(t + Vector2i.RIGHT) and GameState.build_blocker("tent", t + Vector2i.RIGHT).begins_with("You need"):
					return t
	return Vector2i.MAX


func test_building() -> void:
	GameState.new_game(4242)
	var w := GameState.world
	var t := _open_tile(w)
	check(t != Vector2i.MAX, "found an open tile to build on")
	check(GameState.build_blocker("palisade", t) != "", "can't build without materials")
	check(GameState.build_blocker("palisade", w.towns[0].tile) != "", "can't build in a town")
	var road_pt: Vector2i = w.roads[0].points[w.roads[0].points.size() / 2]
	GameState.add_cargo("timber", 10)
	check(GameState.build_blocker("palisade", road_pt) != "" or w.nearest_town(w.tile_center(road_pt)).distance < 11 * w.tile_size, "walls can't block a road")
	check(GameState.build("palisade", t) == "", "built a palisade")
	check(GameState.cargo_qty("timber") == 9, "palisade cost 1 timber")
	check(GameState.build_blocker("palisade", t) != "", "can't build two things on one tile")
	check(GameState.build("campfire", t + Vector2i.RIGHT) == "", "built a campfire next to it")
	check(GameState.cargo_qty("timber") == 7, "campfire cost 2 timber")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(GameState.to_save()))
	GameState.new_game(1)
	GameState.from_save(saved)
	check(GameState.structure_at(t).get("id", "") == "palisade", "structures survive a save")
	check(GameState.is_lit(t + Vector2i.RIGHT), "fire still lit after load")
	check(GameState.dismantle(t + Vector2i.RIGHT) == "", "dismantled the campfire")
	check(GameState.cargo_qty("timber") == 8, "dismantling refunds half (1 of 2 timber)")
	check(GameState.structure_at(t + Vector2i.RIGHT).is_empty(), "campfire gone")
	var old := {"version": 2, "game": {"player": {"gold": 1, "transport": ""}}}
	check(SaveSystem._migrate(old).game.structures == [], "v2 saves migrate with no structures")


func test_campfire() -> void:
	GameState.new_game(4242)
	var w := GameState.world
	var t := _open_tile(w)
	GameClock.set_time(20.0)  # dusk of day 1
	GameState.add_cargo("timber", 2)
	GameState.build("campfire", t)
	var c := w.tile_center(t)
	check(GameState.is_lit(t), "a new fire is lit")
	check(not GameState.camp_at(c + Vector2(3 * w.tile_size, 0)).is_empty(), "3 tiles from the fire is safe")
	check(GameState.camp_at(c + Vector2(8 * w.tile_size, 0)).is_empty(), "8 tiles away is not")
	GameState.add_cargo("cloth", 3)
	GameState.add_cargo("timber", 1)
	var tent := t + Vector2i(2, 0)
	check(GameState.build("tent", tent) == "", "built a tent by the fire")
	check(GameState.rest_in_tent(tent, true) != "", "can't sleep while hunted")
	check(GameState.rest_in_tent(tent, false).begins_with("The fire won't last"), "6 hours of fuel won't last from 20:00 to 07:00")
	check(GameState.feed_fire(t) != "", "can't feed the fire without timber")
	GameState.add_cargo("timber", 5)
	check(GameState.feed_fire(t) == "", "fed the fire")
	check(is_equal_approx(GameState.fuel_hours_left(t), 12.0), "12 hours of fuel")
	GameState.player.health = 10.0
	check(GameState.rest_in_tent(tent, false) == "", "slept in the tent")
	check(is_equal_approx(GameClock.hour_f(), 7.0), "woke at 07:00")
	check(GameState.health() == GameState.health_max(), "woke fully healed")
	check(is_equal_approx(GameState.fuel_hours_left(t), 1.0), "the night burned 11 hours of fuel")
	GameClock.advance(2.0)
	check(not GameState.is_lit(t), "fire burns out")
	check(GameState.camp_at(c).is_empty(), "a dead fire is not safe")
	check(GameState.feed_fire(t) == "" and GameState.is_lit(t), "relit with more timber")
	for i in 3:
		GameState.feed_fire(t)
	check(GameState.feed_fire(t) != "", "fuel is capped at 24 hours")


func test_storage() -> void:
	GameState.new_game(4242)
	var w := GameState.world
	var t := _open_tile(w)
	GameState.player.transport = "ox_wagon"  # room to haul it all
	GameState.add_cargo("timber", 3)
	GameState.add_cargo("tools", 1)
	check(GameState.build("chest", t) == "", "built a chest")
	GameState.add_cargo("stone", 15)
	check(GameState.store(t, "stone", 10) == 10, "stored 10 stone")
	check(GameState.cargo_qty("stone") == 5 and GameState.storage_weight(t) == 40.0, "weights moved into the chest")
	GameState.add_cargo("timber", 20)
	check(GameState.store(t, "timber", 9999) == 20, "stored all timber (60 weight more)")
	GameState.add_cargo("stone", 10)
	check(GameState.store(t, "stone", 9999) == 5, "chest stops at 120 weight")
	check(GameState.dismantle(t) != "", "can't take down a full chest")
	GameState.handle_death()
	check(GameState.cargo().is_empty() and int(GameState.storage_of(t).stone) == 15, "chest contents survive death")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(GameState.to_save()))
	GameState.new_game(1)
	GameState.from_save(saved)
	check(typeof(GameState.storage_of(t).stone) == TYPE_INT and int(GameState.storage_of(t).stone) == 15, "chest contents survive a save as ints")
	check(GameState.take(t, "stone", 9999) == 15, "took all the stone back")
	check(not GameState.storage_of(t).has("stone"), "empty entries are removed")


func test_sfx_fallbacks() -> void:
	for id in ["build", "dismantle", "ignite", "chest", "coin", "step", "swing", "hit", "hurt", "mob_die", "alert", "death", "quest_done", "quest_failed", "dawn"]:
		var s := Sfx.stream_for(id)
		check(s != null and s.get_length() > 0.02, "sound '%s' has a fallback" % id)
	var amb: AudioStreamWAV = Sfx.synth("ambience_night")
	check(amb.loop_mode == AudioStreamWAV.LOOP_FORWARD and is_equal_approx(amb.get_length(), 8.0), "night ambience is an 8 s loop")
	Sfx.play("coin")  # headless: must be a harmless no-op


func _event_for(id: String) -> Dictionary:
	var me := GameState.market_events
	var def := Content.get_entry("market_events", id)
	for t in GameState.world.towns:
		if me.events_in(t.id).is_empty() and (not def.has("town_types") or def.town_types.has(str(t.type))):
			var goods := me._goods_for(def, GameState.markets[t.id])
			if not goods.is_empty():
				return {"uid": "t" + id, "id": id, "town_id": t.id, "goods": [goods[0]] if not def.get("all_goods", false) else goods,
					"start_day": GameClock.day(), "end_day": GameClock.day() + 3}
	return {}


func test_market_events() -> void:
	GameState.new_game(4242)
	var me := GameState.market_events
	check(not me.active.is_empty(), "a new game starts with some market events (%d)" % me.active.size())
	var first: Array = me.active.map(func(e): return [e.id, e.town_id, e.goods])
	GameState.new_game(4242)
	check(GameState.market_events.active.map(func(e): return [e.id, e.town_id, e.goods]) == first, "same seed gives the same starting events")
	me = GameState.market_events
	for e in me.active.duplicate():
		me.end_event(e)
	check(me.active.is_empty(), "events can be ended")

	var ev := _event_for("shortage")
	check(not ev.is_empty(), "some town fits a shortage")
	var m: Market = GameState.markets[ev.town_id]
	var g: String = ev.goods[0]
	var stock0: float = m.stock[g]
	var price0 := m.buy_price(g)
	me.start_event(ev)
	check(absf(m.stock[g] - stock0 * 0.3) < 0.01, "a shortage cuts stock at once")
	check(m.buy_price(g) > price0, "a shortage raises the price (%d -> %d)" % [price0, m.buy_price(g)])
	check(m.consumption_now(g) > float(m.consumption[g]) * 2.0, "a shortage raises consumption")
	check(me.effect_on(ev.town_id, g) == "dear", "the market row knows the good is in demand")
	check(not me.is_heard(ev), "news isn't heard until you're near")
	check(me.hear_news_at(ev.town_id).has(ev), "news is heard in the town itself")
	check(me.hear_news_at(ev.town_id).is_empty(), "news is only heard once")
	var far := ""
	for t in GameState.world.towns:
		if Vector2(t.tile).distance_to(Vector2(GameState.world.town_by_id[ev.town_id].tile)) > Content.cfg_f("market_events.news_radius_tiles", 700.0):
			far = t.id
	check(far != "", "some town is out of news range")

	var glut := _event_for("bumper_harvest")
	check(not glut.is_empty(), "some town fits a bumper harvest")
	me.start_event(glut)
	var gm: Market = GameState.markets[glut.town_id]
	check(gm.production_now(glut.goods[0]) > float(gm.production[glut.goods[0]]) * 2.0, "a glut raises production")
	check(me.effect_on(glut.town_id, glut.goods[0]) == "cheap", "a glut makes a good cheap")

	var fest := _event_for("festival")
	if not fest.is_empty():
		me.start_event(fest)
		var fm: Market = GameState.markets[fest.town_id]
		check(fm.consumption_now(fest.goods[0]) >= float(fm.consumption[fest.goods[0]]) + 2.0, "a festival adds demand even where a good isn't usually used")

	var ended: Array = []  # lambdas capture ints by value, so count in an array
	var on_end := func(e): ended.append(e)
	Events.market_event_ended.connect(on_end)
	me.on_day(int(ev.end_day), Vector2.ZERO, 0)
	check(not me.active.has(ev), "events end on their last day")
	Events.market_event_ended.disconnect(on_end)
	check(ended.size() >= 2, "ending emits market_event_ended")
	check(m.modifiers.is_empty(), "modifiers are cleared when the event ends")

	me.on_day(GameClock.day() + 10, Vector2.ZERO, 20)
	check(me.active.size() <= Content.cfg_i("market_events.max_active", 6), "never more than max_active events")
	var towns := {}
	for e in me.active:
		towns[e.town_id] = true
	check(towns.size() == me.active.size(), "one event per town at a time")
	check(me.headline(me.active[0]).find("{") < 0, "headlines are filled in: " + me.headline(me.active[0]))


func test_market_events_save() -> void:
	GameState.new_game(4242)
	var me := GameState.market_events
	for e in me.active.duplicate():
		me.end_event(e)
	var ev := _event_for("shortage")
	me.start_event(ev)
	me.hear_news_at(ev.town_id)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(GameState.to_save()))
	GameState.new_game(1)
	GameState.from_save(saved)
	me = GameState.market_events
	check(me.active.size() == 1 and me.active[0].town_id == ev.town_id, "events restored")
	check(me.is_heard(me.active[0]), "heard news restored")
	var m: Market = GameState.markets[ev.town_id]
	check(m.consumption_now(ev.goods[0]) > float(m.consumption[ev.goods[0]]), "modifiers reapplied after load")
	check(typeof(me.active[0].end_day) == TYPE_INT, "event days are ints after load")
	var old: Dictionary = SaveSystem._migrate({"version": 3, "game": {"player": {}}})
	check(int(old.version) == SaveSystem.VERSION and old.game.has("market_events"), "v3 saves migrate to v4")


## Top-left of a size x size block of open, unbuilt, non-road tiles away from towns.
func _open_block(w: WorldModel, size: int) -> Vector2i:
	var c: Vector2i = w.towns[0].tile
	for r in range(16, 60, 3):
		for dx in range(-r, r + 1, 3):
			for o in [c + Vector2i(dx, r), c + Vector2i(dx, -r), c + Vector2i(r, dx), c + Vector2i(-r, dx)]:
				var ok := true
				for y in size:
					for x in size:
						var t: Vector2i = o + Vector2i(x, y)
						if Pathfinder.blocked(t) or w.is_override(t) or GameState.build_blocker("palisade", t) not in ["", "You need 1 timber."]:
							ok = false
							break
					if not ok:
						break
				if ok:
					return o
	return Vector2i.MAX


func test_pathfinding() -> void:
	GameState.new_game(4242)
	var w := GameState.world
	var o := _open_block(w, 9)
	check(o != Vector2i.MAX, "found a 9x9 open block")
	if o == Vector2i.MAX:
		return
	var a := o + Vector2i(1, 4)
	var b := o + Vector2i(7, 4)
	check(Pathfinder.find_tiles(a, b).size() == 7, "straight path across open ground is 7 tiles")
	var feet := Vector2(0, 3)
	var straight := Pathfinder.find_path(w.tile_center(a) + feet, w.tile_center(b) + feet)
	check(straight.size() == 1, "open ground smooths to one straight leg (%d)" % straight.size())
	# A wall across the middle, open at the top.
	GameState.add_cargo("timber", 20)
	for y in range(2, 9):
		check(GameState.build("palisade", o + Vector2i(4, y)) == "", "built wall piece %d" % y)
	var tiles := Pathfinder.find_tiles(a, b)
	check(tiles.size() > 7, "path goes round the wall (%d tiles)" % tiles.size())
	check(tiles.all(func(t): return not Pathfinder.blocked(t)), "path never steps on a blocked tile")
	var pts := Pathfinder.find_path(w.tile_center(a) + feet, w.tile_center(b) + feet)
	check(pts.size() >= 2, "smoothed path has a turn (%d legs)" % pts.size())
	var prev := w.tile_center(a) + feet
	var clear := true
	for p in pts:
		clear = clear and Pathfinder.clear_line(prev, p)
		prev = p
	check(clear, "every smoothed leg is walkable for the feet box")
	check(pts[pts.size() - 1].distance_to(w.tile_center(b) + feet) < 0.5, "path ends on the clicked spot")
	# Clicking a wall walks next to it instead.
	var wall := o + Vector2i(4, 5)
	var near := Pathfinder.nearest_open(wall)
	check(near != wall and not Pathfinder.blocked(near) and Vector2(near - wall).length() <= 1.0, "clicking a wall targets the tile beside it")
	# Fully enclosed: no path.
	for d in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1)]:
		var t: Vector2i = o + Vector2i(1, 1) + d
		if GameState.structure_at(t).is_empty():
			GameState.build("palisade", t)
	check(Pathfinder.find_tiles(o + Vector2i(7, 7), o + Vector2i(1, 1)).is_empty(), "no path into a walled-in tile")
	check(Pathfinder.find_tiles(a, a + Vector2i(Pathfinder.MAX_SPAN + 5, 0)).is_empty(), "refuses goals beyond MAX_SPAN")
	# Through a town: the path routes round the market stall instead of into it.
	var c := w.tile_center(w.towns[0].tile)
	var start := c + Vector2(0, 12)
	var goal := c + Vector2(0, -40)
	var tp := Pathfinder.find_path(start, goal)
	check(tp.size() >= 2, "a path past the market stall bends round it (%d legs)" % tp.size())
	var stall := TownNode.footprint("market_stall", c + Vector2(0, -14))
	var hit := false
	var from := start
	for p in tp:
		for k in 21:
			var q: Vector2 = from.lerp(p, k / 20.0) + Vector2(0, -3)
			hit = hit or Rect2(q - Pathfinder.FEET_HALF + Vector2(0.5, 0.5), Pathfinder.FEET_HALF * 2.0 - Vector2.ONE).intersects(stall)
		from = p
	check(not hit, "the town path never walks through the stall")


func test_torch_good() -> void:
	GameState.new_game(4242)
	var torch := Content.get_entry("goods", "torch")
	check(not torch.is_empty() and bool(torch.get("tradeable", true)), "torches are a tradeable good")
	var sold := 0
	for tid in GameState.markets:
		if GameState.markets[tid].goods().has("torch"):
			sold += 1
	check(sold == GameState.markets.size(), "every market stocks torches")
	GameState.player.torch_lit = true
	var saved: Dictionary = JSON.parse_string(JSON.stringify(GameState.to_save()))
	GameState.new_game(1)
	GameState.from_save(saved)
	check(bool(GameState.player.get("torch_lit", false)), "holding a torch survives a save")


func test_terrain_blend() -> void:
	check(TerrainBlend.shape_count() == 47, "47 distinct edge/corner shapes (%d)" % TerrainBlend.shape_count())
	var seen := {}
	var unique := true
	for i in Content.ids("tiles").size():
		var p := TerrainBlend.priority(i)
		if p >= 0:
			unique = unique and not seen.has(p)
			seen[p] = true
	check(unique, "blend priorities are unique")
	check(TerrainBlend.priority(Content.index_of("tiles", "bridge")) < 0, "bridges don't blend")
	check(TerrainBlend.priority(Content.index_of("tiles", "tree")) < 0, "object tiles don't blend")
	# Shapes: an empty mask draws nothing, an edge covers its border row, corners stay round.
	var ts := 16
	var empty := TerrainBlend.mask_image(0, 0, ts)
	check(empty.get_pixel(0, 0).a == 0.0 and empty.get_pixel(8, 8).a == 0.0, "empty mask is clear")
	var top := TerrainBlend.mask_image(TerrainBlend.N, 0, ts)
	var row_full := true
	for x in ts:
		row_full = row_full and top.get_pixel(x, 0).a > 0.0
	check(row_full, "north edge covers the top row")
	check(top.get_pixel(8, ts - 1).a == 0.0, "north edge leaves the bottom clear")
	var corner := TerrainBlend.mask_image(TerrainBlend.NW, 0, ts)
	check(corner.get_pixel(0, 0).a > 0.0 and corner.get_pixel(ts - 1, 0).a == 0.0, "outer corner is a small blob")
	# Placement: deterministic, inside the chunk, only lower ground under a higher overlay.
	var w := WorldGen.generate(777)
	var t0: Dictionary = w.towns[0]
	var c := w.chunk_of_tile(t0.tile)
	var t := Time.get_ticks_usec()
	var a := TerrainBlend.chunk_overlays(w, c, 3)
	var us := Time.get_ticks_usec() - t
	print("  chunk_overlays: %d overlays in %.1f ms" % [a.size() / 5, us / 1000.0])
	check(a == TerrainBlend.chunk_overlays(w, c, 3), "overlays are deterministic")
	check(a.size() > 0, "a town chunk has some edges")
	var ok := true
	var cs := w.chunk_size
	var bridge := Content.index_of("tiles", "bridge")
	for j in range(0, a.size(), 5):
		var x := a[j]
		var y := a[j + 1]
		ok = ok and x >= c.x * cs and x < (c.x + 1) * cs and y >= c.y * cs and y < (c.y + 1) * cs
		ok = ok and a[j + 2] >= 0 and a[j + 2] < 3 and a[j + 3] < 47 * 4
		ok = ok and w.ground_at(x, y) != bridge
	check(ok, "overlays sit in their chunk on valid layers and shapes, never on bridges")


func test_props() -> void:
	var w := WorldGen.generate(777)
	var forest := Content.index_of("biomes", "forest")
	var c := Console.find_biome(w, Vector2i(w.size_chunks / 2, w.size_chunks / 2), forest)
	check(c != Vector2i.MAX, "a forest exists")
	var props := 0
	var trunks := 0
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			for p in w.chunk_props(c + Vector2i(dx, dy)):
				props += 1
				var t: Vector2i = p.anchor
				check(not w.is_walkable(t), "a prop's footprint blocks walking")
				# Every trunk keeps a free ring wide enough to walk round (no prop on its 8 neighbours).
				for oy in range(-1, 2):
					for ox in range(-1, 2):
						if (ox != 0 or oy != 0) and not w.prop_covering(t + Vector2i(ox, oy)).is_empty():
							trunks += 1
	print("  forest props in 3x3 chunks: ", props)
	check(props > 120, "forests are thick with big trees (%d in 9 chunks)" % props)
	check(trunks == 0, "no two props touch (%d touching)" % trunks)
	check(w.chunk_props(c) == WorldGen.generate(777).chunk_props(c), "props are deterministic")
	# Mining a prop away: it's gone and its tiles are walkable again.
	var p0: Dictionary = w.chunk_props(c)[0]
	w.removed[p0.anchor] = true
	w.invalidate_props(p0.anchor)
	check(w.prop_covering(p0.anchor).is_empty(), "a removed prop is gone")
	# Clumps: rock density in hills varies a lot from place to place.
	var hills := Content.index_of("biomes", "hills")
	var hc := Console.find_biome(w, c, hills)
	var counts: Array[int] = []
	for i in 6:
		var n := 0
		var o := hc * w.chunk_size + Vector2i(i * 5 - 15, i * 3 - 9)
		for y in 8:
			for x in 8:
				if w.base_object_at(o.x + x, o.y + y) >= 0:
					n += 1
		counts.append(n)
	check(counts.max() >= counts.min() * 3 + 3, "rocks come in clumps, not evenly (%s)" % [counts])


func test_mining() -> void:
	GameState.new_game(777)
	var w := GameState.world
	var hc := Console.find_biome(w, Vector2i(w.size_chunks / 2, w.size_chunks / 2), Content.index_of("biomes", "hills"))
	var boulder: Dictionary = {}
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			for p in w.chunk_props(hc + Vector2i(dx, dy)):
				if boulder.is_empty() and str(Content.entry_at("props", int(p.prop)).id) == "boulder":
					boulder = p
	check(not boulder.is_empty(), "hills have boulders")
	var a: Vector2i = boulder.anchor
	var stand := w.tile_center(a + Vector2i(0, 1)) + Vector2(0, 2)  # just south of it, facing up
	var m := Mining.target(stand, Vector2.UP)
	check(not m.is_empty() and m.key == a, "standing below a boulder targets it")
	check(Mining.strike(m).begins_with("You need a pickaxe"), "no pickaxe: can't mine")
	GameState.add_cargo("pickaxe", 1)
	var hits := int(Content.get_entry("props", "boulder").mine.hits)
	var msg := ""
	for i in hits:
		msg = Mining.strike(Mining.target(stand, Vector2.UP))
	check(msg.begins_with("You break the boulder"), "boulder breaks after %d hits: %s" % [hits, msg])
	check(GameState.cargo_qty("stone") >= 3, "breaking a boulder gives stone")
	check(w.prop_covering(a).is_empty() and w.is_walkable(a), "the boulder is gone and its tiles are walkable")
	var data := GameState.to_save()
	check(data.mined.size() == 1, "mined tiles are saved")
	GameState.from_save(JSON.parse_string(JSON.stringify(data)))
	check(GameState.world.prop_covering(a).is_empty(), "a mined boulder stays gone after loading")
	# A small rock (object tile) too.
	var rock := Vector2i.MAX
	var rock_ti := Content.index_of("tiles", "rock")
	for y in range(hc.y * 16 - 40, hc.y * 16 + 40):
		for x in range(hc.x * 16 - 40, hc.x * 16 + 40):
			if rock == Vector2i.MAX and GameState.world.base_object_at(x, y) == rock_ti and not GameState.world.is_override(Vector2i(x, y)):
				rock = Vector2i(x, y)
	check(rock != Vector2i.MAX, "hills have small rocks")
	var rm := Mining.at_tile(rock)
	for i in int(rm.def.hits):
		msg = Mining.strike(rm)
	check(msg.begins_with("You break the rock"), "a rock breaks: " + msg)
	check(GameState.world.is_walkable(rock) and GameState.world.base_object_at(rock.x, rock.y) == -1, "the rock is gone")


func test_towns() -> void:
	var w := WorldGen.generate(777)
	var street := Content.index_of("tiles", "street")
	var total := 0
	for t in w.towns:
		var lay: Dictionary = t.layout
		total += lay.buildings.size()
		var ids: Array = lay.buildings.map(func(b): return str(b[0]))
		check(ids.has("market_stall") and ids.has("notice_board"), "%s has a market and notice board" % t.name)
		check(lay.buildings.size() >= 8, "%s has a proper number of buildings (%d)" % [t.name, lay.buildings.size()])
		check(not lay.arms.is_empty(), "%s has at least one street" % t.name)
		var arm: Dictionary = lay.arms[0]
		var mid := w.tile_of(w.tile_center(t.tile) + (arm.from as Vector2).lerp(arm.to, 0.5))
		check(w.tile_at(mid.x, mid.y) == street, "%s's street is paved" % t.name)
		# Lamps are spread out: no two closer than half the spacing.
		var lamps: Array = lay.lamps
		var close := 0
		for i in lamps.size():
			for j in range(i + 1, lamps.size()):
				if (lamps[i] as Vector2).distance_to(lamps[j]) < Content.cfg_f("towns.lamp_spacing_tiles", 8.0) * w.tile_size * 0.5:
					close += 1
		check(close == 0, "%s's lamps are spaced out" % t.name)
		# No building stands on a road, street or water.
		var bad := 0
		for b in lay.buildings:
			var foot := w.tile_of(w.tile_center(t.tile) + (b[1] as Vector2) + Vector2(0, -2))
			var id := str(Content.entry_at("tiles", w.tile_at(foot.x, foot.y)).id)
			if ["road", "street", "town_floor", "water", "bridge"].has(id) and not ["market_stall", "notice_board", "well"].has(str(b[0])):
				bad += 1
		check(bad == 0, "%s's buildings stand on clear ground (%d don't)" % [t.name, bad])
		check(w.town_radius_px(t) > 10 * w.tile_size, "%s's safe zone covers its streets" % t.name)
	print("  buildings in all towns: ", total)
	check(WorldGen.generate(777).towns[0].layout.buildings == w.towns[0].layout.buildings, "layouts are deterministic")


func test_tavern() -> void:
	GameState.new_game(777)
	var tid: String = GameState.world.towns[0].id
	GameState.player.gold = 100
	var heard_before := GameState.market_events.heard.size()
	var known_before := GameState.known_prices.size()
	var lines: Array[String] = []
	for i in 3:
		lines.append(Tavern.drink(tid))
	check(GameState.gold() == 100 - 3 * Content.cfg_i("tavern.drink_cost", 3), "drinks cost gold")
	check(GameState.market_events.heard.size() > heard_before or GameState.known_prices.size() > known_before, "rumours tell you something: %s" % [lines])
	check(Tavern.rumours_left() == 0, "three rumours a day")
	check(Tavern.drink(tid).begins_with("You nurse"), "then nobody has anything new")
	GameState.player.gold = 0
	check(Tavern.drink(tid).begins_with("You can't afford"), "no gold, no drink")


func test_pedlars() -> void:
	GameState.new_game(777)
	Pedlars.reset()
	check(Pedlars.count() > 0, "the world has pedlars")
	var w := GameState.world
	var a := Pedlars.state(0, 100.0)
	check(a == Pedlars.state(0, 100.0), "a pedlar's whereabouts depend only on the clock")
	Pedlars.reset()
	check(a.pos == Pedlars.state(0, 100.0).pos, "...even without the resume cache")
	# Over a few days each pedlar walks somewhere and stays on land.
	var moved := 0
	var wet := 0
	for i in Pedlars.count():
		var p0: Vector2 = Pedlars.state(i, 10.0).pos
		var p1: Vector2 = Pedlars.state(i, 80.0).pos
		if p0.distance_to(p1) > 100.0:
			moved += 1
		for h in range(0, 200, 7):
			var st := Pedlars.state(i, float(h))
			if not st.resting and not w.is_paved(w.tile_of(st.pos)) and not w.is_walkable(w.tile_of(st.pos)):
				wet += 1
	check(moved >= Pedlars.count() / 2, "pedlars travel (%d of %d moved)" % [moved, Pedlars.count()])
	check(wet == 0, "pedlars keep to walkable ground (%d samples off it)" % wet)
	# Trading.
	var st := Pedlars.state(1, 50.0)
	var stock := Pedlars.stock(1, int(st.leg), str(st.from))
	check(not stock.is_empty(), "pedlars carry goods")
	var g: String = stock.keys()[0]
	GameState.player.gold = 1000
	GameState.player.cargo = {}
	check(Pedlars.buy_from(1, st, g) == "", "buy from a pedlar")
	check(GameState.cargo_qty(g) == 1 and GameState.gold() == 1000 - int(stock[g].price), "...it costs their price")
	check(int(Pedlars.stock(1, int(st.leg), str(st.from)).get(g, {"qty": 0}).qty) == int(stock[g].qty) - 1, "...and they have one fewer")
	var gold := GameState.gold()
	check(Pedlars.sell_to(1, st, g) == "", "sell to a pedlar")
	check(GameState.gold() == gold + Pedlars.offer(g, str(st.to)), "...for their offer")
