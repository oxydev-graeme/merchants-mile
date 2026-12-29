extends Node
## Headless test suite. Run: tools/test.sh  (or godot --headless --path . res://tests/test_runner.tscn)
## Exit code 0 = all passed. Add a test: write a func test_<name>() and add it to TESTS.

const TESTS := [
	"test_content_valid",
	"test_world_deterministic",
	"test_world_connected",
	"test_town_tiles_walkable",
	"test_market_prices",
	"test_accounts",
	"test_accounts_paging",
	"test_guidance",
	"test_trading",
	"test_cargo_capacity",
	"test_transport",
	"test_sfx_fallbacks",
	"test_clock",
	"test_quests_supply",
	"test_automatic_supplies",
	"test_async_save",
	"test_combat_timing",
	"test_quests_courier",
	"test_save_roundtrip",
	"test_save_slots",
	"test_building",
	"test_campfire",
	"test_storage",
	"test_market_events",
	"test_market_events_save",
	"test_pathfinding",
	"test_torch_good",
	"test_terrain_blend",
	"test_hartbridge",
	"test_woodland_art",
	"test_scenery",
	"test_props",
	"test_mining",
	"test_towns",
	"test_tavern",
	"test_pedlars",
	"test_expeditions",
	"test_company",
	"test_home",
	"test_almanac",
	"test_living_world",
	"test_scythe",
	"test_ground_items",
	"test_foraging",
	"test_buy_sell_all",
	"test_market_depth",
	"test_paid_and_quotes",
	"test_road_margin",
	"test_service_doors",
	"test_slip_between_rocks",
	"test_price_staleness",
	"test_event_quests",
	"test_standing",
	"test_growth_layout",
	"test_prosperity",
	"test_workshops",
	"test_settlement",
	"test_community",
	"test_personal_stories",
	"test_promises",
	"test_traders",
	"test_wild_finds",
	"test_sites",
	"test_bounty",
	"test_snow_camera",
	"test_weather",
	"test_perishables",
	"test_tolls",
	"test_fog",
	"test_smugglers",
	"test_danger",
	"test_gear",
	"test_regrow",
	"test_town_services",
	"test_errands",
	"test_map_zoom",
	"test_route_sim",
	"test_pikebridge",
	"test_sea",
]

var _failures := 0
var _checks := 0


func _ready() -> void:
	await get_tree().process_frame
	var only := OS.get_cmdline_user_args()
	for requested in only:
		if not TESTS.has(requested):
			push_error("Unknown test: " + requested)
			get_tree().quit(1)
			return
	for t in TESTS:
		if not only.is_empty() and not only.has(t):
			continue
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
		if not t.get("island", false):  # islands are reached by sea (SeaLanes)
			roots[find.call(t.id)] = true
	check(roots.size() == 1, "all mainland towns connected by roads (%d groups)" % roots.size())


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


func test_accounts() -> void:
	GameState.new_game(4242)
	var tid := str(GameState.player.last_town)
	var m: Market = GameState.markets[tid]
	m.stock.cloth = 100.0
	GameState.player.gold = 10000
	GameClock.set_time(32.5)
	var before := GameState.gold()
	check(GameState.buy(tid, "cloth", 3) == 3, "accounted purchase")
	var cost := before - GameState.gold()
	var initial := GameState.to_save()
	var purchase: Dictionary = GameState.accounts.back()
	check(purchase.amount == -cost and purchase.time == 1950 and purchase.place == tid, "purchase time and location")
	check(GameState.sell(tid, "cloth", 3) == 3, "accounted sale")
	var sale: Dictionary = GameState.accounts[1]
	check(sale.good == "cloth" and sale.qty == 3 and sale.margin == sale.amount - cost, "sale margin and cargo")
	check(initial.accounts.size() == 1, "save snapshot retains original history")
	var snap: Dictionary = JSON.parse_string(JSON.stringify(GameState.to_save()))
	GameState.from_save(snap)
	check(GameState.accounts[1].margin == sale.margin, "accounts round trip")
	var old := SaveSystem._migrate({"version": 13, "game": {}})
	check(old.game.accounts.is_empty(), "older saves start with empty history")


func test_accounts_paging() -> void:
	GameState.new_game(4242)
	var town := str(GameState.player.last_town)
	for i in range(25):
		GameState.record_gold(-40, "Bought", town, "cloth", 2)
	GameState.record_gold(50, "Sold", town, "cloth", 2, 10)
	var page := preload("res://src/ui/accounts_page.gd").new()
	add_child(page)
	page._turn(1)
	check(page._page == 1 and page._rows.size() == 26, "older page keeps all matches")
	check(page._total.contains("Net cash -950"), "total includes both pages")
	var activity := page.get_child(0).get_child(1) as OptionButton
	activity.item_selected.emit(4)
	check(page._page == 0 and page._rows.size() == 1, "sales filter resets pagination")
	check(page._total.contains("Net cash +50") and page._total.contains("margin +10"), "sales totals refresh")
	activity.item_selected.emit(0)
	check(page._rows.size() == 26 and page._total.contains("Net cash -950"), "clearing filter restores totals")
	page.free()


func test_guidance() -> void:
	GameState.new_game(4242)
	check(GameState.accounts.is_empty(), "new game clears history")
	check(Legacies.objective(Vector2.ZERO).text.contains("Salt Road"), "starter direction")
	check(Legacies.begin() == "", "start guided journey")
	GameState.current_town_id = ""
	var goal := Legacies.objective(Vector2.ZERO)
	check(goal.town == Legacies.destination() and goal.text.contains("M then L"), "map guidance")
	GameState.current_town_id = Legacies.destination()
	check(Legacies.objective(goal.pos).text.contains("here"), "local guidance")
	GameState.player.tracking = "off"
	check(Legacies.objective(goal.pos).is_empty(), "disable guidance")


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


func test_automatic_supplies() -> void:
	GameState.new_game(4242)
	GameState.market_events = MarketEvents.new()
	var tid := str(GameState.player.last_town)
	var qs := GameState.quests
	var q := {"town_id": tid, "template": "supply", "title": "14 cloth", "state": "offer",
		"reward_gold": 999, "duration_hours": 24, "data": {"good": "cloth", "qty": 14}}
	var second := q.duplicate(true)
	second.title = "Another 14 cloth"
	qs.offers[tid] = {"day": GameClock.day(), "list": [q, second]}
	GameState.add_cargo("cloth", 17)
	var before := GameState.gold()
	GameState.sell(tid, "cloth", 5)
	check(int(q.data.sold) == 5 and qs.active.is_empty(), "partial sale does not force acceptance")
	qs.from_save(JSON.parse_string(JSON.stringify(qs.to_save())))
	GameState.sell(tid, "cloth", 9)
	check(GameState.gold() == before + 999 and GameState.cargo_qty("cloth") == 3, "14 cloth paid once with spare cargo intact")
	check(qs.offers_for(tid).size() == 1 and GameState.stats.quests_done == 1, "one sale completes only one notice")
	qs.from_save(JSON.parse_string(JSON.stringify(qs.to_save())))
	var left: Dictionary = qs.offers_for(tid)[0]
	check(not left.data.has("sold") and qs.accept(left) == "", "no repeated board after reload")
	GameState.sell(tid, "cloth", 3)
	GameState.add_cargo("cloth", 11)
	check(qs.turn_in(left, tid) and GameState.cargo_qty("cloth") == 0, "accepted notice uses remaining cargo")
	check(not qs.turn_in(left, tid), "cannot claim twice")
	var local := {"town_id": tid, "template": "supply", "title": "2 grain", "state": "offer",
		"reward_gold": 50, "duration_hours": 24, "data": {"good": "grain", "qty": 2}}
	qs.accept(local)
	GameState.markets[tid].stock.grain = 20
	GameState.buy(tid, "grain", 2)
	check(not qs.can_turn_in(local, tid), "local purchases cannot fill their own notice")
	GameState.add_cargo("grain", 1)
	GameState.sell(tid, "grain", 3)
	check(int(local.data.sold) == 1, "mixed sale credits only net deliveries")
	GameState.add_cargo("grain", 1)
	check(qs.turn_in(local, tid), "remaining delivery after returns")


func test_combat_timing() -> void:
	GameState.new_game(777)
	var town: Dictionary = GameState.world.towns[0]
	var base: Rect2 = TownNode.footprints(town)[0]
	var stuck := base.get_center() - Player.FEET_OFFSET
	check(Pathfinder.restore_position(stuck) != stuck, "saved feet moved out of changed building")
	var player := Player.new()
	player.position = GameState.world.tile_center(town.tile) + Vector2(1000, 0)
	add_child(player)
	var mob := Mob.new()
	mob.setup("wolf", 1)
	mob.position = player.position + Vector2(10, 0)
	add_child(mob)
	mob.state = Mob.State.CHASE
	var hp := GameState.health()
	mob._physics_process(0.01)
	check(mob._windup > 0 and GameState.health() == hp, "wolf warns before hitting")
	player.position += Vector2(60, 0)
	mob._physics_process(0.5)
	check(GameState.health() == hp, "leaving the attack arc avoids the hit")
	player.facing = Vector2.RIGHT
	mob.position = player.position + Vector2(10, 0)
	mob.hp = 100.0
	player.attack()
	var first := 100.0 - mob.hp
	player._attack_cd = 0
	player.attack()
	player._attack_cd = 0
	var before := mob.hp
	player.attack()
	check(first > 0 and before - mob.hp > first and player._chain == 0, "third connected hit deals extra damage")
	mob.free()
	player.free()


func test_async_save() -> void:
	GameState.new_game(4242)
	var old := SaveSystem.save_path
	SaveSystem.save_path = "user://test_autosave_queue.json"
	var pos := Vector2(42, 73)
	SaveSystem.autosave(pos)
	GameState.player.gold = 101
	SaveSystem.autosave(pos)
	GameState.player.gold = 102
	SaveSystem.autosave(pos)
	GameState.player.gold = 103
	check(SaveSystem._writer != null, "background writer launched")
	SaveSystem.flush_pending()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SaveSystem.save_path))
	check(int(data.game.player.gold) == 102, "newest queued snapshot committed and isolated")
	SaveSystem.autosave(pos)
	GameState.player.gold = 104
	check(SaveSystem.save_game(pos, false), "manual save after queued write")
	data = JSON.parse_string(FileAccess.get_file_as_string(SaveSystem.save_path))
	check(int(data.game.player.gold) == 104, "manual save wins")
	SaveSystem.save_path = old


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


func test_market_depth() -> void:
	GameState.new_game(4242)
	var m: Market = GameState.markets.values()[0]
	var g: String = m.goods()[0]
	var depth := Content.cfg_f("economy.market_depth", 1.0)
	check(depth > 1.0, "markets are deeper than one unit per step (depth %s)" % depth)
	check(absf(m.target[g] - float(Content.get_entry("goods", g).get("target_stock", Content.cfg_f("economy.default_target_stock", 30.0))) * depth) < 0.001, "target stock scales with depth")
	# A depth-d market at stock s prices like a depth-1 market at s/d: town gaps are unchanged.
	var s0: float = m.stock[g]
	var shallow := absf(m.price_at(g, s0) - float(Content.get_entry("goods", g).base_price) * clampf(pow(m.target[g] / depth / maxf(s0 / depth, 1.0), Content.cfg_f("economy.elasticity", 0.9)), Content.cfg_f("economy.min_mult", 0.35), Content.cfg_f("economy.max_mult", 3.0)))
	check(shallow < 0.001, "depth leaves the settled price where it was")
	var saved: Dictionary = m.to_save()
	check(absf(float(saved.stock[g]) - s0 / depth) < 0.001, "stock is saved per unit of depth")
	m.stock[g] = 0.0
	m.from_save(saved)
	check(absf(m.stock[g] - s0) < 0.001, "and loads back to the same stock")
	# A typical haul of 20 grain from a producer to a consumer still pays.
	var prod: Market = null
	var cons: Market = null
	for mk in GameState.markets.values():
		if mk.is_producer("grain") and prod == null:
			prod = mk
		if mk.is_consumer("grain") and cons == null:
			cons = mk
	if prod and cons:
		GameState.player.gold = 100000
		GameState.player.transport = "hand_cart"
		var cost_before := GameState.gold()
		var n := GameState.buy(prod.town_id, "grain", 20)
		var spent := cost_before - GameState.gold()
		var q := GameState.quote_sell(cons.town_id, "grain", n)
		check(n == 20 and int(q.total) > spent, "20 grain hauled producer to consumer pays (%d for %d)" % [int(q.total), spent])


func test_paid_and_quotes() -> void:
	GameState.new_game(777)
	var tid: String = GameState.world.towns[0].id
	var m: Market = GameState.markets[tid]
	GameState.player.gold = 100000
	GameState.player.transport = "hand_cart"
	var g := "grain"
	var q := GameState.quote_buy(tid, g, 12)
	var gold0 := GameState.gold()
	var stock0: float = m.stock[g]
	check(int(q.n) == 12 and absf(m.stock[g] - stock0) < 0.001 and GameState.gold() == gold0, "a quote changes nothing")
	var n := GameState.buy(tid, g, 12)
	check(n == int(q.n) and gold0 - GameState.gold() == int(q.total), "the buy quote matches the buy (%d for %d)" % [n, int(q.total)])
	check(absf(GameState.paid_avg(g) * n - float(q.total)) < 0.01, "average paid is the total over the units (%.2f)" % GameState.paid_avg(g))
	GameState.add_cargo(g, 3)
	check(absf(GameState.paid_avg(g) * n - float(q.total)) < 0.01, "goods found or made don't change the average paid")
	var qs := GameState.quote_sell(tid, g, 9999)
	var got := GameState.gold()
	var sold := GameState.sell(tid, g, 9999)
	check(sold == int(qs.n) and GameState.gold() - got == int(qs.total), "the sell quote matches the sell")
	check(GameState.paid_avg(g) == 0.0 and not GameState.player.paid.has(g), "selling the last one forgets the price paid")
	# All stops at cost: buy here, then try to sell straight back (the spread makes that a loss).
	GameState.buy(tid, g, 10)
	var qa := GameState.quote_sell(tid, g, 9999, true)
	check(int(qa.n) == 0, "selling straight back is below cost, so All sells none")
	check(GameState.sell(tid, g, 9999, true) == 0 and GameState.cargo_qty(g) == 10, "and All leaves them in the pack")
	check(GameState.sell(tid, g, 9999) == 10, "plain sell still sells the lot")
	GameState.buy(tid, g, 5)
	GameState.handle_death()
	check(GameState.player.paid.is_empty(), "death clears what you paid")
	var src := FileAccess.get_file_as_string("res://src/ui/trade_window.gd")
	check(src.contains("quote_buy") and src.contains("quote_sell") and src.contains("9999, true"), "Max and All show their totals and All stops at cost")


func test_road_margin() -> void:
	GameState.new_game(4242)
	var w := GameState.world
	# Find a road tile with open ground straight beside it.
	var found := false
	for c in w.overrides:
		for t in w.overrides[c]:
			var tt: Vector2i = t
			if found or not w.is_paved(tt) or w.is_paved(tt + Vector2i(0, 1)) or w.is_paved(tt + Vector2i(0, 2)) or w.is_paved(tt + Vector2i(1, 1)) or w.is_paved(tt + Vector2i(-1, 1)):
				continue
			found = true
			var edge := w.tile_center(tt) + Vector2(0, w.tile_size * 0.5)  # the drawn edge
			var m := Content.cfg_f("player.road_margin_px", 12.0)
			check(w.is_paved_near(edge + Vector2(0, m - 2.0), m), "just off the road edge still counts as road")
			check(not w.is_paved_near(edge + Vector2(0, m + 2.0), m), "further off does not")
			check(not w.is_paved_near(edge + Vector2(0, 4.0), 0.0), "with no margin, the drawn edge is the limit")
		if found:
			break
	check(found, "found a road edge to test")


func test_service_doors() -> void:
	GameState.new_game(4242)
	var w := GameState.world
	var total := 0
	var bad: Array = []
	for t in w.towns:
		var c := w.tile_center(t.tile)
		for sv in TownNode.services(t):
			var r: Rect2 = sv.rect
			var door := TownNode.door_of(r)
			for from in [c + Vector2(0, 60), c + Vector2(-90, 0), c + Vector2(90, 0)]:
				var path := Pathfinder.find_path(from, door)
				if path.is_empty():
					continue
				total += 1
				var end: Vector2 = path[path.size() - 1]
				if str(TownNode.service_near(t, end).get("tab", "")) != str(sv.tab):
					bad.append("%s %s" % [t.name, sv.tab])
	check(total > 50, "walked to every town building's door (%d paths)" % total)
	check(bad.is_empty(), "every door you walk to is close enough to use, and uses that building (%s)" % str(bad.slice(0, 5)))


func test_slip_between_rocks() -> void:
	var ts := TilePalette.build()
	var src := ts.get_source(0) as TileSetAtlasSource
	var ids := Content.ids("tiles")
	var poly := func(id: String) -> PackedVector2Array:
		return src.get_tile_data(Vector2i(0, ids.find(id)), 0).get_collision_polygon_points(0, 0)
	var rock: PackedVector2Array = poly.call("rock")
	var water: PackedVector2Array = poly.call("water")
	check(water.size() == 4, "water keeps a full-tile square")
	check(rock.size() == 8, "a rock has a smaller octagon")
	# Two rocks touching at a corner: the gap across the diagonal must fit the player's box.
	var t := float(ts.tile_size.x)  # polygons are in atlas px (HD density)
	var n := Vector2(1, 1).normalized()
	var reach := -INF
	for p in rock:
		reach = maxf(reach, p.dot(n))
	var gap := Vector2(t, t).dot(n) - 2.0 * reach
	var scale := t / Content.cfg_i("world.tile_size", 16)
	var player_w := Player.FEET_SIZE.dot(n) * scale
	check(gap > player_w + 0.5, "the player fits between rocks touching at a corner (gap %.1f, needs %.1f)" % [gap, player_w])

	# The shared edge between side-by-side cells needs room for the full width of the feet.
	var bush: PackedVector2Array = poly.call("berry_bush")
	var rock_right := rock[0].x
	var bush_left := bush[0].x
	for p in rock:
		rock_right = maxf(rock_right, p.x)
	for p in bush:
		bush_left = minf(bush_left, p.x)
	var side_gap := t + bush_left - rock_right
	check(side_gap > Player.FEET_SIZE.x * scale + 0.5, "the player fits between an adjacent rock and bush")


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


func test_save_slots() -> void:
	var old_prefix := SaveSystem.slot_prefix
	var old_slot := SaveSystem.slot
	SaveSystem.slot_prefix = "user://test_slot_"
	for n in range(1, SaveSystem.MAX_SLOTS + 1):
		SaveSystem.delete_slot(n)
	check(not SaveSystem.has_any_save() and SaveSystem.free_slot() == 1, "no saves: slot 1 is free")
	GameState.new_game(4242)
	SaveSystem.use_slot(1)
	check(SaveSystem.save_game(Vector2.ZERO, false), "saved to slot 1")
	var gold1 := GameState.gold()
	GameState.new_game(777)
	GameState.add_gold(55)
	SaveSystem.use_slot(SaveSystem.free_slot())
	check(SaveSystem.slot == 2, "a second world goes into slot 2")
	check(SaveSystem.save_game(Vector2.ZERO, false), "saved to slot 2")
	check(SaveSystem.latest_slot() > 0 and SaveSystem.free_slot() == 3, "two slots used, slot 3 free")
	var info := SaveSystem.slot_info(2)
	check(bool(info.used) and int(info.gold) == gold1 + 55 and int(info.seed) == 777 and int(info.day) >= 1, "slot info reads gold, seed and day")
	check(str(info.town) != "", "slot info names the town")
	check(SaveSlotsPanel.describe(info).begins_with("Slot 2  ·  "), "slot line reads well")
	check(not bool(SaveSystem.slot_info(5).used), "an empty slot reads as empty")
	SaveSystem.use_slot(1)
	check(SaveSystem.load_game() and GameState.world.world_seed == 4242 and GameState.gold() == gold1, "slot 1 loads its own world")
	SaveSystem.use_slot(2)
	check(SaveSystem.load_game() and GameState.world.world_seed == 777, "slot 2 loads its own world")
	SaveSystem.delete_slot(1)
	check(not SaveSystem.slot_used(1) and SaveSystem.latest_slot() == 2, "deleting a slot leaves the others")
	SaveSystem.delete_slot(2)
	SaveSystem.slot_prefix = old_prefix
	SaveSystem.use_slot(old_slot)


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
	var fire := StructureNode.new()
	fire.setup(t, w)
	add_child(fire)
	check(fire._flame.visible and fire._light.energy > 0, "lit fire animates with installed art")
	var frame := fire._flame.frame
	fire._process(0.2)
	check(fire._flame.frame > frame, "flame animation advances")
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
	fire._process(0.1)
	check(not fire._flame.visible and fire._light.energy == 0, "spent fire stops glowing")
	check(GameState.camp_at(c).is_empty(), "a dead fire is not safe")
	check(GameState.feed_fire(t) == "" and GameState.is_lit(t), "relit with more timber")
	fire._process(0.1)
	check(fire._flame.visible and fire._light.energy > 0, "feeding restarts flames")
	fire.free()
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
	for id in ["build", "dismantle", "ignite", "chest", "coin", "step", "swing", "hit", "hurt", "mob_die", "alert", "death", "quest_done", "quest_failed", "dawn", "chip", "rubble", "chop", "creak", "thud", "pickup"]:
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
	var feet := -Player.FEET_OFFSET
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
			var q: Vector2 = from.lerp(p, k / 20.0) + Player.FEET_OFFSET
			hit = hit or Rect2(q - Player.FEET_SIZE / 2.0, Player.FEET_SIZE).intersects(stall)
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


func test_hartbridge() -> void:
	GameState.new_game(4242)
	var w := GameState.world
	var manager := ChunkManager.new()
	manager.setup(w)
	add_child(manager)
	# The two western chunks previously lost scenery colliders in Godot's polygon merge.
	manager.update_center(Ports.quay_px("harb_0"), true)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var space := manager.get_world_2d().direct_space_state
	var query := PhysicsPointQueryParameters2D.new()
	query.collision_mask = 1
	var solids := 0
	var mismatches := 0
	for c in manager._loaded:
		var cells := w.chunk_tiles(c)
		for i in w.chunk_size * w.chunk_size:
			var tile: Vector2i = c * w.chunk_size + Vector2i(i % w.chunk_size, i / w.chunk_size)
			query.position = w.tile_center(tile)
			var hits := space.intersect_point(query)
			var blocked: bool = not w.tile_walkable(cells[0][i]) or (cells[1][i] >= 0 and not w.tile_walkable(cells[1][i]))
			if cells[1][i] >= 0 and not w.tile_walkable(cells[1][i]):
				solids += 1
			if blocked == hits.is_empty():
				mismatches += 1
	check(solids > 0 and manager._loaded.has(Vector2i(127, 170)) and manager._loaded.has(Vector2i(127, 171)), "Hartbridge scenery fixture loaded")
	check(mismatches == 0, "Hartbridge tile physics matches terrain (%d mismatches, %d solid objects)" % [mismatches, solids])
	manager.free()


func test_woodland_art() -> void:
	for id: String in ["pine", "tree_large", "crag"]:
		var entry := Content.get_entry("props", id)
		var size := Vector2(entry["size"][0], entry["size"][1])
		var sheet := Visuals.load_texture(Visuals.WOODLAND + id + ".png")
		var strip := Vector2(size.x * int(entry.variants), size.y)
		check(sheet != null and sheet.get_size() == strip * Visuals.density(), id + " has every HD variant")
		for i in int(entry.variants):
			var sprite := Visuals.prop(id, i) as AtlasTexture
			check(sprite != null and sprite.get_size() == size and sprite.region.position.x == i * size.x,
				"%s variant %d has its own frame at world scale" % [id, i])
	for id: String in ["grass", "forest_floor", "hills", "tree", "tall_grass", "mountain"]:
		var tiles := Visuals.load_texture(Visuals.WOODLAND + id + ".png")
		check(tiles != null and tiles.get_size() == Vector2(4, 1) * Visuals.art_tile_size(), id + " tile grid")
	for id: String in Content.ids("goods"):
		var item := Visuals.pickup(id)
		check(item != null and item.get_size() == Vector2(12, 12), id + " ground sprite at world scale")


func test_scenery() -> void:
	GameState.new_game(4242)
	var w := GameState.world
	var manager := ChunkManager.new()
	manager.setup(w)
	var grass := Content.index_of("tiles", "grass")
	var road := Content.index_of("tiles", "street")
	var seen := {}
	var repeatable := true
	var clear := true
	var other := preload("res://src/world/ground_flora.gd").new()
	other.setup(w)
	var changed := false
	for y in 48:
		for x in 48:
			var sample := manager.flora.sample(x, y, grass)
			repeatable = repeatable and sample == other.sample(x, y, grass)
			clear = clear and manager.flora.sample(x, y, road).x < 0
			seen[sample] = true
	check(seen.size() > 15 and seen.has(Vector2i(-1, -1)), "varied meadow with clear breaks")
	check(repeatable and manager.flora.tile_set == other.tile_set, "same seed reuses the atlas and repeats the pattern")
	check(clear, "plant clusters skip streets")
	other.setup(WorldModel.new(777))
	for i in 128:
		changed = changed or manager.flora.sample(i, 0, grass) != other.sample(i, 0, grass)
	check(changed, "seed changes the distribution")
	other.free()
	var c := w.chunk_of_tile(w.towns[0].tile)
	manager._load(c)
	var original := manager.flora.get_used_cells()
	manager.refresh_chunk(c)
	check(original.size() == manager.flora.get_used_cells().size(), "refresh restores flora")
	manager._unload(c)
	check(manager.flora.get_used_cells().is_empty(), "no stale flora after unloading")
	manager.free()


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
	w.removed[p0.anchor] = INF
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
	check(GameState.cargo_qty("stone") == 0 and _ground_qty("stone") >= 3, "a broken boulder leaves stone on the ground")
	_collect_all()
	check(GameState.cargo_qty("stone") >= 3, "the stone can be picked up")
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
	# Felling a big tree with an axe: timber, and the pickaxe alone won't do.
	var fc := Console.find_biome(GameState.world, hc, Content.index_of("biomes", "forest"))
	var oak: Dictionary = {}
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			for p in GameState.world.chunk_props(fc + Vector2i(dx, dy)):
				if oak.is_empty() and str(Content.entry_at("props", int(p.prop)).id) == "tree_large":
					oak = p
	check(not oak.is_empty(), "forests have oaks")
	var oa: Vector2i = oak.anchor
	var below := GameState.world.tile_center(oa + Vector2i(0, 1)) + Vector2(0, 2)
	var om := Mining.target(below, Vector2.UP)
	check(not om.is_empty() and om.key == oa, "standing below an oak targets it")
	check(Mining.prompt(below, Vector2.UP) == "An oak. An axe would fell it for timber.", "no-axe hint: " + Mining.prompt(below, Vector2.UP))
	check(Mining.strike(om).begins_with("You need an axe to fell the oak"), "a pickaxe can't fell a tree")
	GameState.add_cargo("axe", 1)
	check(Mining.prompt(below, Vector2.UP).begins_with("[Space] Chop the oak (6 more hits)"), "chop hint: " + Mining.prompt(below, Vector2.UP))
	var mats: Array[String] = []
	var on_strike := func(_t: Vector2i, _b: bool, mat: String) -> void: mats.append(mat)
	Events.rock_struck.connect(on_strike)
	var timber0 := GameState.cargo_qty("timber")
	var fell_dir := [0.0]
	var on_fell := func(_t: Vector2i, d: float) -> void: fell_dir[0] = d
	Events.tree_felled.connect(on_fell)
	var from_left := below + Vector2(-6, 0)  # the player stands a little left: it falls right
	for i in int(Content.get_entry("props", "tree_large").mine.hits):
		msg = Mining.strike(Mining.target(below, Vector2.UP), from_left)
	Events.rock_struck.disconnect(on_strike)
	Events.tree_felled.disconnect(on_fell)
	check(msg.begins_with("You fell the oak"), "the oak falls: " + msg)
	check(fell_dir[0] == 1.0, "it falls away from the player (dir %s)" % fell_dir[0])
	var trunk_x := (oa.x + 0.5) * GameState.world.tile_size
	var logs: Array = GameState.ground.values().filter(func(e): return str(e.good) == "timber")
	check(logs.size() >= 2 and logs.all(func(e): return float(e.x) > trunk_x + 8.0), "its logs lie along the fallen trunk, on the far side (%d)" % logs.size())
	_collect_all()
	check(GameState.cargo_qty("timber") - timber0 >= 2, "felling an oak gives timber")
	check(mats.size() == 6 and mats.all(func(x): return x == "wood"), "chopping makes wood sounds (%s)" % [mats])
	check(GameState.world.prop_covering(oa).is_empty(), "the oak is gone")
	check(str(Content.get_entry("tiles", "tree").mine.tool) == "axe" and str(Content.get_entry("props", "pine").mine.tool) == "axe", "small trees and pines can be felled too")


func _ground_qty(g: String) -> int:
	var n := 0
	for e in GameState.ground.values():
		if str(e.good) == g:
			n += int(e.qty)
	return n


func _collect_all() -> void:
	for id in GameState.ground.keys():
		GameState.pick_up(id)


func test_expeditions() -> void:
	GameState.new_game(4242)
	var expedition := preload("res://src/world/expedition.gd")
	var old := SaveSystem._migrate({"version": 22, "game": {"sites": {"a": {"looted": true}}}})
	check(old.game.sites.a.looted and not old.game.sites.a.cache, "v22 keeps tower loot")
	var caves := 0
	var islands := 0
	var passage_id := ""
	for site in GameState.world.sites:
		if not expedition.eligible(site):
			continue
		var trip := expedition.new()
		trip.setup(site)
		var todo := [trip.start]
		var visited := {}
		while not todo.is_empty():
			var p: Vector2i = todo.pop_back()
			if visited.has(p):
				continue
			visited[p] = true
			for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if trip.floor_tiles.has(p + d):
					todo.append(p + d)
		check(visited.has(expedition.CACHE), "chest reachable")
		check(trip.claim(trip.start) == 0, "must reach chest")
		if trip.island:
			islands += 1
			for beacon in trip.beacons:
				check(trip.claim(expedition.CACHE) == 0, "locked before both fires")
				check(visited.has(beacon) and trip.light(beacon) and not trip.light(beacon), "reachable beacon lights once")
			check(trip.claim(expedition.CACHE) > 0 and trip.claim(expedition.CACHE) == 0, "one islet cache")
			check(trip.passage(trip.gate).is_empty(), "islet returns by boat")
		elif not trip.other.is_empty() and trip.start == expedition.WEST:
			caves += 1
			check(visited.has(trip.gate) and trip.passage(trip.gate).is_empty(), "door hidden before cache")
			var before := GameState.gold()
			check(trip.claim(expedition.CACHE) == GameState.gold() - before, "reward posted")
			var dest := trip.passage(trip.gate)
			check(dest == trip.other and Sites.is_seen(dest.id), "exit revealed")
			var reverse := expedition.new()
			reverse.setup(dest)
			check(reverse.floor_tiles == trip.floor_tiles and reverse.start == trip.gate, "same maze from far end")
			check(reverse.claim(expedition.CACHE) == 0 and reverse.passage(reverse.gate) == site, "return without duplicate gold")
			passage_id = site.id
	check(islands > 0 and caves > 0, "both types generated")
	GameState.from_save(JSON.parse_string(JSON.stringify(GameState.to_save())))
	check(Sites.state(passage_id).cache and Sites.state(passage_id).passage, "saved passage")


func test_company() -> void:
	GameState.new_game(4242)
	var company := GameState.Company
	var tid: String = GameState.world.towns[0].id
	GameState.current_town_id = tid
	var old := SaveSystem._migrate({"version": 21, "game": {"player": {"gold": 13}}})
	check(old.version == SaveSystem.VERSION and old.game.player.company == {} and old.game.player.gold == 13, "v21 migration")
	check(company.found("  ") != "" and company.found(" Oak ") == "", "valid company name")
	check(company.found("Other") != "", "cannot reset company")
	GameState.player.gold = 0
	check(company.manage(tid, "Brewery") != "", "check funds")
	GameState.player.gold = 500
	check(company.manage("elsewhere", "Brewery") != "", "local workshops only")
	check(company.manage(tid, "Brewery") == "" and company.manage(tid, "Weavery") != "", "one site")
	check(company.manage(tid, "Hire") == "" and GameState.gold() == 366, "setup and hiring")
	var shop: Dictionary = company.ledger().shops[tid]
	var m: Market = GameState.markets[tid]
	for day in range(2, 8):
		m.stock.grain = 500.0
		m.stock.ale = 1.0
		company.dawn(day)
		company.dawn(day)
		check(m.stock.grain == (497.0 if day == 7 else 498.0), "rival and worker, once per day")
	check(shop.shifts == 6 and shop.rival_net > 0 and company.ledger().net == GameState.gold() - 500, "net and experience")
	company.manage(tid, "Toggle")
	var before := GameState.gold()
	company.dawn(8)
	check(GameState.gold() == before and m.stock.grain == 496.0, "rival continues during pause")
	company.manage(tid, "Toggle")
	m.stock.grain = 0.0
	company.dawn(9)
	check(GameState.gold() == before and shop.shifts == 6, "no materials")
	GameState.from_save(JSON.parse_string(JSON.stringify(GameState.to_save())))
	check(company.ledger().name == "Oak" and company.ledger().shops[tid].shifts == 6, "company restored")


func test_home() -> void:
	Controls.ensure()
	GameState.new_game(4242)
	var home := GameState.Home
	var tid: String = GameState.world.towns[0].id
	GameState.current_town_id = tid
	var p := GameState.player
	p.gold = 3000
	GameState.Almanac.buy_room(tid)
	var room := home.local(tid)
	var feet := Vector2i(7, 8)
	var tile := Vector2i(4, 5)
	var start := GameState.gold()
	home.arrange(tid, home.DOOR, "fern", feet)
	home.arrange(tid, Vector2i(7, 3), "table", feet)
	home.arrange(tid, feet, "lamp", feet)
	check(GameState.gold() == start, "protect door, stations and feet")
	home.arrange(tid, tile, "fern", feet)
	var paid := GameState.gold()
	check(paid == start - 8 and home.blocked(room, tile), "buy furniture")
	home.arrange(tid, tile, "pack", feet)
	home.arrange(tid, tile, "fern", feet)
	check(GameState.gold() == paid and room.furniture.fern == 0, "move without charge")
	GameState.add_cargo("grain", 25)
	p.paid.grain = 10
	home.transfer(tid, "grain", true, 25)
	check(home.used(room) == 20 and GameState.cargo_qty("grain") == 5, "room storage cap")
	home.transfer(tid, "grain", false, 20)
	check(home.used(room) == 0 and GameState.cargo_qty("grain") == 25, "chest withdrawal")
	home.transfer(tid, "grain", true, 20)
	GameState.remove_cargo("grain", 5)
	home.transfer(tid, "grain", false, 20)
	check(GameState.paid_avg("grain") == 10, "chest keeps paid price")
	check(not home.storable("fish") and not home.storable("axe") and not home.storable("parcel"), "chest exclusions")
	GameState.add_cargo("fish", 1)
	GameState.add_cargo("salt", 1)
	home.cook(tid, 2)
	check(GameState.cargo_qty("smoked_fish") == 1 and GameState.cargo_qty("fish") == 0, "preserve fish")
	GameState.add_cargo("herbs", 1)
	home.cook(tid, 0)
	check(GameState.cargo_qty("herbs") == 1, "no wasted ingredients at full health")
	p.health = 40
	home.cook(tid, 0)
	check(p.health == 70 and GameState.cargo_qty("herbs") == 0, "cook broth")
	home.purchase(tid, "upgrade")
	home.purchase(tid, "upgrade")
	home.purchase(tid, "orchard")
	home.purchase(tid, "dog")
	var after := GameState.gold()
	home.purchase(tid, "dog")
	home.purchase(tid, "upgrade")
	check(GameState.gold() == after and p.dog == "Pip" and room.level == 2, "unique companion and upgrade cap")
	room.keeper = true
	GameState.Almanac.plant(tid, "grain")
	for d in range(21, 25):
		GameState.Almanac.grow(d)
		home.dawn(d)
		home.dawn(d)
	check(room.store.grain == 27 and room.left == 0 and room.apples == 8 and GameState.gold() == after - 4, "collect once and replant one seed")
	room.store.grain = 150
	room.left = 10
	home.dawn(25)
	check(room.left == 10 and GameState.gold() == after - 4, "full chest postpones work")
	room.store.grain = 0
	p.gold = 0
	home.dawn(26)
	check(room.left == 10 and GameState.gold() == 0, "no debt for caretaker")
	GameState.current_town_id = ""
	home.transfer(tid, "grain", true, 5)
	check(home.used(room) == 0, "no remote deposits")
	GameState.from_save(JSON.parse_string(JSON.stringify(GameState.to_save())))
	GameState.current_town_id = tid
	room = home.local(tid)
	check(room.decor[str(tile)] == "fern" and room.level == 2 and room.keeper and GameState.player.dog == "Pip", "household survives reload")
	var window := TradeWindow.new()
	add_child(window)
	window.open(tid, "Inn")
	window.enter_home()
	check(window._home != null and not window._shop.visible, "enter from inn")
	var floor_view: Control = window._home.floor_view
	Input.action_press("move_up")
	floor_view._process(0.22)
	Input.action_release("move_up")
	floor_view._process(0.25)
	check(floor_view.feet == Vector2i(7, 7), "indoor movement")
	for tab in ["Furnish", "Chest", "Gallery", "Kitchen", "Grounds", "Home"]:
		window._home.select_page(tab)
	window._home.leave.emit()
	check(window._home == null and window._shop.visible, "return to inn")
	window.close()
	window.queue_free()


func test_almanac() -> void:
	GameState.new_game(4242)
	var book := GameState.Almanac
	var p := GameState.player
	var ruin: Dictionary = GameState.world.sites.filter(func(s): return s.type == "ruin")[0]
	var loot := book.roll(ruin)
	check(loot == book.roll(ruin), "seeded relic")
	Sites.use(ruin)
	Sites.use(ruin)
	check(p.relics.size() == 1 and p.relics.has(ruin.id), "one treasure per ruin")
	check(book.equip(ruin.id) == "" and p.worn_relics.size() == 1, "equip relic")
	check(book.equip(ruin.id) == "" and p.worn_relics.is_empty(), "remove relic")
	p.relics.test = {"slot": "Kit", "stats": {"capacity": 12, "pace": 5}}
	p.relics.other = {"slot": "Kit", "stats": {"health": 6}}
	var cap := GameState.capacity()
	var hp := GameState.health_max()
	book.equip("test")
	check(GameState.capacity() == cap + 12 and is_equal_approx(GameState.speed_mult(true), 1.05), "passive bonuses")
	GameState.add_cargo("grain", 500)
	check(book.equip("other") != "" and p.worn_relics.Kit == "test", "reject overloaded swap")
	p.cargo = {}
	book.equip("other")
	check(GameState.health_max() == hp + 6 and GameState.capacity() == cap, "replace within slot")
	var tid: String = GameState.world.towns[0].id
	GameState.current_town_id = tid
	book.take_chart(tid)
	var target := book.chart()
	check(not target.is_empty() and target.id != ruin.id, "chart finds an unsearched tower")
	Sites.use(target)
	check(book.chart().is_empty() and p.relics[target.id].rank >= 1, "treasure clears chart and guarantees rare or better")
	var gold := GameState.gold()
	check(book.buy_room(tid) == "" and book.buy_room(tid) != "", "purchase room once")
	check(GameState.gold() == gold - int(Content.single("travel").room_cost), "payment once")
	GameState.add_cargo("grain", 1)
	book.plant(tid, "grain")
	book.grow(31)
	check(p.rooms[tid].growth == 0, "winter pauses the garden")
	for day in range(61, 65):
		book.grow(day)
		book.grow(day)
	check(p.rooms[tid].left == 7, "autumn bonus applied once")
	GameState.add_cargo("grain", 1000)
	GameState.remove_cargo("grain", 2)
	book.harvest(tid)
	check(p.rooms[tid].left == 5, "partial harvest")
	var data: Dictionary = JSON.parse_string(JSON.stringify(GameState.to_save()))
	GameState.from_save(data)
	check(GameState.player.rooms[tid].left == 5, "uncollected grain saved")
	check(GameState.player.rooms.has(tid) and GameState.health_max() == hp + 6, "room and equipment survive reload")
	var migrated := SaveSystem._migrate({"version": 19, "game": {"player": {"gold": 50}}})
	check(migrated.game.player.relics.is_empty() and migrated.game.player.gold == 50, "v19 migration")
	check(book.season(1).name == "Spring" and book.season(41).name == "Spring" and book.season(40).name == "Winter", "year wraps")
	var m := Market.new()
	m.stock.grain = 20.0
	m.target.grain = 20.0
	m.production.grain = 10.0
	m.tick_hours(24, book.season(21))
	check(is_equal_approx(m.stock.grain, 36.0), "harvest supply")
	m.stock.grain = 20.0
	m.tick_hours(24, book.season(30), book.fair(30))
	check(is_equal_approx(m.stock.grain, 33.0), "feast demand")
	m.stock.grain = 20.0
	m.tick_hours(24, book.season(31))
	check(is_equal_approx(m.stock.grain, 26.5), "winter supply")
	GameClock.set_time(29 * 24 + 22)
	GameClock.skip_to_hour(7)
	check(book.season(GameClock.day()).name == "Winter" and book.date(GameClock.day()) == 1, "sleep across season")


func test_living_world() -> void:
	GameState.new_game(4242)
	var w := GameState.world
	check(Villager.routine(8, 1, 2, 3, false) == 0, "market morning")
	check(Villager.routine(10, 1, 2, 3, false) == 2, "workday")
	check(Villager.routine(10, 1, 2, 3, true) == 3, "storm shelter")
	check(Villager.routine(19, 1, 2, 3, false) == 3, "inn evening")
	var traffic := preload("res://src/entities/traffic.gd").new()
	var root := Node2D.new()
	add_child(root)
	root.add_child(traffic)
	traffic.entities = root
	traffic.player = Node2D.new()
	root.add_child(traffic.player)
	check(traffic.progress(6) == 0 and traffic.progress(13) == 1 and traffic.progress(20) == 0, "round trip")
	Legacies.begin()
	var s := GameState.legacy
	s.exchange_day = GameClock.day()
	s.voyage_day = GameClock.day()
	GameClock.set_time(6)
	traffic.player.position = w.town_position(s.port)
	traffic._process(0)
	check(traffic.active.has("land"), "day's successful trade has a cart")
	check(traffic.active.land.carter != null, "carter accompanies the public cart")
	var road := TradingHouse.path(s.port, s.farm)
	for h in [8.0, 10.0, 13.0, 17.0]:
		GameClock.set_time(h)
		var at: Vector2 = Pedlars._along(road.points, traffic.progress(h) * float(road.length))[0]
		traffic.player.position = w.tile_center(Vector2i.ZERO) + at * w.tile_size
		traffic._process(0.1)
		check(traffic.active.land.carter.position.length() <= 14.1, "carter follows route")
	GameClock.set_time(9)
	var sea := SeaLanes.route(s.gate, s.isle)
	traffic.player.position = w.tile_center(Vector2i.ZERO) + SeaLanes.along(sea.points, float(sea.length) * 0.5) * w.tile_size
	traffic._process(0.1)
	check(traffic.active.has("sea") and traffic.active.sea.ship != null, "coaster follows the sea lane")
	GameClock.set_time(21)
	traffic._process(0)
	check(traffic.active.is_empty(), "freight goes home")
	var fire := preload("res://src/world/brush_fire.gd").new()
	root.add_child(fire)
	var home: Vector2i = w.towns[0].tile
	check(not fire.strike(home), "town protected")
	var patch := Vector2i.MAX
	for i in 500:
		var t := home + Vector2i(i + 12, 3)
		if fire.fuel(t) and fire.fuel(t + Vector2i.RIGHT):
			patch = t
			break
	check(patch != Vector2i.MAX, "wild vegetation")
	if patch != Vector2i.MAX:
		w.cleared[patch] = true
		check(not fire.strike(patch), "scythe makes a firebreak")
		w.cleared.erase(patch)
		GameState.structures[patch + Vector2i.RIGHT] = {"id": "chest"}
		check(not fire.strike(patch), "camp protected")
		GameState.structures.erase(patch + Vector2i.RIGHT)
		Weather.forced = "storm"
		var spread := false
		for seed_id in 8:
			fire.cooldown = 0
			fire.rng.seed = seed_id
			check(fire.strike(patch), "wild strike")
			for tick in 80:
				fire._process(0.25)
			spread = spread or fire.spent.size() > 1
			check(fire.spent.size() <= 12 and fire.flames.is_empty(), "fire bounded and extinct")
		check(spread, "flames can reach nearby fuel")
		Weather.forced = ""
	root.free()


func test_scythe() -> void:
	GameState.new_game(777)
	var w := GameState.world
	var t := _find_object(w, "berry_bush")
	check(t != Vector2i.MAX, "bush for clearing")
	if t == Vector2i.MAX:
		return
	GameState.scythe(t)
	check(w.cleared.is_empty(), "requires a scythe")
	check(GameState.markets.values()[0].available("scythe") > 0, "scythes sold at market")
	GameState.add_cargo("scythe", 1)
	var drop := GameState.drop_on_ground("grain", 1000, w.tile_center(t))
	var far := GameState.drop_on_ground("grain", 1, w.tile_center(t + Vector2i(2, 0)))
	var before := GameState.cargo_qty("grain")
	GameState.scythe(t)
	check(w.cleared.has(t) and w.is_walkable(t), "bush cleared")
	check(GameState.ground.has(far) and GameState.ground.has(drop) and GameState.ground[drop].qty + GameState.cargo_qty("grain") == 1000 + before, "preserve distant items and overflow")
	var tree := _find_object(w, "tree")
	if tree != Vector2i.MAX:
		GameState.scythe(tree)
		check(not w.cleared.has(tree), "keep trees")
	GameState.from_save(JSON.parse_string(JSON.stringify(GameState.to_save())))
	check(GameState.world.cleared.has(t) and GameState.world.is_walkable(t), "clearing survives reload")
	var old := SaveSystem._migrate({"version": 18, "game": {}})
	check(old.game.cleared.is_empty(), "old worlds start uncut")


func test_ground_items() -> void:
	GameState.new_game(777)
	var picked := []
	var on_pick := func(g: String, n: int) -> void: picked.append([g, n])
	Events.item_picked_up.connect(on_pick)
	var id := GameState.drop_on_ground("grain", 5, Vector2(100, 100))
	check(GameState.ground.has(id) and _ground_qty("grain") == 5, "goods can lie on the ground")
	check(GameState.can_pick_up(id), "and fit in an empty pack")
	var data := GameState.to_save()
	GameState.from_save(JSON.parse_string(JSON.stringify(data)))
	check(_ground_qty("grain") == 5, "ground items survive a save")
	id = GameState.ground.keys()[0]
	GameState.player.cargo = {"stone": 14}  # 56 of 60: room for 4 grain
	var got := GameState.pick_up(id)
	check(got == 4 and _ground_qty("grain") == 1, "a nearly full pack takes what fits (%d), the rest stays" % got)
	check(not GameState.can_pick_up(id), "a full pack can't take more")
	check(picked.size() == 1 and picked[0] == ["grain", 4], "picking up is announced (%s)" % [picked])
	Events.item_picked_up.disconnect(on_pick)
	# Litter rots away.
	GameClock.set_time(GameClock.total_hours + Content.cfg_f("pickup.expire_hours", 48.0) + 2.0)
	GameState._on_hour(0, 0)
	check(GameState.ground.is_empty(), "old ground items rot away")
	var src := FileAccess.get_file_as_string("res://src/entities/mob.gd")
	check(src.contains("drop_on_ground") and not src.contains("add_cargo"), "mob drops go on the ground")


func test_foraging() -> void:
	GameState.new_game(777)
	var w := GameState.world
	var bush_ti := Content.index_of("tiles", "berry_bush")
	var bare_ti := Content.index_of("tiles", "berry_bush_bare")
	var c := Vector2i(w.size_chunks / 2, w.size_chunks / 2) * w.chunk_size
	var bush := Vector2i.MAX
	var count := 0
	for y in range(c.y - 300, c.y + 300):
		for x in range(c.x - 300, c.x + 300, 3):
			if w.base_object_at(x, y) == bush_ti and not w.is_override(Vector2i(x, y)):
				count += 1
				if bush == Vector2i.MAX:
					bush = Vector2i(x, y)
	check(count > 20, "berry bushes grow in the wild (%d sampled)" % count)
	var m := Mining.at_tile(bush)
	check(not m.is_empty() and Mining.has_tool(m.def), "a bush needs no tool")
	var msg := Mining.strike(m)
	check(msg == "You pick the berry bush.", "one pick strips it: " + msg)
	check(_ground_qty("berries") >= 2, "berries drop for the picking")
	check(w.base_object_at(bush.x, bush.y) == bare_ti, "the bush shows bare while it regrows")
	check(Mining.at_tile(bush).is_empty(), "a bare bush can't be picked again")
	var data := GameState.to_save()
	GameState.from_save(JSON.parse_string(JSON.stringify(data)))
	w = GameState.world
	check(w.base_object_at(bush.x, bush.y) == bare_ti, "still bare after loading")
	GameClock.set_time(GameClock.total_hours + float(Content.get_entry("tiles", "berry_bush").mine.regrow_hours) + 1.0)
	GameState._on_hour(0, 0)
	check(w.base_object_at(bush.x, bush.y) == bush_ti and not Mining.at_tile(bush).is_empty(), "it fruits again after regrow_hours")


func test_buy_sell_all() -> void:
	GameState.new_game(777)
	var tid: String = GameState.world.towns[0].id
	GameState.player.gold = 100000
	var n := GameState.buy(tid, "grain", 9999)
	check(n > 1 and (GameState.free_capacity() < 1.0 or GameState.markets[tid].available("grain") == 0), "Max buys until the pack or the stall runs out (%d)" % n)
	var sold := GameState.sell(tid, "grain", 9999)
	check(sold == n and GameState.cargo_qty("grain") == 0, "All sells every one (%d)" % sold)
	var src := FileAccess.get_file_as_string("res://src/ui/trade_window.gd")
	check(src.contains('"Max"') and src.contains('"All"'), "the market has Max and All buttons")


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


# --- Deeper gameplay (v0.8) --------------------------------------------------------

func test_price_staleness() -> void:
	GameState.new_game(4242)
	var tid: String = GameState.world.towns[1].id
	GameState.record_prices(tid)
	check(GameState.price_age(tid) < 0.01 and GameState.age_text(GameState.price_age(tid)) == "just now", "a price seen now is fresh")
	check(GameState.price_age(GameState.world.towns[2].id) == INF, "an unseen town has no price age")
	GameClock.advance(30.0)
	check(absf(GameState.price_age(tid) - 30.0) < 0.01, "price age counts game hours (%.1f)" % GameState.price_age(tid))
	check(GameState.age_text(30.0) == "1 d ago" and GameState.age_text(5.0) == "5 h ago", "age reads as hours or days")
	check(GameState.price_text(30, 24.0) == "30", "a recent price is a figure")
	check(GameState.price_text(30, 24.0 * 6) .begins_with("~"), "a stale price is a range (%s)" % GameState.price_text(30, 24.0 * 6))
	check(GameState.staleness(0.0) == 0.0 and GameState.staleness(24.0 * 10) == 1.0, "staleness runs 0..1")
	var g: String = GameState.markets[tid].goods()[0]
	var best := GameState.best_known_sell(g, "")
	check(best.has("age") and absf(float(best.age) - 30.0) < 0.01, "best known price carries its age")
	var old := {"version": 6, "game": {"player": {}, "known_prices": {"town_0": {"day": 3, "hour": 10, "buy": {}, "sell": {}, "stock": {}}}}}
	var mig: Dictionary = SaveSystem._migrate(old)
	check(int(mig.version) == SaveSystem.VERSION and float(mig.game.known_prices.town_0.t) == 58.0, "v6 saves get the hour each price was seen")


func test_event_quests() -> void:
	GameState.new_game(4242)
	var me := GameState.market_events
	for e in me.active.duplicate():
		me.end_event(e)
	var ev := _event_for("shortage")
	ev.end_day = GameClock.day() + 4
	me.start_event(ev)
	var qs := GameState.quests
	var urgent: Array = qs.offers_for(ev.town_id).filter(func(q): return q.has("event_uid"))
	check(urgent.size() == 1, "a shortage posts one urgent supply notice")
	if urgent.is_empty():
		return
	var q: Dictionary = urgent[0]
	check(q.data.good == ev.goods[0], "it asks for the scarce good")
	var base := float(Content.get_entry("goods", q.data.good).base_price)
	check(int(q.reward_gold) > int(q.data.qty) * base * 2.0, "it pays better than a normal supply run")
	check(qs.has_event_offer(ev), "the news knows a notice is up")
	check(qs.offers_for(ev.town_id).filter(func(x): return x.has("event_uid"))[0] == q, "the same notice stays up")
	GameClock.advance(5.0)
	check(qs.accept(q) == "", "accepted the urgent notice")
	check(absf(qs.hours_left(q) - ((int(ev.end_day) - 1) * 24.0 - GameClock.total_hours)) < 0.01, "its deadline is the end of the event")
	check(qs.offers_for(ev.town_id).filter(func(x): return x.has("event_uid")).is_empty(), "taken notices come down")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(GameState.to_save()))
	GameState.from_save(saved)
	check(GameState.quests.offers_for(ev.town_id).filter(func(x): return x.has("event_uid")).is_empty(), "and stay down after a load")
	var glut := _event_for("bumper_harvest")
	me.start_event(glut)
	check(GameState.quests.offers_for(glut.town_id).filter(func(x): return x.has("event_uid")).is_empty(), "a glut posts no supply notice")


func test_standing() -> void:
	GameState.new_game(4242)
	for e in GameState.market_events.active.duplicate():
		GameState.market_events.end_event(e)
	var tid: String = GameState.world.towns[0].id
	var m: Market = GameState.markets[tid]
	check(Standing.rank(tid) == 0 and Standing.rank_name(tid) == "Stranger", "you start a stranger everywhere")
	Standing.on_trade(tid, "grain", 100000, true)
	check(Standing.points(tid) <= Content.cfg_f("standing.trade_cap_per_day", 6.0) + 0.001, "one day's trade is capped (%.2f)" % Standing.points(tid))
	var p1 := Standing.points(tid)
	Standing.on_trade(tid, "grain", 100000, true)
	check(Standing.points(tid) - p1 < 0.01, "more trade the same day adds almost nothing")
	GameClock.advance(24.0)
	Standing.on_trade(tid, "grain", 300, true)
	check(Standing.points(tid) > p1 + 1.0, "a new day's trade counts again")
	var g := ""
	for x in m.goods():
		if m.available(x) > 5:
			g = x
			break
	var stranger_buy := m.buy_price(g)
	Standing.add(tid, 20.0 - Standing.points(tid))
	check(Standing.rank_name(tid) == "Known", "20 points makes you Known")
	check(m.buy_price(g) <= stranger_buy and Standing.spread(tid) < Content.cfg_f("economy.spread", 0.12), "Known gets a slightly better spread")
	check(Standing.credit_left(tid) == 0, "no credit until Trusted")
	Standing.add(tid, 60.0 - Standing.points(tid))
	check(Standing.rank_name(tid) == "Trusted" and Standing.credit_left(tid) == 150, "Trusted opens credit")
	GameState.player.gold = 0
	GameState.player.cargo = {}
	var n := GameState.buy(tid, g, 3)
	check(n >= 1 and Standing.debt(tid) > 0 and GameState.gold() == 0, "buy on credit with an empty purse (%d bought, owe %d)" % [n, Standing.debt(tid)])
	var owed := Standing.debt(tid)
	GameClock.advance(Content.cfg_f("standing.credit_days", 5.0) * 24.0 + 2.0)
	check(Standing.is_late(tid) and Standing.credit_left(tid) == 0, "an unpaid debt goes overdue and stops credit")
	check(Standing.points(tid) < 60.0, "paying late costs standing (%.1f)" % Standing.points(tid))
	GameState.player.gold = 1000
	check(Standing.repay(tid) == owed and Standing.debt(tid) == 0 and not Standing.is_late(tid), "repaying clears the account")
	# First refusal: Trusted buyers get a few held-back units when the shelves are bare.
	Standing.add(tid, 60.0 - Standing.points(tid))
	var ev := {"uid": "fr", "id": "shortage", "town_id": tid, "goods": [g], "start_day": GameClock.day(), "end_day": GameClock.day() + 3}
	GameState.market_events.start_event(ev)
	m.stock[g] = 0.0
	GameState.player.gold = 100000
	GameState.player.cargo = {}
	var held := GameState.buy(tid, g, 99)
	check(held == Content.cfg_i("standing.reserve_units", 6), "first refusal: %d held-back units, then none" % held)
	check(Standing.reserve_left(tid, g) == 0, "the reserve is used up")
	# Quests.
	Standing.add(tid, 200.0 - Standing.points(tid))
	check(Standing.rank_name(tid) == "Honoured", "200 points is Honoured")
	var q := {"town_id": tid, "reward_gold": 100}
	check(GameState.quests.reward_for(q) == 125, "Honoured quests pay more (%d)" % GameState.quests.reward_for(q))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(GameState.to_save()))
	GameState.new_game(1)
	GameState.from_save(saved)
	check(Standing.rank_name(tid) == "Honoured", "standing survives a save")


func test_growth_layout() -> void:
	var w := WorldGen.generate(777)
	var t: Dictionary = w.towns[0]
	var start := TownLayout.start_band(t)
	var top := TownLayout.max_band(t)
	check(top > start and int(t.layout.size) == start, "a fresh town is at its starting band (%d, can reach %d)" % [start, top])
	var small: Array = t.layout.buildings.duplicate()
	var w2 := WorldGen.generate(777, {t.id: top})
	var big: Array = w2.town_by_id[t.id].layout.buildings
	check(big.size() > small.size(), "a grown town has more buildings (%d -> %d)" % [small.size(), big.size()])
	var kept := 0
	for b in small:
		if big.has(b):
			kept += 1
	check(kept == small.size(), "growing never moves a building (%d of %d kept)" % [kept, small.size()])
	check(float(w2.town_by_id[t.id].radius) >= float(t.radius), "and the town reaches further out")
	check(float(t.layout.max_radius) >= float(w2.town_by_id[t.id].radius) - 0.01, "max_radius covers the largest band")
	# Re-laying out in place matches a fresh world with that band.
	var chunks := WorldGen.relayout_town(w, t, top)
	check(not chunks.is_empty(), "relayout reports the chunks it touched")
	check(t.layout.buildings == big, "relayout gives the same buildings as a fresh world")
	var same := true
	for c in chunks:
		if w.overrides.get(c, {}) != w2.overrides.get(c, {}):
			same = false
	check(same, "relayout gives the same ground as a fresh world")
	WorldGen.relayout_town(w, t, start)
	check(t.layout.buildings == small, "shrinking back restores the small town")


func test_prosperity() -> void:
	GameState.new_game(777)
	var w := GameState.world
	var t: Dictionary = w.towns[2]
	for x in w.towns:  # a village: room to grow two bands
		if TownLayout.start_band(x) == 1 and x.id != w.towns[0].id:
			t = x
			break
	var tid: String = t.id
	GameState.current_town_id = ""
	var start := Prosperity.band(tid)
	var offers0 := Content.cfg_i("quests.offers_per_town", 2)
	check(Prosperity.grown(tid) == 0 and is_equal_approx(GameState.markets[tid].scale, 1.0), "towns start at their own size")
	var m: Market = GameState.markets[tid]
	var g := ""
	for x in m.goods():
		if m.is_consumer(x):
			g = x
	check(g != "", "the town consumes something")
	Prosperity.note_supply(tid, g, 1000)
	Prosperity.on_day()
	check(Prosperity.points(tid) > 0.0, "supplying what a town uses raises its prosperity (%.1f)" % Prosperity.points(tid))
	check(Prosperity.points(tid) <= Content.cfg_f("growth.supply_gain", 10.0) * Content.cfg_f("growth.supply_cap", 2.0) + 0.01, "one day's supply is capped")
	var made := ""
	for x in m.goods():
		if m.is_producer(x):
			made = x
	if made != "":
		var p0 := Prosperity.points(tid)
		Prosperity.note_supply(tid, made, 1000)
		Prosperity.on_day()
		check(Prosperity.points(tid) <= p0, "selling a town what it makes doesn't help it")
	Prosperity._entry(tid).p = 1000.0
	var changed := [0]
	var cb := func(x): if x == tid: changed[0] += 1
	Events.town_changed.connect(cb)
	Prosperity.on_day()
	check(Prosperity.band(tid) == start + 1, "a prosperous town grows one band a morning")
	check(changed[0] == 1, "and tells the views")
	check(GameState.markets[tid].scale > 1.0, "its market makes and uses more")
	check(GameState.quests._generate_offers(tid, 99).size() >= offers0, "it posts at least as many notices")
	GameState.current_town_id = tid
	Prosperity.on_day()
	if start + 1 < TownLayout.max_band(t):
		check(Prosperity.band(tid) == start + 1 and GameState.growth[tid].has("pending"), "a town you're standing in waits")
	Prosperity.on_left_town(tid)
	GameState.current_town_id = ""
	check(Prosperity.band(tid) == TownLayout.max_band(t) or Prosperity.band(tid) == start + 2, "and grows once you leave")
	var top := Prosperity.band(tid)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(GameState.to_save()))
	var buildings: Array = w.town_by_id[tid].layout.buildings.duplicate()
	GameState.new_game(1)
	GameState.from_save(saved)
	check(Prosperity.band(tid) == top and GameState.world.town_by_id[tid].layout.buildings == buildings, "a grown town is still grown after a load")
	check(GameState.markets[tid].scale > 1.0, "and its market is still big")
	Prosperity._entry(tid).p = 0.0
	for i in 6:
		Prosperity.on_day()
	Events.town_changed.disconnect(cb)
	check(Prosperity.band(tid) == start, "a neglected town shrinks back to its starting size, no further")
	# Camps can't be built where a town could grow.
	var lay: Dictionary = GameState.world.town_by_id[tid].layout
	var probe := Vector2i(t.tile) + Vector2i(roundi(float(lay.radius)) + 3, 0)
	if float(lay.max_radius) > float(lay.radius) + 4.0:
		check(GameState.build_blocker("palisade", probe) != "", "no building where the town could grow (%s)" % GameState.build_blocker("palisade", probe))


func test_workshops() -> void:
	GameState.new_game(777)
	check(Workshops.all_defs().size() >= 4, "four workshops in the data")
	var r: Dictionary = Content.get_entry("structures", "forge").workshop
	var ws := Workshops.new_state()
	GameState.player.cargo = {}
	GameState.add_cargo("iron_ore", 4)
	GameState.add_cargo("timber", 2)
	var now := GameClock.total_hours
	check(Workshops.load_inputs(r, ws) == 2, "loads two batches from cargo")
	check(GameState.cargo_qty("iron_ore") == 0 and GameState.cargo_qty("timber") == 0, "the inputs leave your pack")
	check(Workshops.is_running(ws) and absf(float(ws.ready_at) - (now + 8.0)) < 0.01, "a batch starts at once")
	check(Workshops.update(r, ws, now + 7.9) == 0, "nothing before the batch is done")
	check(Workshops.update(r, ws, now + 8.0) == 1 and Workshops.is_running(ws), "one tool after 8 h, and the next batch starts")
	check(Workshops.update(r, ws, now + 100.0) == 1 and not Workshops.is_running(ws), "the second batch ends 8 h later; then idle")
	check(int(ws.output) == 2, "two tools waiting")
	check(Workshops.collect(r, ws) == 2 and GameState.cargo_qty("tools") == 2, "collected into the pack")
	# A full workshop stops.
	var ws2 := Workshops.new_state()
	ws2.inputs = {"iron_ore": 200, "timber": 100}
	Workshops.update(r, ws2, now)
	Workshops.update(r, ws2, now + 1000.0)
	check(int(ws2.output) == int(r.cap) and not Workshops.is_running(ws2), "it stops when %d are waiting (%d)" % [int(r.cap), int(ws2.output)])
	# A plot in town.
	var tid: String = GameState.world.towns[0].id
	GameState.player.gold = 5000
	check(Workshops.buy_plot(tid) != "", "no plot unless Honoured")
	Standing.add(tid, 200.0)
	check(Workshops.buy_plot(tid) == "" and Workshops.has_plot(tid), "an Honoured trader buys a plot")
	check(Workshops.build_on_plot(tid, "loom") != "", "building needs the materials")
	GameState.player.cargo = {}
	GameState.add_cargo("timber", 5)
	GameState.add_cargo("tools", 1)
	check(Workshops.build_on_plot(tid, "loom") == "", "a loom goes up on the plot")
	GameState.add_cargo("wool", 6)
	Workshops.load_inputs(Content.get_entry("structures", "loom").workshop, GameState.plots[tid].workshop)
	GameClock.advance(13.0)
	check(int(GameState.plots[tid].workshop.output) == 2, "it weaves while you're away (%d cloth)" % int(GameState.plots[tid].workshop.output))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(GameState.to_save()))
	GameState.new_game(1)
	GameState.from_save(saved)
	check(str(GameState.plots.get(tid, {}).get("id", "")) == "loom" and int(GameState.plots[tid].workshop.output) == 2, "the plot and its cloth survive a save")
	# At a camp.
	var t := _open_tile(GameState.world)
	check(t != Vector2i.MAX, "found a camp spot")
	if t == Vector2i.MAX:
		return
	GameState.player.cargo = {}
	for g in {"timber": 4, "stone": 3}:
		GameState.add_cargo(g, {"timber": 4, "stone": 3}[g])
	var why := GameState.build("smokehouse", t)
	check(why == "" and GameState.structure_at(t).has("workshop"), "a smokehouse at a camp (%s)" % why)
	if why != "":
		return
	GameState.add_cargo("fish", 2)
	GameState.add_cargo("salt", 1)
	Workshops.load_inputs(Content.get_entry("structures", "smokehouse").workshop, GameState.structure_at(t).workshop)
	check(GameState.dismantle(t) != "", "can't take down a loaded workshop")
	GameClock.advance(7.0)
	check(int(GameState.structure_at(t).workshop.output) == 2, "smoked fish after one batch")
	check(Workshops.owned().size() == 2, "the journal lists both workshops")


func test_settlement() -> void:
	const Village = preload("res://src/quests/settlement.gd")
	GameState.new_game(4242)
	var w := GameState.world
	var center := _open_tile(w)
	var pos := w.tile_center(center)
	var tid := str(w.towns[0].id)
	GameState.structures[center] = {"id": "chest", "x": center.x, "y": center.y, "storage": {}}
	GameState.player.village = {"town": tid, "trade": "weavers", "family": "Tess", "days": 3, "x": center.x, "y": center.y}
	check(Village.next_trade() == "", "cottages locked until independence")
	GameState.player.village.days = 4
	check(Village.rename_to("Willowbank") == "" and Village.rename_to(" ") != "", "settlement naming")
	check(Village.blocker(center) != "", "square stays clear")
	var sites := []
	for offset in [Vector2i(5, 0), Vector2i(-6, 1), Vector2i(5, 6), Vector2i(-6, 6)]:
		GameState.player.cargo = {"timber": 6, "stone": 3, "tools": 1}
		var placed := false
		for r in range(0, 6):
			for dx in range(-r, r + 1):
				for dy in range(-r, r + 1):
					var tile: Vector2i = center + offset + Vector2i(dx, dy)
					if GameState.build("cottage", tile) == "":
						sites.append(tile)
						placed = true
						break
				if placed:
					break
			if placed:
				break
		check(placed, "connected cottage built")
	check(sites.size() == 4, "all homes placed")
	var cottage := Content.get_entry("structures", "cottage")
	check(Village.art(cottage, sites[0]) != Village.art(cottage, sites[1]), "household art follows its profession")
	check(Village.homes().size() == 4 and Village.available().is_empty(), "all trades staffed")
	check(GameState.dismantle(sites[0]) != "" and GameState.dismantle(center) != "", "occupied cottages and market are protected")
	check(Village.population() == 8 and Village.stage() == "Village", "four households")
	for recipe in Village.config().families.values():
		Village.data().stock[recipe.raw] = 6
	for day in [5, 6, 7, 7]:
		Legacies.market_day(day)
	check(Village.population() == 12 and Village.stage() == "Prosperous town", "population grows after three productive dawns")
	check(Village.data().stock.cloth == 3 and Village.data().stock.iron_ore == 0, "daily recipes and duplicate dawn")
	GameState.player.cargo = {"wool": 1}
	GameState.player.gold = 200
	check(Village.exchange(pos + Vector2(900, 0), "cloth", true) != "", "no remote purchases")
	check(Village.exchange(pos, "wool", false) == "" and GameState.cargo_qty("wool") == 0, "sell locally")
	check(Village.exchange(pos, "cloth", true) == "" and GameState.paid_avg("cloth") > 0 and GameState.accounts.back().place == "Willowbank", "local purchase basis and accounts")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(GameState.to_save()))
	GameState.from_save(saved)
	check(Village.title() == "Willowbank" and Village.population() == 12 and Village.data().stock.cloth == 2, "settlement round trip")
	for home in Village.homes():
		var continuous := true
		for pair in home.road:
			var t := Vector2i(int(pair[0]), int(pair[1]))
			continuous = continuous and GameState.world.is_paved(t) and GameState.world.settlement_streets.has(t)
		check(continuous, "every street tile restored")
	for site in sites:
		check(GameState.world.is_paved(site + Vector2i.DOWN), "street persists")
	var old := SaveSystem._migrate({"version": 16, "game": {"player": {"village": {"days": 4}}}})
	check(old.game.player.village.homes.is_empty() and old.game.player.village.days == 4, "migration keeps independent markets")
	var page := JournalWindow.new()
	add_child(page)
	page.open_settlement(pos)
	check(page._list.get_child_count() > 4, "settlement management renders")
	page.close()
	page.free()


func test_promises() -> void:
	const Bonds := preload("res://src/quests/promises.gd")
	const Stories := preload("res://src/quests/stories.gd")
	var migrated := SaveSystem._migrate({"version": 23, "game": {"contacts": {"a": {"count": 2, "helped": 1}}}})
	var old: Dictionary = migrated.game.contacts.a
	check(migrated.version == SaveSystem.VERSION and Bonds.status(old) == "offer" and old.helped == 1, "old contacts keep history")
	GameState.new_game(4242)
	GameClock.set_time(8)
	var tid: String = GameState.world.towns[0].id
	GameState.current_town_id = tid
	GameState.player.cargo = {}
	GameState.player.gold = 0
	Bonds.act(tid, 1, "accept")
	check(Errands.memory(tid, 1).is_empty(), "no promises from strangers")
	for idx in [1, 2]:
		Errands._record(tid, idx, "Letter")
		check(not Stories.available("watch", tid, idx), "friend must earn trust")
		Bonds.act(tid, idx, "accept")
		check(Bonds.status(Errands.memory(tid, idx)) == "open", "optional promise")
	GameClock.advance(48)
	var p := Errands.memory(tid, 1)
	Bonds.act(tid, 1, "accept")
	check(int(p.promise.due) == 3 and Bonds.status(p) == "open", "due date inclusive and cannot renew")
	var qty := Bonds.quantity(p)
	GameState.add_cargo(p.promise.good, qty - 1)
	Bonds.act(tid, 1, "deliver")
	check(GameState.cargo_qty(p.promise.good) == qty - 1 and not Bonds.trusted(p), "no partial delivery")
	GameState.add_cargo(p.promise.good, 2)
	GameState.current_town_id = ""
	Bonds.act(tid, 1, "deliver")
	check(not Bonds.trusted(p), "deliver in person")
	GameState.current_town_id = tid
	Bonds.act(tid, 1, "deliver")
	Bonds.act(tid, 1, "deliver")
	check(Bonds.status(p) == "kept" and GameState.cargo_qty(p.promise.good) == 1, "one delivery")
	GameState.remove_cargo(p.promise.good, 1)
	check(GameState.Community.relief_amount(p) == 35, "confidant offers bonus")
	Errands._record(tid, 1, "Another letter")
	GameClock.advance(48)
	GameState.from_save(JSON.parse_string(JSON.stringify(GameState.to_save())))
	GameState.current_town_id = tid
	GameState.player.gold = 0
	p = Errands.memory(tid, 1)
	var late := Errands.memory(tid, 2)
	check(Bonds.trusted(p) and int(p.count) == 2, "history survives errands and reload")
	check(Bonds.status(late) == "late" and not GameState.Community.can_help(late), "missed deadline suspends aid")
	GameState.add_cargo(late.promise.good, int(late.promise.qty))
	Bonds.act(tid, 2, "deliver")
	Bonds.act(tid, 2, "repair")
	check(not Bonds.trusted(late), "late delivery requires extra goods")
	GameState.add_cargo(late.promise.good, 1)
	Bonds.act(tid, 2, "repair")
	check(Bonds.status(late) == "mended" and GameState.Community.can_help(late), "aid restored")
	check(GameState.Community.relief_amount(late) == 25, "late delivery retains ordinary relief")
	check(Stories.begin("watch", tid, 1) and Stories.begin("seed", tid, 2), "both trusted paths unlock stories")
	for id in ["watch", "seed"]:
		var d: Dictionary = Stories.definitions()[id]
		GameState.add_cargo(d.good, int(d.qty))
		Stories.act(id, tid, int(Stories.records()[id].index), "give")
	GameClock.advance(48)
	Stories.act("watch", tid, 1, "patient")
	Stories.act("seed", tid, 2, "patient")
	GameClock.advance(72)
	var snapshot: Dictionary = JSON.parse_string(JSON.stringify(GameState.to_save()))
	var before := GameState.gold()
	Stories.act("watch", tid, 1, "convoy")
	Stories.act("seed", tid, 2, "mill")
	Stories.act("seed", tid, 2, "mill")
	check(GameState.gold() == before + 155 and Stories.road_risk(tid, "b") == 1.0, "private endings pay once")
	GameState.from_save(snapshot)
	Stories.act("watch", tid, 1, "guard")
	Stories.act("seed", tid, 2, "share")
	GameState.from_save(JSON.parse_string(JSON.stringify(GameState.to_save())))
	check(GameState.gold() == before and Stories.road_risk("a", tid) == 0.5 and Stories.road_risk(tid, "b") == 0.5 and Stories.road_risk("a", "b") == 1.0, "bell covers only local roads")
	var m: Market = GameState.markets[tid]
	m.stock.grain = 0.0
	GameState.Community.dawn(20)
	GameState.Community.dawn(20)
	check(m.available("grain") == 2, "shared seed supplies grain once each day")
	m.stock.grain = int(m.target.grain) - 1
	GameState.Community.dawn(21)
	check(m.available("grain") == int(m.target.grain), "supply capped at target")
	Stories.act("watch", tid, 1, "convoy")
	check(Stories.records().watch.choice == "guard" and GameState.gold() == before, "permanent decision")


func test_personal_stories() -> void:
	const Stories = preload("res://src/quests/stories.gd")
	var migrated := SaveSystem._migrate({"version": 17, "game": {"community": {"last": 10}}})
	check(migrated.version == SaveSystem.VERSION and migrated.game.community.stories.is_empty() and migrated.game.community.last == 10, "v17 keeps community history")
	GameState.new_game(887078)
	GameClock.set_time(8)
	var tid := "isle_2"
	GameState.current_town_id = tid
	check(not Stories.available("key", tid, 1), "strangers do not offer stories")
	Errands._record(tid, 1, "Delivery")
	Errands._record(tid, 2, "Letter")
	check(not Stories.available("loom", tid, 2), "loom needs a successful stall")
	var p := Errands.memory(tid, 2)
	p.shop = 1
	p.sales = 3
	GameState.player.cargo = {}
	check(Stories.begin("key", tid, 1) and Stories.begin("loom", tid, 2), "choose a friend for each story")
	check(not Stories.begin("key", tid, 2), "cannot retell an accepted story")
	GameState.add_cargo("herbs", 1)
	Stories.act("key", tid, 1, "give")
	check(Stories.stage("key") == "offer" and GameState.cargo_qty("herbs") == 1, "no partial hand-in")
	GameState.add_cargo("herbs", 1)
	GameState.add_cargo("cloth", 2)
	Stories.act("key", tid, 1, "give")
	Stories.act("loom", tid, 2, "give")
	check(GameState.cargo_qty("herbs") == 0 and GameState.cargo_qty("cloth") == 0, "both deliveries consumed")
	check(not Stories.available("key", tid, 2), "a story stays with its friend")
	Stories.act("key", tid, 1, "clinic")
	check(not Stories.records().key.has("choice"), "cannot decide early")
	GameClock.set_time(56)
	check(Stories.stage("key") == "middle" and Stories.stage("loom") == "waiting", "independent return dates")
	GameState.player.gold = 0
	Stories.act("key", tid, 1, "paid")
	check(Stories.stage("key") == "middle", "insufficient funds leave both paths open")
	Stories.act("key", tid, 1, "patient")
	GameClock.set_time(80)
	GameState.player.gold = 50
	Stories.act("loom", tid, 2, "paid")
	Stories.act("loom", tid, 2, "paid")
	check(GameState.gold() == 26 and Stories.stage("key") == "waiting", "pay only once while family waits")
	GameClock.set_time(104)
	check(Stories.stage("key") == "choice" and Stories.stage("loom") == "choice", "different paths reach decisions")
	var before := GameState.to_save()
	var gold := GameState.gold()
	Stories.act("loom", tid, 2, "guild")
	Stories.act("key", tid, 1, "home")
	check(GameState.gold() == gold + 120, "guild pays once")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(GameState.to_save()))
	GameState.from_save(saved)
	GameClock.set_time(128)
	Stories.act("loom", tid, 2, "guild")
	Stories.act("loom", tid, 2, "school")
	check(GameState.gold() == gold + 120 and Stories.records().loom.choice == "guild", "no duplicate payout or reversal after load")
	GameState.player.health = 1
	Stories.act("key", tid, 1, "tea")
	check(GameState.health() == GameState.health_max(), "family tea")
	GameState.player.health = 1
	Stories.act("key", tid, 1, "tea")
	check(GameState.health() == 1, "tea once daily")
	GameClock.set_time(152)
	Stories.act("key", tid, 1, "tea")
	check(GameState.health() == GameState.health_max(), "tea available next day")
	GameState.from_save(before)
	GameClock.set_time(104)
	Stories.act("loom", tid, 2, "school")
	Stories.act("key", tid, 1, "clinic")
	Errands._record(tid, 2, "Another errand")
	var m: Market = GameState.markets[tid]
	m.stock.herbs = 6
	m.stock.medicine = 2
	m.target.medicine = 3
	m.stock.wool = 4
	var cloth := m.available("cloth")
	GameState.Community.dawn(5)
	GameState.Community.dawn(5)
	check(m.available("medicine") == 3 and m.available("herbs") == 4, "dispensary uses herbs")
	check(m.available("cloth") == cloth + 2 and m.available("wool") == 2 and GameState.gold() == gold, "apprentices weave instead of payout")
	GameState.Community.dawn(6)
	check(m.available("herbs") == 4 and m.available("wool") == 1, "clinic cap and last fleece protected")


func test_community() -> void:
	const Public = preload("res://src/quests/community.gd")
	GameState.new_game(887078)
	var tid := "isle_2"
	GameState.current_town_id = tid
	var m: Market = GameState.markets[tid]
	GameState.player.gold = 500
	Errands._record(tid, 1, "First favour")
	var p := Errands.memory(tid, 1)
	check(Public.sponsor(p) != "", "one favour is not enough")
	Errands._record(tid, 1, "Second favour")
	p = Errands.memory(tid, 1)
	check(Public.sponsor(p) == "" and GameState.gold() == 460, "sponsor a shop")
	check(Public.sponsor(p) != "", "cannot fund twice")
	check(Ports.rent_warehouse(tid) == "", "rent a warehouse")
	Ports.put(tid, "grain", 1)
	check(Public.dedicate(tid) != "", "cannot donate a full warehouse")
	Ports.pull(tid, "grain", 1)
	check(Public.dedicate(tid) == "" and Ports.rent_warehouse(tid) != "", "public granary stays public")
	m.stock.grain = 20.0
	m.stock.wool = 10.0
	Public.dawn(2)
	Public.dawn(2)
	check(Public.relief_amount(p) == 25, "new stalls offer ordinary relief")
	check(m.available("grain") == 19 and p.sales == 1, "daily effects run once")
	m.stock.grain = 0.0
	Public.dawn(3)
	Public.dawn(4)
	check(m.available("grain") == 1 and p.sales == 3, "reserve relief and merchant growth")
	GameState.player.gold = 0
	check(not Public.can_help(p), "no same-day relief")
	GameClock.set_time(80.0)
	GameState.player.gold = 25
	check(not Public.can_help(p), "merchant bonus does not raise the crisis threshold")
	GameState.player.gold = 0
	check(Public.aid(p).contains("40 gold"), "merchant remembers the stall")
	check(GameState.gold() == 40 and p.has("helped"), "friend sends emergency gold")
	GameState.player.health = 1
	check(not Public.can_help(p), "one rescue per friend")
	Errands._record(tid, 2, "Delivered supplies")
	GameClock.set_time(110.0)
	var healer := Errands.memory(tid, 2)
	Public.aid(healer)
	check(GameState.health() == GameState.health_max() and GameState.gold() == 40, "a different friend sends medicine")
	Errands._record(tid, 1, "Third favour")
	GameState.player.gold = 0
	check(not Public.can_help(Errands.memory(tid, 1)) and Errands.memory(tid, 1).sales == 3, "new favour preserves shop and spent relief")
	var road: Dictionary = GameState.world.roads[0]
	var a := str(road.a)
	var b := str(road.b)
	GameState.player.gold = 5000
	Standing.add(a, 100.0)
	check(TradingHouse.hire(a, [{"town": a, "buy": "grain", "max": 999}, {"town": b, "buy": "", "max": 0}], 300, false) == "", "hire a road trader")
	var tr: Dictionary = GameState.traders[0]
	check(Public.release(tr) != "", "novices cannot take over")
	tr.trips = 4
	var purse := GameState.gold()
	check(Public.release(tr) == "" and GameState.traders.is_empty() and TradingHouse.dismiss(tr) == 0, "owner keeps the business")
	TradingHouse.tick(GameClock.total_hours + 240)
	check(tr.trips > 4 and GameState.gold() == purse, "owner trades independently")
	tr.guard = true
	tr.capital = 0
	TradingHouse.on_day()
	check(not tr.guard and GameState.gold() == purse, "owner cannot charge the player for a guard")
	var pos := GameState.world.town_position(a)
	var center := GameState.world.tile_of(pos)
	GameState.player.village = {"x": center.x, "y": center.y, "days": 4, "town": a, "trade": "weavers", "family": "Jem"}
	GameState.structures[center] = {"id": "chest", "storage": {}}
	GameState.structures[center + Vector2i.RIGHT] = {"id": "tent"}
	GameState.structures[center + Vector2i.LEFT] = {"id": "campfire"}
	GameState.structures[center].storage.grain = 1
	check(Public.station(pos) != "", "preserve camp contents before handover")
	GameState.structures[center].storage.clear()
	check(Public.station(pos) == "" and GameState.dismantle(center) != "" and GameState.storage_capacity(center) == 0, "dedicated camp protected")
	check(GameState.dismantle(center + Vector2i.RIGHT) != "" and GameState.dismantle(center + Vector2i.LEFT) != "", "fire and tent stay public")
	GameState.player.atlas = {"pages": [{"name": "Tower", "x": 1, "y": 2}, {"name": "Wreck", "x": 3, "y": 4}, {"name": "Shrine", "x": 5, "y": 6}]}
	Legacies.survey(pos, "publish")
	GameState.markets[a].stock.grain = 500.0
	GameState.markets[b].stock.grain = 0.0
	Public.dawn(GameState.world.roads.size() * 10)
	check(GameState.community.has("rival"), "publication creates a rival shipment")
	var snapshot: Dictionary = JSON.parse_string(JSON.stringify(GameState.to_save()))
	GameState.from_save(snapshot)
	check(GameState.community.routes.size() == 1 and Public.protected_tile(center) and GameState.community.stores.has(tid), "public works and independent trader persist")
	check(SaveSystem._migrate({"version": 15, "game": {}}).game.community == {"stories": {}}, "v15 migration")
	var journal := JournalWindow.new()
	add_child(journal)
	journal.open(pos)
	journal._show_public()
	check(journal._list.get_child_count() > 5, "community page populated")
	journal.close()
	journal.free()


func test_traders() -> void:
	GameState.new_game(777)
	TradingHouse.reset()
	var w := GameState.world
	var r0: Dictionary = w.roads[0]
	var a := str(r0.a)
	var b := str(r0.b)
	var p := TradingHouse.path(a, b)
	check(not p.is_empty() and float(p.length) > 10.0, "a road path between neighbours (%.0f tiles)" % float(p.get("length", 0.0)))
	check(Vector2i(p.points[0]) == Vector2i(w.town_by_id[a].tile) and Vector2i(p.points[-1]) == Vector2i(w.town_by_id[b].tile), "the path runs town to town")
	var far := str(w.towns[-1].id)
	check(not TradingHouse.path(a, far).is_empty() or a == far, "every town is reachable by road")
	check(TradingHouse.loss_chance(0.0, false) == 0.0, "no risk by daylight")
	check(TradingHouse.loss_chance(8.0, true) < TradingHouse.loss_chance(8.0, false), "a guard lowers the risk")
	var ma: Market = GameState.markets[a]
	var good := ""
	for g in ma.goods():
		if ma.is_producer(g) and Content.get_entry("goods", g).get("tradeable", true):
			good = g
			break
	check(good != "", "the first town makes something")
	var route := [{"town": a, "buy": good, "max": 999}, {"town": b, "buy": "", "max": 0}]
	GameState.player.gold = 5000
	check(TradingHouse.hire(a, route, 300, false) != "", "can't hire where you aren't Trusted")
	Standing.add(a, 60.0)
	check(TradingHouse.route_problem([{"town": a, "buy": "", "max": 0}]) != "", "a route needs two stops")
	check(TradingHouse.route_problem([{"town": a, "buy": "", "max": 0}, {"town": b, "buy": "", "max": 0}]) != "", "a route must buy something")
	check(TradingHouse.hire(a, route, 300, false) == "", "hired a trader")
	check(GameState.gold() == 5000 - 300 - TradingHouse.hire_fee(), "paid the fee and the stake")
	var tr: Dictionary = GameState.traders[0]
	check("Cargo: empty" in tr.log[-1] and "Purse: 300" in tr.log[-1], "first manifest records both cargo and stake")
	check(int(tr.cargo.get(good, 0)) > 0, "they buy at the first stop (%d %s)" % [int(tr.cargo.get(good, 0)), good])
	var autonomous := tr.duplicate(true)
	autonomous.route[0].buy = TradingHouse.CAPTAIN
	autonomous.route[0].max = 0
	autonomous.stop = 0
	autonomous.independent = true
	autonomous.capital = 750
	autonomous.cargo = {}
	autonomous.paid = {}
	check(TradingHouse.route_problem(autonomous.route) == "", "automatic road orders need no price ceiling")
	var former_gold := GameState.gold()
	var former_log: Array = autonomous.log.duplicate()
	var former_prices := GameState.known_prices.duplicate(true)
	GameState.known_prices.erase(b)
	TradingHouse._trade_at(autonomous, a)
	check(GameState.gold() == former_gold and int(autonomous.capital) == 750 and autonomous.cargo.is_empty(), "independent owner retains surplus and skips unknown markets")
	check(autonomous.log == former_log, "no report from an independent trader")
	GameState.known_prices = former_prices
	var gold0 := GameState.gold()
	var stock_b: float = GameState.markets[b].stock.get(good, 0.0)
	GameClock.advance(TradingHouse.travel_hours(a, b) + 3.0)
	check(int(tr.trips) >= 1, "they reach the next stop")
	check(tr.cargo.get(good, 0) == 0 or int(tr.losses) > 0, "and sell there")
	check(GameState.markets[b].stock.get(good, 0.0) > stock_b or int(tr.losses) > 0, "through the real market")
	check(GameState.price_age(b) < 3.5, "their visit freshens your prices for that town")
	GameClock.advance(24.0 * 4)
	check(int(tr.trips) >= 3, "they keep working the route (%d legs)" % int(tr.trips))
	check(GameState.gold() + int(tr.capital) != gold0 + 300 or int(tr.profit) > 0 or int(tr.losses) > 0, "money moves")
	var pos := TradingHouse.position(tr)
	check(pos.is_finite(), "a trader has a place in the world")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(GameState.to_save()))
	GameState.new_game(1)
	GameState.from_save(saved)
	check(GameState.traders.size() == 1 and int(GameState.traders[0].trips) == int(tr.trips), "traders survive a save")
	var tr2: Dictionary = GameState.traders[0]
	var g1 := GameState.gold()
	var back := TradingHouse.dismiss(tr2)
	check(GameState.traders.is_empty() and GameState.gold() == g1 + back, "dismissing hands back the stake")
	# Wages come out of the purse when the stake is gone; with nothing, they quit.
	Standing.add(a, 60.0)
	GameState.player.gold = 1000
	TradingHouse.hire(a, route, 50, true)
	var tr3: Dictionary = GameState.traders[-1]
	tr3.capital = 0
	GameState.player.gold = 0
	TradingHouse.on_day()
	check(not GameState.traders.has(tr3), "an unpaid trader quits")


func _find_object(w: WorldModel, id: String) -> Vector2i:
	return Console.find_object(w, Vector2i(w.size_chunks / 2, w.size_chunks / 2) * w.chunk_size, Content.index_of("tiles", id))


func test_wild_finds() -> void:
	GameState.new_game(777)
	var w := GameState.world
	for id in ["herb_patch", "glowcap", "gem_rock"]:
		check(_find_object(w, id) != Vector2i.MAX, "%s grows somewhere near the middle" % id)
	var herb := _find_object(w, "herb_patch")
	var msg := Mining.strike(Mining.at_tile(herb))
	check(msg == "You gather the herb patch." and _ground_qty("herbs") >= 1, "herbs gathered by hand: " + msg)
	check(w.base_object_at(herb.x, herb.y) == Content.index_of("tiles", "herb_patch_bare"), "cropped herbs show bare")
	# Glowcaps: only in the dark.
	var cap := _find_object(w, "glowcap")
	GameClock.set_time(12.0)
	var m := Mining.at_tile(cap)
	check(not Mining.open_now(m.def), "glowcaps are shut at noon")
	check(Mining.strike(m).contains("after dark") and _ground_qty("glowcap") == 0, "and can't be picked by day")
	check(Mining.prompt(w.tile_center(cap) + Vector2(0, 10), Vector2.UP).contains("after dark"), "the hint says to come back at night")
	GameClock.set_time(23.0)
	check(Mining.strike(Mining.at_tile(cap)) == "You pick the glowcaps." and _ground_qty("glowcap") >= 1, "picked at night")
	var glow := GlowLayer.new()
	add_child(glow)
	await get_tree().process_frame
	check(glow._glow.has(Content.index_of("tiles", "glowcap")), "glowcaps glow")
	glow.queue_free()
	# Gems need a pickaxe and several hits.
	var gem := _find_object(w, "gem_rock")
	var gm := Mining.at_tile(gem)
	check(Mining.strike(gm).contains("pickaxe"), "gems need a pickaxe")
	GameState.add_cargo("pickaxe", 1)
	for i in int(gm.def.hits):
		Mining.strike(Mining.at_tile(gem))
	check(_ground_qty("gems") >= 1, "the outcrop gives gems (%d)" % _ground_qty("gems"))
	check(Mining.at_tile(gem).is_empty(), "and is gone")
	# Who wants them: no town makes them, and the right towns pay over the odds.
	var best := 0.0
	for tid in GameState.markets:
		var mk: Market = GameState.markets[tid]
		check(not mk.is_producer("gems") and not mk.is_producer("glowcap") and not mk.is_producer("herbs"), "nobody makes rare finds (%s)" % tid)
		if mk.is_consumer("gems"):
			best = maxf(best, mk.price("gems") / float(Content.get_entry("goods","gems").base_price))
	check(best > 1.5, "cities pay well for gems (x%.2f)" % best)
	check(Content.get_entry("structures", "apothecary").workshop.output == "medicine", "an apothecary turns herbs into medicine")


func test_sites() -> void:
	GameState.new_game(777)
	var w := GameState.world
	check(w.sites.size() > 60, "the wild is dotted with places (%d)" % w.sites.size())
	var kinds := {}
	for s in w.sites:
		kinds[s.type] = true
		check(w.is_walkable(s.tile) and w.is_walkable(s.tile + Vector2i(0, 1)), "%s stands on clear ground" % s.id)
		for t in w.towns:
			check(Vector2(t.tile).distance_to(Vector2(s.tile)) > float(t.layout.max_radius) + 10.0, "%s keeps clear of %s" % [s.id, t.name])
	check(kinds.size() == Content.ids("sites").size(), "every kind of site appears (%s)" % str(kinds.keys()))
	var again := WorldGen.generate(777)
	check(again.sites.size() == w.sites.size() and again.sites[5].tile == w.sites[5].tile, "sites are deterministic")
	# A runtime wreck must invalidate a previously empty chunk without moving.
	var point := w.town_position(w.towns[0].id)
	check(Sites.near(point).is_empty(), "no site at the plaza")
	Ports.register_wreck({"id": "test_wreck", "tile": [w.tile_of(point).x, w.tile_of(point).y]})
	check(Sites.near(point).get("id") == "test_wreck", "new shipwreck refreshes nearby sites")
	for site in w.sites:
		check(Sites.near(Sites.base_of(site)) == site, "interaction cache finds %s" % site.id)
	# Searching a ruin: loot once, then nothing.
	var ruin: Dictionary = w.sites.filter(func(s): return s.type == "ruin")[0]
	var loot := Sites.loot_for(ruin)
	check(not loot.is_empty() and int(loot.get("stone", 0)) >= 1, "a ruin has something in it: %s" % str(loot))
	GameClock.set_time(12.0)
	var gold := GameState.gold()
	var r := Sites.use(ruin)
	check(not r.has("wake") and str(r.msg).begins_with("You search the ruined tower"), "searched by day: " + str(r.msg))
	check(GameState.gold() == gold + roundi(int(loot.get("gold", 0)) * Danger.loot_mult(Danger.level_at(Sites.base_of(ruin)))), "found its gold (scaled by the country's danger)")
	check(_ground_qty("stone") >= int(loot.stone), "its goods pop out")
	check(Sites.is_spent(ruin) and Sites.use(ruin).msg == "There's nothing left here.", "only once")
	# At night a ruin wakes something.
	var ruin2: Dictionary = w.sites.filter(func(s): return s.type == "ruin")[1]
	GameClock.set_time(GameClock.total_hours + 11.0)
	check(Sites.use(ruin2).has("wake"), "searching a ruin at night wakes its sleepers")
	# A wreck carries trade goods.
	var wreck: Dictionary = w.sites.filter(func(s): return s.type == "wreck")[0]
	var wl := Sites.loot_for(wreck)
	var trade_goods := 0
	for g in wl:
		if g != "gold":
			trade_goods += int(wl[g])
	check(trade_goods >= 2, "a wreck's cargo is still there: %s" % str(wl))
	var near_road := false
	for dy in range(-9, 10):
		for dx in range(-9, 10):
			if w.is_paved(wreck.tile + Vector2i(dx, dy)):
				near_road = true
	check(near_road, "a wreck lies beside a road")
	# A shrine heals once a day.
	var shrine: Dictionary = w.sites.filter(func(s): return s.type == "shrine")[0]
	GameState.damage_player(60.0)
	check(Sites.use(shrine).get("rest", false) and GameState.health() == GameState.health_max(), "a shrine heals")
	check(not Sites.use(shrine).get("rest", false), "but once a day")
	GameClock.set_time(GameClock.total_hours + 24.0)
	check(not Sites.is_spent(shrine), "and again tomorrow")
	# Seeing and saving.
	var fresh: Dictionary = w.sites.filter(func(s): return not GameState.sites.has(str(s.id)))[0]
	var seen := Sites.look_around(Sites.base_of(fresh))
	check(seen.has(fresh) and Sites.is_seen(str(fresh.id)), "walking by a place marks it found")
	var data := GameState.to_save()
	GameState.from_save(JSON.parse_string(JSON.stringify(data)))
	check(Sites.is_spent(GameState.world.site_by_id[ruin.id]) and Sites.is_seen(str(fresh.id)), "searched and found places survive a save")


func test_bounty() -> void:
	GameState.new_game(777)
	var w := GameState.world
	var bt: QuestTemplate = GameState.quests.template("bounty")
	check(bt != null, "bounty quests exist")
	var q: Dictionary = {}
	var tid := ""
	for t in w.towns:
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		q = bt.generate({"town": t, "market": GameState.markets[t.id], "world": w, "rng": rng})
		if not q.is_empty():
			tid = t.id
			break
	check(not q.is_empty(), "some town posts a bounty")
	q.template = "bounty"
	q.town_id = tid
	q.state = "offer"
	check(GameState.quests.accept(q) == "", "accepted")
	var lair := BountyQuest.lair_pos(q)
	check(w.is_paved(w.tile_of(lair)), "the lair is on the road")
	check(w.nearest_town(lair).distance / w.tile_size >= 40.0, "well out of town")
	check(int(q.reward_gold) > 30, "pays (%d)" % int(q.reward_gold))
	var mob := str(q.data.mob)
	Events.mob_killed.emit(mob, lair + Vector2(9999, 0))
	check(int(q.data.killed) == 0, "kills far from the lair don't count")
	Events.mob_killed.emit("not_" + mob, lair)
	check(int(q.data.killed) == 0, "other creatures don't count")
	for i in int(q.data.need):
		Events.mob_killed.emit(mob, lair + Vector2(20, 0))
	check(BountyQuest.remaining(q) == 0, "the pack is dealt with")
	check(not GameState.quests.can_turn_in(q, str(q.data.road_to)), "hand it in where it was posted")
	var gold := GameState.gold()
	check(GameState.quests.turn_in(q, tid) and GameState.gold() > gold, "paid on return")
	check(Standing.points(tid) > 0.0, "and the town thinks better of you")


func test_snow_camera() -> void:
	var flake := Vector3(101, 49, 31)
	var camera := Transform2D.IDENTITY.scaled(Vector2(3, 3))
	var before := WeatherLayer._snow_position(flake, camera)
	camera.origin += Vector2(-90, 30)
	check(WeatherLayer._snow_position(flake, camera).is_equal_approx(before + camera.origin), "snow follows terrain during a pan")
	camera = camera.scaled(Vector2(2, 2))
	check(WeatherLayer._snow_position(flake, camera).is_equal_approx((before + Vector2(-90, 30)) * 2), "snow follows world zoom")


func test_weather() -> void:
	GameState.new_game(777)
	Weather.forced = ""
	var seen := {}
	for b in 400:
		seen[Weather.state_at(b * 6.0 + 0.5)] = true
	check(seen.has("clear") and seen.has("rain") and seen.has("storm") and seen.has("fog"), "all kinds of weather happen: %s" % str(seen.keys()))
	for b in 400:
		var h := b * 6.0 + 0.5
		if Weather.state_at(h) == "fog":
			check(fposmod(floorf(h / 6.0) * 6.0, 24.0) < 10.0, "fog only by night and morning (hour %.0f)" % h)
	check(Weather.state_at(100.0) == Weather.state_at(100.0), "weather is a pure function of time")
	GameState.player.transport = "ox_wagon"
	Weather.forced = "clear"
	var dry := GameState.speed_mult(false)
	Weather.forced = "storm"
	check(GameState.speed_mult(false) < dry, "a storm bogs a wagon down off the road")
	check(GameState.speed_mult(true) == float(Content.get_entry("transports", "ox_wagon").road_speed), "roads stay good")
	GameState.player.transport = "pack_mule"
	check(GameState.speed_mult(false) == float(Content.get_entry("transports", "pack_mule").offroad_speed), "a mule doesn't care")
	check(Weather.sight_mult() < 1.0, "creatures see less in a storm")
	Weather.forced = ""
	GameState.player.transport = ""


func test_perishables() -> void:
	GameState.new_game(4242)
	var w := GameState.world
	var tid: String = w.towns[0].id
	GameState.player.gold = 5000
	GameClock.set_time(100.0)
	check(Perish.is_perishable("fish") and Perish.is_perishable("berries"), "fish and berries perish")
	check(not Perish.is_perishable("smoked_fish") and not Perish.is_perishable("grain"), "smoked fish and grain keep")
	check(GameState.buy(tid, "fish", 4) == 4, "bought fish")
	check(is_equal_approx(float(Perish.pack().fish), 100.0), "fish are as fresh as the hour they were bought")
	check(is_equal_approx(Perish.value_mult("fish"), 1.0), "fresh fish fetch full price")
	GameClock.set_time(148.0)  # two days on
	var m := Perish.value_mult("fish")
	check(m < 0.75 and m > Content.cfg_f("perish.floor", 0.25), "two-day-old fish are worth less (%.2f)" % m)
	check(Perish.price("fish", 20) < 20 and Perish.price("grain", 20) == 20, "the sale price drops for fish only")
	check(Perish.status("fish").contains("Goes off in"), "the pack says when: " + Perish.status("fish"))
	var sp: int = GameState.markets[tid].sell_price("fish")
	var gold := GameState.gold()
	var aged0 := Perish.price("fish", sp)
	GameState.sell(tid, "fish", 1)
	var aged := aged0
	check(GameState.gold() - gold == aged and aged < sp, "selling aged fish pays the aged price (%d, fresh %d)" % [aged, sp])
	# Buying more blends the lot's age.
	GameState.buy(tid, "fish", 3)
	check(float(Perish.pack().fish) > 100.0 and float(Perish.pack().fish) < 148.0, "a fresh batch blends in (%.1f)" % float(Perish.pack().fish))
	# A chest keeps their age.
	var t := _open_tile(w)
	GameState.add_cargo("timber", 3)
	GameState.add_cargo("tools", 1)
	check(GameState.build("chest", t) == "", "built a chest")
	var made := float(Perish.pack().fish)
	GameState.store(t, "fish", 9999)
	check(GameState.cargo_qty("fish") == 0 and not Perish.pack().has("fish"), "fish into the chest")
	check(is_equal_approx(float(GameState.structure_at(t).fresh.fish), made), "the chest remembers how old they are")
	GameState.take(t, "fish", 9999)
	check(is_equal_approx(float(Perish.pack().fish), made), "and they come out just as old")
	# Things on the ground keep their age too.
	var gid := GameState.drop_on_ground("berries", 2, w.tile_center(t), Vector2.INF, 0.0, 90.0)
	GameState.pick_up(gid)
	check(is_equal_approx(float(Perish.pack().berries), 90.0), "berries picked up off the ground are as old as when dropped")
	# A save keeps the ages.
	var data: Dictionary = JSON.parse_string(JSON.stringify(GameState.to_save()))
	GameState.from_save(data)
	check(is_equal_approx(float(Perish.pack().fish), made) and GameState.cargo_qty("fish") > 0, "ages survive a save")
	# They go off.
	GameClock.set_time(90.0 + Perish.days("berries") * 24.0 + 1.0)
	GameState.add_cargo("smoked_fish", 2)
	Perish.tick()
	check(GameState.cargo_qty("berries") == 0 and not Perish.pack().has("berries"), "rotten berries are thrown out")
	check(GameState.cargo_qty("fish") > 0, "the fish are younger and still in the pack")
	GameClock.set_time(made + Perish.days("fish") * 24.0 + 1.0)
	Perish.tick()
	check(GameState.cargo_qty("fish") == 0 and GameState.cargo_qty("smoked_fish") == 2, "fish rot, smoked fish keep")
	GameState.add_cargo("fish", 2)
	GameState.handle_death()
	check(Perish.pack().is_empty(), "death empties the freshness map with the pack")


func test_tolls() -> void:
	GameState.new_game(4242)
	var w := GameState.world
	check(w.bridges.size() > 0 and w.bridge_tiles.size() > 0, "road bridges are recorded (%d)" % w.bridges.size())
	var b: Dictionary = w.bridges[0]
	var any_deck := false
	for t in w.bridge_tiles:
		if int(w.bridge_tiles[t]) == 0 and w.bridge_at(t) == 0:
			any_deck = true
	check(any_deck, "bridge_at finds a bridge's deck")
	check(w.bridge_at(w.towns[0].tile) == -1, "a town square is no bridge")
	# Fords: the back way.
	check(w.fords.size() > 0, "rivers have fords (%d)" % w.fords.size())
	var ford := Content.index_of("tiles", "ford")
	for f in w.fords:
		check(w.tile_at(f.x, f.y) == ford or w.tile_at(f.x + 1, f.y) == ford or w.tile_at(f.x, f.y + 1) == ford, "ford at %s is shallow water" % str(f))
		for br in w.bridges:
			check(Vector2(br.mid).distance_to(Vector2(f)) >= Content.cfg_f("fords.bridge_gap_tiles", 50.0) - 2.0, "ford %s is well away from the bridges" % str(f))
	var ft := w.fords[0] as Vector2i
	var fc := ft
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			if w.tile_at(ft.x + dx, ft.y + dy) == ford:
				fc = ft + Vector2i(dx, dy)
	check(w.is_walkable(fc) and not w.is_paved(fc), "a ford is walkable, off the road")
	check(w.ground_speed(fc) < 1.0 and w.ground_speed(fc, true) < w.ground_speed(fc), "wading is slow, slower with wheels")
	check(w.ground_speed(w.towns[0].tile) == 1.0, "the town square is not")
	var again := WorldGen.generate(4242)
	check(again.fords == w.fords and again.bridges.size() == w.bridges.size(), "fords and bridges are deterministic")
	# Bridge toll by weight.
	check(Tolls.bridge_due() == 0, "an empty pack crosses free")
	GameState.player.transport = "ox_wagon"
	GameState.add_cargo("stone", 10)  # 40 weight
	check(Tolls.bridge_due() == ceili(40 * Content.cfg_f("tolls.bridge_per_weight", 0.1)), "toll by weight (%d)" % Tolls.bridge_due())
	GameState.player.gold = 100
	var r := Tolls.pay(Tolls.bridge_due(), "the bridge", w.towns[0].id, 0.99)
	check(r.ok and GameState.gold() == 100 - Tolls.bridge_due(), "paid: " + str(r.msg))
	GameState.player.gold = 1
	r = Tolls.pay(Tolls.bridge_due(), "the bridge", w.towns[0].id, 0.99)
	check(not r.ok and GameState.gold() == 1, "can't pay, turned back: " + str(r.msg))
	# Searches seize contraband.
	GameState.player.gold = 100
	var tid: String = w.towns[0].id
	Standing.add(tid, 30.0)
	GameState.add_cargo("brandy", 3)
	r = Tolls.pay(Tolls.bridge_due(), "the bridge", tid, 0.99)
	check(GameState.cargo_qty("brandy") == 3, "no search on a lucky roll")
	var before := Standing.points(tid)
	var gold := GameState.gold()
	r = Tolls.pay(Tolls.bridge_due(), "the bridge", tid, 0.0)
	check(GameState.cargo_qty("brandy") == 0 and str(r.msg).contains("seize 3"), "searched: " + str(r.msg))
	check(GameState.gold() < gold - Tolls.bridge_due() and Standing.points(tid) < before, "fined, and standing lost")
	check(GameState.cargo_qty("stone") == 10, "lawful goods are left alone")
	# City gates.
	var city: String = w.towns[1].id
	GameState.growth[city] = {"p": 0.0, "band": Content.cfg_i("tolls.gate_band", 3), "supplied": 0.0}
	check(Tolls.gated(city) and Tolls.gate_due(city) > Tolls.bridge_due(), "a city gate charges more (%d)" % Tolls.gate_due(city))
	GameState.growth[city].band = 1
	check(not Tolls.gated(city) and Tolls.gate_due(city) == 0, "a village has no gate")
	GameState.growth[city].band = 3
	gold = GameState.gold()
	check(Tolls.sneak_in(city, 0.99).begins_with("You slip into") and GameState.gold() == gold, "the back way in is free if the watch doesn't see you")
	var caught := Tolls.sneak_in(city, 0.0)
	check(caught.contains("watch catches you") and GameState.gold() < gold, "caught coming in the back way: " + caught)
	Standing.add(city, 500.0)
	check(Tolls.gate_due(city) == 0, "Honoured: the gate waves you through")
	GameState.player.transport = ""


func test_fog() -> void:
	GameState.new_game(4242)
	var w := GameState.world
	var start: String = w.towns[0].id
	var n0 := Fog.explored_count()
	check(n0 > 0 and n0 < w.size_chunks * w.size_chunks / 10, "the map starts mostly hidden (%d chunks seen)" % n0)
	check(Fog.is_explored(w.town_position(start)) and Fog.town_known(start), "the start town is on the map")
	var far: Dictionary = {}
	for t in w.towns:
		if not Fog.town_known(t.id):
			far = t
			break
	check(not far.is_empty(), "far towns are hidden until found")
	var pos := w.town_position(far.id) + Vector2(400, 0)
	check(Fog.reveal(pos, 40.0) > 0 and Fog.is_explored(pos), "walking somewhere reveals it")
	check(Fog.reveal(pos, 40.0) == 0, "and only once")
	# Hearing of a town puts it on the map.
	var heard: Dictionary = {}
	for t in w.towns:
		if not Fog.town_known(t.id):
			heard = t
			break
	if not heard.is_empty():
		GameState.record_prices(heard.id)
		check(Fog.town_known(heard.id), "a town whose prices you heard of shows on the map")
	# Maps for sale.
	GameState.player.gold = 1000
	var price := Fog.map_price(start)
	var before := Fog.explored_count()
	check(Fog.buy_map(start) == "" and GameState.gold() == 1000 - price, "bought the local map for %d" % price)
	check(Fog.explored_count() > before + 100, "it fills in a big stretch (%d -> %d)" % [before, Fog.explored_count()])
	check(Fog.buy_map(start) != "" and GameState.gold() == 1000 - price, "only once per town")
	check(Fog.explored_fraction() > 0.0 and Fog.explored_fraction() < 1.0, "explored fraction %.2f" % Fog.explored_fraction())
	# Saving.
	var bytes := GameState.explored.duplicate()
	var data: Dictionary = JSON.parse_string(JSON.stringify(GameState.to_save()))
	check(str(data.explored).length() < 4000, "fog saves small (%d chars)" % str(data.explored).length())
	GameState.from_save(data)
	check(GameState.explored == bytes and Fog.has_map(start), "fog and bought maps survive a save")
	# A save from before fog reveals round the towns you had visited.
	data.erase("explored")
	data.visited = {start: true}
	GameState.from_save(data)
	check(Fog.is_explored(w.town_position(start)) and Fog.explored_count() < bytes.count(1), "an old save opens with the ground round its towns revealed")
	var img := Fog.overlay_image()
	check(img.get_width() == w.size_chunks and img.get_pixelv(w.chunk_of_tile(w.towns[0].tile)).a == 0.0, "the map overlay is clear over explored ground")


func test_smugglers() -> void:
	GameState.new_game(4242)
	var w := GameState.world
	var tid: String = w.towns[0].id
	check(Smugglers.contraband().size() >= 2, "there is contraband: %s" % str(Smugglers.contraband()))
	for g in Smugglers.contraband():
		check(not GameState.markets[tid].goods().has(g), "no market deals in %s" % g)
	check(Smugglers.night_of(12.0) == -1 and Smugglers.night_of(23.0) == 0 and Smugglers.night_of(26.0) == 0 and Smugglers.night_of(47.0) == 1, "nights are numbered by the day they began")
	var t := _open_tile(w)
	GameState.add_cargo("timber", 2)
	check(GameState.build("campfire", t) == "", "lit a campfire")
	GameState.structures[t].lit_until = 99999.0
	var came := 0
	var away := 0
	for night in 30:
		if Smugglers.visits(t, night * 24.0 + 23.9):
			came += 1
		else:
			away += 1
		check(not Smugglers.visits(t, night * 24.0 + 13.0), "never by day")
	check(came > 3 and away > 3, "some nights a smuggler comes, some not (%d of 30)" % came)
	var night := -1
	for k in 30:
		if Smugglers.visits(t, k * 24.0 + 23.9):
			night = k
			break
	var h := night * 24.0 + 23.9
	GameState.structures[t].lit_until = h - 1.0
	check(not Smugglers.visits(t, h), "not to a cold fire")
	GameState.structures[t].lit_until = 99999.0
	GameClock.set_time(h)
	var sm := Smugglers.near(w.tile_center(t) + Vector2(20, 0), 4.0)
	check(not sm.is_empty() and sm.tile == t and int(sm.night) == night, "found the smuggler by the fire")
	check(Smugglers.near(w.tile_center(t) + Vector2(2000, 0), 4.0).is_empty(), "but not from far off")
	var st := Smugglers.stock(t, night)
	check(not st.is_empty(), "they have goods")
	var g: String = st.keys()[0]
	check(Content.get_entry("goods", g).get("contraband", false) and int(st[g].price) < int(Content.get_entry("goods", g).base_price), "cheap contraband: %s at %d" % [g, int(st[g].price)])
	GameState.player.gold = 500
	check(Smugglers.buy_from(t, night, g) == "" and GameState.cargo_qty(g) == 1 and GameState.gold() == 500 - int(st[g].price), "bought one")
	var st2 := Smugglers.stock(t, night)
	check((int(st2[g].qty) if st2.has(g) else 0) == int(st[g].qty) - 1, "their stock goes down")
	var gold := GameState.gold()
	check(Smugglers.sell_to(t, night, g) == "" and GameState.gold() == gold + Smugglers.offer(g), "they take it back cheap")
	check(Smugglers.sell_to(t, night, "grain") != "", "but only their own kind of goods")
	# Fencing in a tavern.
	GameState.add_cargo(g, 20)
	var fp := Smugglers.fence_price(tid, g)
	check(fp > 0, "the tavern pays %d for %s" % [fp, g])
	gold = GameState.gold()
	var cap := Content.cfg_i("smugglers.fence_per_day", 12)
	check(Smugglers.fence(tid, g, 9999) == cap and GameState.gold() == gold + fp * cap, "fenced a day's worth")
	check(Smugglers.fence_left(tid) == 0 and Smugglers.fence(tid, g, 1) == 0, "the keeper won't take more today")
	GameClock.set_time(GameClock.total_hours + 24.0)
	check(Smugglers.fence_left(tid) == cap, "tomorrow they will")
	check(Smugglers.fence(tid, "grain", 1) == 0, "only contraband goes under the counter")
	# Pedlars won't touch it.
	GameState.add_cargo(g, 1)
	check(Pedlars.sell_to(0, Pedlars.state(0, GameClock.total_hours), g) != "", "pedlars won't buy contraband")


# --- "New features" list: danger by region, gear, regrowth, town buildings, townsfolk, map zoom ---

func test_danger() -> void:
	GameState.new_game(4242)
	var w := GameState.world
	var start := w.tile_center(w.towns[0].tile)
	check(Danger.level_at(start) <= 2, "the starting town is in tame country: %d" % Danger.level_at(start))
	var far := start
	for t in w.towns:
		if w.tile_center(t.tile).distance_to(start) > far.distance_to(start):
			far = w.tile_center(t.tile)
	check(Danger.level_at(far) > Danger.level_at(start), "the far side is wilder (%d > %d)" % [Danger.level_at(far), Danger.level_at(start)])
	var wolf := Content.get_entry("mobs", "wolf")
	var d1 := Danger.scaled_def(wolf, 1)
	var d5 := Danger.scaled_def(wolf, 5)
	check(is_equal_approx(float(d1.hp), float(wolf.hp)), "level 1 leaves a wolf as it is")
	check(float(d5.hp) > float(wolf.hp) and float(d5.damage) > float(wolf.damage), "level 5 wolves are tougher")
	check(float(d5.speed) <= float(wolf.speed) * Content.cfg_f("danger.max_speed_mult", 1.1) + 0.01, "but never much quicker")
	check(str(d5.name).begins_with("Dire"), "and have a name to match: " + str(d5.name))
	check(float(Content.get_entry("mobs", "wolf").hp) == float(wolf.hp), "scaling never touches the content")
	check(Danger.loot_mult(3) > 1.0, "places in wilder country pay more")


func test_gear() -> void:
	GameState.new_game(4242)
	GameState.player.cargo = {}
	check(Gear.best("axe") == "", "no axe in an empty pack")
	GameState.add_cargo("axe", 1)
	GameState.add_cargo("steel_axe", 1)
	check(Gear.best("axe") == "steel_axe", "the best axe is used")
	check(Gear.power("axe") == 2, "steel fells in half the strokes")
	GameState.remove_cargo("steel_axe", 1)
	var dur := Gear.durability("axe")
	for i in dur - 1:
		Gear.use("axe")
	check(Gear.uses_left("axe") == 1, "an axe wears with use")
	check(Gear.repair_cost("axe") > 0, "a worn axe costs something to mend")
	var msg := Gear.use("axe")
	check(GameState.cargo_qty("axe") == 0 and msg.contains("breaks"), "a spent axe breaks: " + msg)
	check(not GameState.player.wear.has("axe"), "its wear is forgotten")
	GameState.add_cargo("pickaxe", 1)
	Gear.use("pickaxe")
	GameState.player.gold = 500
	check(Gear.repair("pickaxe") == "" and Gear.uses_left("pickaxe") == Gear.durability("pickaxe"), "the smith mends a pickaxe")
	check(Gear.can_upgrade("pickaxe") != "", "steel needs ore")
	GameState.add_cargo("iron_ore", 3)
	var gold := GameState.gold()
	check(Gear.upgrade("pickaxe") == "", "the smith forges steel")
	check(GameState.cargo_qty("steel_pickaxe") == 1 and GameState.cargo_qty("pickaxe") == 0 and GameState.cargo_qty("iron_ore") == 0, "iron and ore became steel")
	check(GameState.gold() < gold, "and it cost gold")
	check(Gear.weapon_bonus() == 0.0, "bare-handed: no weapon bonus")
	check(Gear.buy("sword") == "" and Gear.weapon_bonus() > 0.0, "a bought sword hits harder")
	check(not Content.get_entry("goods", "sword").get("tradeable", true), "swords are gear, not market goods")
	var m := {"key": Vector2i(1, 1), "def": {"tool": "pickaxe", "hits": 4, "yield": {}}, "name": "test rock", "rect": Rect2(16, 16, 16, 16)}
	Mining.reset()
	Mining.strike(m)
	check(Gear.uses_left("steel_pickaxe") == Gear.durability("steel_pickaxe") - 1, "a strike wears the pick")
	GameState.handle_death()
	check(GameState.player.wear.is_empty(), "death forgets all wear")


func test_regrow() -> void:
	GameState.new_game(4242)
	var w := GameState.world
	var t := Vector2i(10, 10)
	GameState.player_px = Vector2(-99999, -99999)
	w.removed[t] = GameClock.total_hours + 2.0
	GameState._regrow()
	check(w.removed.has(t), "not back before its time")
	w.removed[t] = GameClock.total_hours - 1.0
	GameState.player_px = w.tile_center(t)
	GameState._regrow()
	check(w.removed.has(t), "never grows back in front of you")
	GameState.player_px = Vector2(-99999, -99999)
	GameState._regrow()
	check(not w.removed.has(t), "grows back out of sight")
	w.removed[t] = INF
	GameState._regrow()
	check(w.removed.has(t), "INF never grows back")
	check(Mining.respawn_hours({"material": "wood"}) < Mining.respawn_hours({}), "trees come back sooner than rock")
	w.removed[Vector2i(3, 4)] = 123.0
	var d := GameState.to_save()
	GameState.from_save(d)
	check(is_equal_approx(float(GameState.world.removed.get(Vector2i(3, 4), 0.0)), 123.0), "regrow time survives a save")
	check(float(GameState.world.removed.get(t, 0.0)) == INF, "and so does never")
	GameState.player_px = Vector2.INF


func test_town_services() -> void:
	GameState.new_game(4242)
	var w := GameState.world
	var missing := 0
	var stable_ok := true
	for t in w.towns:
		var tabs := TownNode.services(t).map(func(s): return str(s.tab))
		for need in ["Market", "Notices", "Inn", "Tavern", "Smithy", "Traders", "Workshop"]:
			if not tabs.has(need):
				missing += 1
		if tabs.has("Stable") != TownNode.has_stable(t):
			stable_ok = false
	check(missing == 0, "every town has its service buildings (%d missing)" % missing)
	check(stable_ok, "a town shows a stable building exactly when it sells animals")
	var t0: Dictionary = w.towns[0]
	var inns := TownNode.services(t0).filter(func(s): return s.tab == "Inn")
	check(not inns.is_empty(), "the first town has an inn")
	if inns.is_empty():
		return
	var r: Rect2 = inns[0].rect
	var door := Vector2(r.get_center().x, r.end.y + 4.0)
	check(str(TownNode.service_near(t0, door).get("tab", "")) == "Inn", "standing at the inn's door finds the inn")
	check(TownNode.service_near(t0, door + Vector2(0, 2000)).is_empty(), "nothing far from any building")
	check(Visuals.has_sprite("trading_house") or Visuals.sprite("trading_house").get_size() == Visuals.sprite("house").get_size(), "a building with no art borrows its stand-in")


func test_errands() -> void:
	GameState.new_game(4242)
	var w := GameState.world
	var tid := str(w.towns[0].id)
	var n1 := Errands.person_name(tid, 0)
	check(n1 == Errands.person_name(tid, 0) and n1 != "", "people keep their names: " + n1)
	var found: Dictionary = {}
	var idx := -1
	for day in 8:
		for i in 8:
			var q := Errands.offer(tid, i)
			if not q.is_empty() and str(q.data.kind) == "fetch":
				found = q
				idx = i
				break
		if not found.is_empty():
			break
		GameClock.set_time(GameClock.total_hours + 24.0)
	check(not found.is_empty(), "someone in town has an errand within a few days")
	if found.is_empty():
		return
	check(str(Errands.offer(tid, idx).get("offer_id", "")) == str(found.offer_id), "the same person asks the same thing all day")
	check(GameState.quests.offers_for(tid).filter(func(q): return str(q.template) == "errand").is_empty(), "errands never go on the notice board")
	check(GameState.quests.accept(found) == "", "accept an errand")
	check(Errands.offer(tid, idx).is_empty(), "no second errand from them while one's open")
	check(not Errands.can_hand_in(found, tid, idx), "can't hand in without the goods")
	GameState.player.gold = 0
	GameState.player.cargo[str(found.data.good)] = int(found.data.qty)
	check(not Errands.can_hand_in(found, tid, (idx + 1) % 8), "only the person who asked takes them")
	check(Errands.hand_in(found, tid, idx), "hand the goods over")
	check(Errands.offer(tid, idx).is_empty(), "completed errand cannot be repeated today")
	check(Errands.memory(tid, idx).count == 1 and Errands.memory(tid, idx + 1).is_empty(), "only the giver remembers the delivery")
	check(Errands.market_tip(tid, idx) == Errands.market_tip(tid, idx), "resident keeps the same tip")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(GameState.to_save()))
	GameState.from_save(saved)
	check(Errands.memory(tid, idx).last_offer == found.offer_id, "resident remembers across loads")
	var letter := Errands._letter(Errands._tpl(), tid, idx, RandomNumberGenerator.new())
	letter.town_id = tid
	letter.offer_id = "test-letter"
	Errands.remember(letter)
	check(Errands.memory(tid, idx).count == 2, "repeat favours accumulate")
	check(Errands.memory(letter.data.to_town, letter.data.to_idx).detail.contains(letter.data.giver_name), "recipient remembers the sender")
	check(saved.contacts.size() == 1, "previous snapshot remains isolated")
	check(SaveSystem._migrate({"version": 14, "game": {}}).game.contacts.is_empty(), "older saves start without contacts")
	check(GameState.gold() > 0 and GameState.cargo_qty(str(found.data.good)) == 0, "paid, goods gone")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 10:
		var line := Errands.chatter(tid, rng)
		check(line.begins_with("\"") and not line.contains("{"), "chatter reads cleanly: " + line)


func test_map_zoom() -> void:
	GameState.new_game(4242)
	var c := MapWindow.MapCanvas.new()
	c.size = Vector2(560, 560)
	c.world = GameState.world
	var tile := Vector2(1000, 1500)
	var at := c._to(tile)
	c.zoom_at(2.0, at)
	check(c._to(tile).distance_to(at) < 0.01, "zooming keeps the point under the cursor still")
	check(is_equal_approx(c.zoom, 2.0), "zoomed in 2x")
	c.zoom_at(100.0, at)
	check(c.zoom <= MapWindow.MapCanvas.MAX_ZOOM, "zoom is capped")
	c.reset_view()
	check(c.zoom == 1.0 and c.pan == Vector2.ZERO, "0 shows the whole map")
	c.zoom_at(0.1, Vector2(100, 100))
	check(c.zoom == 1.0 and c.pan == Vector2.ZERO, "can't zoom out past the whole map")
	c.free()


## tools/route_sim.gd: the bots run on the real GameState and play by its rules.
func test_route_sim() -> void:
	var oracle := RouteSim.new()
	oracle.seed_value = 4242
	var r := oracle.run(2)
	check(int(r.trips) > 0, "the oracle bot travels")
	check(int(r.worth) > Content.cfg_i("player.start_gold", 200), "the oracle bot makes money in two days")
	check(GameState.gold() >= 0, "the bot never goes into debt")
	check(GameState.cargo().is_empty(), "the bot sells up at the end")
	var a: String = GameState.world.towns[0].id
	var b := str(TradingHouse.path(a, GameState.world.towns[1].id).get("towns", [a, a])[1])
	var load := oracle.load_for(a, b, "market")
	check(not load.is_empty() and int(load.profit) == int(load.sales) - int(load.cost) - int(load.tolls), "a load's profit is sales less cost and tolls")
	var careful := RouteSim.new()
	careful.seed_value = 4242
	careful.day_only = true
	var d := careful.run(2)
	check(float(d.night_share) < 0.2, "day-only bot stays off the road at night (%.0f%%)" % (float(d.night_share) * 100.0))
	check(int(d.inn) >= 1, "day-only bot sleeps at the inn")


func test_pikebridge() -> void:
	GameState.new_game(887078)
	var tid := "isle_2"
	var town: Dictionary = GameState.world.town_by_id[tid]
	GameState.current_town_id = tid
	var landing := Ports.quay_px(tid)
	check(TownNode.service_near(town, landing).get("tab") == "Harbour", "Pikebridge landing offers passage")
	var window := TradeWindow.new()
	add_child(window)
	window.open(tid, "Market")
	var tabs := window._tabs
	for tab in ["Market", "Harbour", "Warehouse"]:
		check(tabs.tabs_visible and not tabs.is_tab_hidden(TradeWindow.TABS.find(tab)), "Pikebridge market offers " + tab)
	for tab in ["Inn", "Shipyard", "Customs"]:
		check(tabs.is_tab_hidden(TradeWindow.TABS.find(tab)), "market excludes " + tab)
	window.close()
	window.free()
	var deps := Ports.departures(tid)
	check(not deps.is_empty() and not GameState.world.town_by_id[deps[0].to].get("island", false), "Pikebridge has a mainland sailing")


func test_sea() -> void:
	GameState.new_game(4242)
	var w := GameState.world
	var isles := w.towns.filter(func(t): return t.get("island", false))
	check(isles.size() >= 3, "the sea has islands (%d)" % isles.size())
	check(not w.lanes.is_empty(), "there are sea lanes (%d)" % w.lanes.size())
	for t in isles:
		var served := false
		for nb in SeaLanes.neighbours(w, str(t.id)):
			var o: Dictionary = w.town_by_id[str(nb.to)]
			served = served or (not o.get("island", false) and Ports.has(str(o.id), "harbour"))
		check(served, "%s has passage to the mainland from day one" % t.name)
		check(Ports.has(str(t.id), "harbour"), "%s has a harbour" % t.name)
	check(w.towns.filter(func(t): return str(t.id).begins_with("harb_")).size() >= 1, "there's at least one harbour town")
	# Same seed, same sea.
	var w2 := WorldGen.generate(4242)
	check(w2.lanes.size() == w.lanes.size() and w2.towns.size() == w.towns.size(), "the sea is a pure function of the seed")
	# Harbour levels follow size.
	var fp: Array = w.towns.filter(func(t): return str(t.type) == "fishing_port" and not (t.get("harbour", {}) as Dictionary).is_empty())
	if not fp.is_empty():
		var tid := str(fp[0].id)
		check(Ports.has(tid, "jetty") and not Ports.has(tid, "harbour"), "a fishing port starts with only a jetty")
		Prosperity.set_band(tid, 3)
		check(Ports.has(tid, "harbour") and Ports.has(tid, "customs"), "grown to a city, it's a port city")
	# Passage: a departure from a harbour to an island.
	var isle: Dictionary = isles[0]
	var from := ""
	for nb in SeaLanes.neighbours(w, str(isle.id)):
		if Ports.has(str(nb.to), "harbour"):
			from = str(nb.to)
	var deps := Ports.departures(from)
	check(not deps.is_empty(), "the harbour master has sailings")
	var dep: Dictionary = deps.filter(func(d): return str(d.to) == str(isle.id))[0]
	check(float(dep.depart) > GameClock.total_hours and int(dep.fare) > 0, "a sailing has a time and a fare")
	GameState.player.gold = 1000
	GameState.add_cargo("grain", 20)
	var cost := Ports.passage_cost(dep, {"animal": true})
	var plan := Ports.book(from, dep, {"animal": true})
	check(not plan.has("why") and GameState.gold() == 1000 - cost, "booking a passage takes the fare and freight (%d)" % cost)
	var h0 := GameClock.total_hours
	var res := Ports.sail(plan, "tribute")
	check(str(res.to) == str(isle.id) and GameClock.total_hours > h0 + float(dep.hours) * 0.5, "the voyage takes time and lands on the island")
	check(Ports.sea().sailed.has(int(dep.lane)), "a sailed lane goes on the map")
	# Customs: duty by value.
	check(Ports.duty_due({"pearls": 10}) == ceili(900 * Content.cfg_f("sea.duty_rate", 0.1)), "duty is a share of value")
	# Ships: buy, route, a leg, a sinking that leaves a wreck.
	var yard := ""
	for t in w.towns:
		if Ports.has(str(t.id), "shipyard") and not SeaLanes.neighbours(w, str(t.id)).is_empty():
			yard = str(t.id)
			break
	check(yard != "", "somewhere has a shipyard")
	check(Fleet.buy(yard, "cog") != "", "a stranger can't buy a ship")
	Standing.add(yard, 60.0)
	GameState.player.gold = 50000
	check(Fleet.buy(yard, "cog") == "", "a Trusted trader buys a cog")
	var tr: Dictionary = Fleet.ships()[0]
	check(Fleet.in_port(tr) == yard and str(tr.state) == "moored", "she starts moored at the yard")
	var other := ""
	for t in w.towns:
		if str(t.id) != yard and Ports.has(str(t.id), "harbour") and not SeaLanes.route(yard, str(t.id), false).is_empty():
			other = str(t.id)
			break
	GameState.record_prices(other)
	var why := Fleet.set_route(tr, yard, [{"town": yard, "buy": "*"}, {"town": other, "buy": "*"}], 500, true)
	check(why == "", "a route of two ports with the captain's choice (%s)" % why)
	GameClock.advance(24.0 * 3)
	check(int(tr.trips) > 0 or not GameState.traders.has(tr), "she sails her route")
	if GameState.traders.has(tr):
		var data := GameState.to_save()
		check(data.traders.any(func(e): return str(e.get("kind", "")) == "ship"), "ships are saved with the traders")
		Fleet._sink(tr, "test", Fleet.leg_lanes(tr, yard, other))
		check(not GameState.traders.has(tr), "a sunk ship is gone")
	var wreck := w.site_by_id.has("sunk_0")
	check(wreck or Ports.sea().wrecks.is_empty(), "her cargo washes up as a wreck when there's a beach")
	var saved := GameState.to_save()
	GameState.from_save(saved)
	check(GameState.sea.get("sailed", {}).has(int(dep.lane)), "the sea's state survives a save")
	check(GameState.world.site_by_id.has("sunk_0") == wreck, "runtime wrecks come back on load")
