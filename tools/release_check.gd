extends Node
## Repeatable exploration benchmark and a 40-day comparison of workshop locations.
func _ready() -> void:
	GameState.new_game(4242)
	var w := GameState.world
	var probes := []
	for s in w.sites:
		var base := Sites.base_of(s)
		for delta in [Vector2.ZERO, Vector2(25, 0), Vector2(27, 0), Vector2(64, 80)]:
			probes.append(base + delta)
	var hits := 0
	var begin := Time.get_ticks_usec()
	for i in 30:
		for pos in probes:
			if not Sites.near(pos).is_empty():
				hits += 1
	print("Site search %d hits, %.2f us/query" % [hits, (Time.get_ticks_usec() - begin) / float(30 * probes.size())])
	var cfg := GameState.Company.rules()
	var snapshot := GameState.to_save()
	for kind in cfg.shops:
		GameState.from_save(snapshot.duplicate(true))
		GameClock.set_time(8)
		GameState.player.gold = 100000
		GameState.Company.found("Workshop check")
		for t in GameState.world.towns:
			GameState.current_town_id = t.id
			GameState.Company.manage(t.id, kind)
			GameState.Company.manage(t.id, "Hire")
		GameState.current_town_id = ""
		GameClock.advance(40 * 24)
		var earnings := []
		for shop in GameState.Company.ledger().shops.values():
			earnings.append(int(shop.net))
		earnings.sort()
		print("%s 40-day net, costs included: %s" % [kind, earnings])
	get_tree().quit()
