extends RefCounted
## Each tale belongs to the first eligible resident you ask about it.
## Dialogue passes identity, never a saved reference to a contact.

static func definitions() -> Dictionary:
	return Content.single("legacies").stories


static func records() -> Dictionary:
	return GameState.community.stories


static func belongs(s: Dictionary, tid: String, idx: int) -> bool:
	return not s.is_empty() and s.town == tid and int(s.index) == idx


static func available(id: String, tid: String, idx: int) -> bool:
	if not definitions().has(id):
		return false
	if records().has(id):
		return belongs(records()[id], tid, idx)
	var p := Errands.memory(tid, idx)
	if p.is_empty() or (id == "loom" and not GameState.Community.established(p)):
		return false
	if definitions()[id].get("trusted", false) and not preload("res://src/quests/promises.gd").trusted(p):
		return false
	for s in records().values():
		if belongs(s, tid, idx):
			return false
	return true


static func begin(id: String, tid: String, idx: int) -> bool:
	if not available(id, tid, idx):
		return false
	if not records().has(id):
		records()[id] = {"town": tid, "index": idx}
	return true


static func stage(id: String) -> String:
	var s: Dictionary = records().get(id, {})
	if not s.has("ready"):
		return "offer"
	if GameClock.day() < int(s.ready):
		return "waiting"
	if not s.has("approach"):
		return "middle"
	return "ending" if s.has("choice") else "choice"


static func delivery(id: String) -> String:
	var d: Dictionary = definitions()[id]
	return "%d %s" % [int(d.qty), d.good]


static func hint(id: String) -> String:
	var s: Dictionary = records().get(id, {})
	match stage(id):
		"offer":
			return "Bring " + delivery(id) + " to begin."
		"waiting":
			return "Return on day %d." % int(s.ready)
		"middle":
			return "Visit to decide how to help."
		"choice":
			return "Visit to make a permanent choice."
	return definitions()[id].options[s.choice].effect


static func act(id: String, tid: String, idx: int, action: String) -> String:
	if not records().has(id) or not available(id, tid, idx):
		return "This request is no longer available."
	var d: Dictionary = definitions()[id]
	var s: Dictionary = records().get(id, {})
	var today := GameClock.day()
	match stage(id):
		"offer":
			if action != "give" or GameState.cargo_qty(d.good) < int(d.qty):
				return hint(id)
			s.ready = today + int(d.days)
			GameState.remove_cargo(d.good, int(d.qty))
			return d.thanks + " " + hint(id)
		"middle":
			if action not in ["paid", "patient"]:
				return hint(id)
			if action == "paid" and GameState.gold() < int(d.cost):
				return "You need %d gold. You can return later." % int(d.cost)
			s.approach = action
			s.ready = today + (1 if action == "paid" else int(d.delay))
			if action == "paid":
				GameState.add_gold(-int(d.cost), d.title, tid)
			return "Thank you. " + hint(id)
		"choice":
			if not d.options.has(action):
				return "Take your time."
			var option: Dictionary = d.options[action]
			s.choice = action
			s.ready = today + 1
			if option.has("gold"):
				GameState.add_gold(int(option.gold), d.title, tid)
			return option.reply + " " + hint(id)
		"ending":
			if action == "tea" and s.choice == "home" and int(s.get("tea", -1)) != today:
				if GameState.health() >= GameState.health_max():
					return "You're already well. Come back if you get hurt."
				s.tea = today
				GameState.heal(GameState.health_max())
				return "The tea restores your health."
	return hint(id)


static func road_risk(origin: String, destination: String) -> float:
	var s: Dictionary = records().get("watch", {})
	if s.get("choice") == "guard" and s.town in [origin, destination]:
		return float(definitions().watch.options.guard.risk)
	return 1.0


static func harvest() -> void:
	var s: Dictionary = records().get("seed", {})
	if s.get("choice") != "share":
		return
	var m: Market = GameState.markets[s.town]
	var shortage := int(m.target.grain) - m.available("grain")
	if shortage > 0:
		m.apply_sell("grain", mini(shortage, int(definitions().seed.options.share.units)))


static func extra_batches(person: Dictionary) -> int:
	var s: Dictionary = records().get("loom", {})
	if belongs(s, person.town, int(person.index)) and s.get("choice") == "school":
		return int(definitions().loom.options.school.extra_batches)
	return 0


## Community.dawn guards against processing a day twice.
static func dispense() -> void:
	var s: Dictionary = records().get("key", {})
	if s.get("choice") != "clinic":
		return
	var d: Dictionary = definitions().key.options.clinic
	var m: Market = GameState.markets[s.town]
	if m.stock.has(d.output) and m.available(d.output) < int(m.target[d.output]) and m.available(d.input) >= int(d.units):
		m.apply_buy(d.input, int(d.units))
		m.apply_sell(d.output, 1)
