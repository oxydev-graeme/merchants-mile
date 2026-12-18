extends Node

var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", label)


func take(key: String) -> void:
	GameState.current_town_id = Legacies.destination()
	var before := int(GameState.legacy.step)
	var msg := Legacies.act(key)
	check(msg == "" and int(GameState.legacy.step) == before + 1, key + " " + msg)


func _ready() -> void:
	await get_tree().process_frame
	SaveSystem.slot_prefix = "user://test_legacy_"
	var old := SaveSystem._migrate({"version": 11, "game": {}})
	check(int(old.version) == SaveSystem.VERSION and old.game.legacy.is_empty(), "v11 migration")
	for seed_id in [4242, 1, 53, 2]:
		GameState.new_game(seed_id)
		print("Seed ", seed_id)
		for yard in ["smokehouse", "depot"]:
			GameState.legacy = {}
			GameState.player.cargo = {}
			GameState.player.fresh = {}
			check(Legacies.begin() == "", "begin")
			if GameState.legacy.is_empty():
				continue
			var s := GameState.legacy
			print(s)
			GameState.current_town_id = s.farm
			check(Legacies.act("sample") != "", "wrong place")
			take("sample")
			take("barter")
			take("return")
			var ui := JournalWindow.new()
			add_child(ui)
			ui.open(GameState.world.town_position(s.port))
			ui._choose("found")
			check(ui._confirm == "found" and ui._list.get_child_count() > 5, "concurrent stories")
			ui._switch_page(true)
			ui._switch_page(false)
			ui._choose(yard)
			check(int(s.step) == 3 and not s.has("yard"), "must confirm")
			ui._choose(yard)
			check(int(s.step) == 4, "confirmed")
			ui.close()
			ui.queue_free()
			var copy: Dictionary = JSON.parse_string(JSON.stringify(GameState.to_save()))
			if seed_id == 4242:
				GameState.from_save(copy)
				s = GameState.legacy
			check(s.yard == yard, "yard saved")
			GameState.current_town_id = s.farm if yard == "depot" else s.port
			GameState.add_cargo("grain", 3)
			GameState.add_cargo("fish", 1)
			GameState.add_cargo("salt", 1)
			check(Legacies.service() == "", "service")
			if yard == "depot":
				check(int(s.cart) == 3, "cart loaded")
				GameState.current_town_id = s.port
				Legacies.service()
				check(int(s.cart) == 3, "no early pickup")
				s.arrival = GameClock.day()
				Legacies.service()
				check(not s.has("cart"), "delivered")
			else:
				check(GameState.cargo_qty("smoked_fish") == 1, "smoked")
			GameState.player.cargo = {}
			take("prove")
			Legacies.dawn(2)
			Legacies.dawn(2)
			check(int(s.runs) == 1, "once per day")
			GameState.add_cargo("timber", 2)
			GameState.add_cargo("tools", 1)
			take("store" if yard == "smokehouse" else "freight")
			take("council" if yard == "smokehouse" else "merchants")
			GameState.add_cargo("smoked_fish", 2)
			if seed_id == 4242:
				take("backup")
			else:
				GameState.add_cargo("grain", 5)
				take("load" if seed_id == 1 else "charter")
			GameState.market_events = MarketEvents.new()
			var isle: Market = GameState.markets[s.isle]
			isle.stock[s.export] = 0.0
			Legacies.dawn(5)
			check(int(s.step) == 9, "shortage")
			isle.stock[s.export] = 500.0
			GameState.markets[s.gate].stock[s.export] = 1.0
			Legacies.dawn(6)
			check(int(s.step) == 10, "crossing")
			if yard == "depot":
				check(int(s.get("share", 0)) == 1, "merchant share")
			else:
				for nb in SeaLanes.neighbours(GameState.world, s.gate):
					if nb.to == s.isle:
						check(Ports.fare(nb.lane) == 0, "public fare")
			take("retire" if yard == "depot" else "continue")
			check(int(s.step) == 11, "ending")
			if yard == "depot":
				check(Legacies.chronicles().any(func(entry): return int(entry.seed) == seed_id and entry.yard == yard), "archive")
			var runs := int(s.sailings)
			Legacies.dawn(int(s.due))
			check(int(s.sailings) == runs + 1, "route still sails")
	await side_stories()
	for tile in GameState.structures:
		GameState.structures[tile].merge({"x": tile.x, "y": tile.y})
	var data: Dictionary = JSON.parse_string(JSON.stringify(GameState.to_save()))
	GameState.from_save(data)
	check(GameState.player.atlas.ending == "publish", "atlas saved")
	check(int(GameState.player.village.days) == 4, "market saved")
	check(GameState.legacy.ending == "retire", "retirement saved")
	print("Legacy failures: ", failures)
	get_tree().quit(failures)


func side_stories() -> void:
	var w := GameState.world
	var pos := w.tile_center(w.towns[0].tile)
	var journal := JournalWindow.new()
	add_child(journal)
	for end in ["shelter", "publish"]:
		GameState.player.erase("atlas")
		check(Legacies.survey(pos, "survey") == "", "start atlas")
		for i in range(3):
			var site := Legacies.survey_target()
			check(not site.is_empty(), "site")
			if site.is_empty():
				break
			journal.open(pos)
			journal.close()
			pos = w.tile_center(site.tile)
			Sites.state(site.id).looted = true
			check(Legacies.survey(pos, "survey") == "", "record")
		Legacies.survey(pos, end)
		check(GameState.player.atlas.get("ending") == end, "atlas ending")
	for trade in ["weavers", "brewers"]:
		GameState.player.erase("village")
		var tile := w.tile_of(pos)
		GameState.current_town_id = ""
		GameState.structures[tile] = {"id": "chest", "storage": {"wool": 6, "grain": 6, "smoked_fish": 3}}
		GameState.structures[tile + Vector2i.RIGHT] = {"id": "tent"}
		GameState.structures[tile + Vector2i.LEFT] = {"id": "campfire"}
		check(Legacies.found(pos, "found") == "", "found")
		var v: Dictionary = GameState.player.village
		GameState.current_town_id = v.town
		check(Legacies.found(pos, trade) == "", "invite")
		for day in [1, 2, 3]:
			Legacies.market_day(day)
		check(int(v.days) == 3, "startup")
		var m: Market = GameState.markets[v.town]
		m.stock.wool = 1000
		m.stock.grain = 1000
		m.stock.ale = 1
		m.stock.cloth = 1
		Legacies.market_day(4)
		check(int(v.days) == 4, "independent")
		journal.open(pos)
		journal.close()
	await get_tree().process_frame
