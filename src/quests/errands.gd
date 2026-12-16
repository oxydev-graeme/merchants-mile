class_name Errands
extends RefCounted
## Talking to townsfolk (Villager, TalkWindow). Each person is (town id, index) with a name from
## names.json "villager_names". Talking gives a line of chatter (a price heard on the road, the
## weather, the country, a bit of town life: data/chatter.json), hands in an errand that is
## theirs to receive, reminds you of one in progress, or offers a new one (seeded per person per
## day; odds in quests.json "errand" params). Accepted errands are ordinary quests (template
## "errand"), so they're saved, timed and shown in the journal like the rest.


static func memory(tid: String, idx: int) -> Dictionary:
	return GameState.contacts.get("%s/%d" % [tid, idx], {})


static func _record(tid: String, idx: int, detail: String, offer_id: String = "") -> void:
	var previous := memory(tid, idx)
	var updated := previous.duplicate()
	updated.merge({
		"town": tid, "index": idx, "day": GameClock.day(), "detail": detail,
		"count": int(previous.get("count", 0)) + 1,
		"last_offer": offer_id if offer_id != "" else previous.get("last_offer", "")}, true)
	GameState.contacts["%s/%d" % [tid, idx]] = updated


static func remember(q: Dictionary) -> void:
	var d: Dictionary = q.data
	var detail: String
	if d.kind == "letter":
		detail = "You carried my letter to %s in %s." % [d.to_name, GameState.town_name(d.to_town)]
		_record(d.to_town, int(d.to_idx), "You brought me a letter from %s in %s." % [d.giver_name, GameState.town_name(q.town_id)])
	else:
		detail = "You brought me %d %s when I needed them." % [int(d.qty), str(Content.get_entry("goods", d.good).name).to_lower()]
	_record(q.town_id, int(d.giver), detail, q.offer_id)


static func market_tip(tid: String, idx: int) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([GameState.world.world_seed, tid, idx, GameClock.day()])
	var hint := _price_hint(tid, rng)
	return hint if hint != "" else "Nothing worth a special trip today. Ask me again tomorrow."


static func _tpl() -> QuestTemplate:
	return GameState.quests.template("errand") if GameState.quests else null


static func person_name(town_id: String, index: int) -> String:
	var names: Array = Content.single("names").get("villager_names", ["Someone"])
	return str(names[absi(hash([town_id, index, "name"])) % names.size()])


## The active errand this person is part of: one they gave you, or a letter addressed to them.
static func active_with(town_id: String, index: int) -> Dictionary:
	for q in GameState.quests.active:
		if str(q.template) != "errand":
			continue
		var d: Dictionary = q.data
		if str(q.town_id) == town_id and int(d.giver) == index:
			return q
		if str(d.kind) == "letter" and str(d.to_town) == town_id and int(d.to_idx) == index:
			return q
	return {}


## The errand you owe this person (they're the one to hand it to), or {}: the giver of a fetch
## errand, the addressee of a letter. Used for the gold "!" over their head.
static func owed_to(town_id: String, index: int) -> Dictionary:
	for q in GameState.quests.active:
		if str(q.template) != "errand":
			continue
		var d: Dictionary = q.data
		if str(d.kind) == "letter":
			if str(d.to_town) == town_id and int(d.to_idx) == index:
				return q
		elif str(q.town_id) == town_id and int(d.giver) == index:
			return q
	return {}


## Can this person take the errand off your hands now?
static func can_hand_in(q: Dictionary, town_id: String, index: int) -> bool:
	var d: Dictionary = q.data
	if str(d.kind) == "letter":
		return str(d.to_town) == town_id and int(d.to_idx) == index and GameState.cargo_qty("letter") > 0
	return str(q.town_id) == town_id and int(d.giver) == index and GameState.cargo_qty(str(d.good)) >= int(d.qty)


static func hand_in(q: Dictionary, town_id: String, index: int) -> bool:
	if not can_hand_in(q, town_id, index):
		return false
	return GameState.quests.turn_in(q, town_id, true)


## Today's errand on offer from this person, or {} (most people have none). Deterministic per
## person and day; gone once taken.
static func offer(town_id: String, index: int) -> Dictionary:
	var t := _tpl()
	if t == null or not GameState.world.town_by_id.has(town_id):
		return {}
	var offer_id := "errand-%s-%d-%d" % [town_id, index, GameClock.day()]
	for q in GameState.quests.active:
		if str(q.get("offer_id", "")) == offer_id:
			return {}
	if not active_with(town_id, index).is_empty():
		return {}
	var contact := memory(town_id, index)
	if contact.get("last_offer", "") == offer_id:
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([GameState.world.world_seed, offer_id])
	if rng.randf() >= float(t.param("chance", 0.35)):
		return {}
	var q: Dictionary = {}
	if rng.randf() < float(t.param("letter_chance", 0.4)):
		q = _letter(t, town_id, index, rng)
	if q.is_empty():
		q = _fetch(t, town_id, index, rng)
	if q.is_empty():
		return {}
	q["template"] = "errand"
	q["town_id"] = town_id
	q["state"] = "offer"
	q["offer_id"] = offer_id
	return q


static func _fetch(t: QuestTemplate, town_id: String, index: int, rng: RandomNumberGenerator) -> Dictionary:
	var pool: Array = t.param("fetch_goods", ["berries"])
	var g := str(pool[rng.randi() % pool.size()])
	var good := Content.get_entry("goods", g)
	if good.is_empty():
		return {}
	var qty := rng.randi_range(int(t.param("min_qty", 2)), int(t.param("max_qty", 6)))
	return {
		"title": "Errand: %d %s for %s" % [qty, str(good.name).to_lower(), person_name(town_id, index)],
		"reward_gold": int(round(qty * float(good.base_price) * float(t.param("fetch_mult", 2.0)) + float(t.param("fetch_bonus", 6)))),
		"duration_hours": int(t.param("fetch_days", 3)) * 24,
		"data": {"kind": "fetch", "giver": index, "giver_name": person_name(town_id, index), "good": g, "qty": qty},
	}


static func _letter(t: QuestTemplate, town_id: String, index: int, rng: RandomNumberGenerator) -> Dictionary:
	var w := GameState.world
	var from: Dictionary = w.town_by_id[town_id]
	var options: Array = []
	for o in w.towns:
		var dist := Vector2(o.tile).distance_to(Vector2(from.tile))
		if o.id != town_id and dist >= float(t.param("letter_min_tiles", 80)) and dist <= float(t.param("letter_max_tiles", 600)):
			options.append([o, dist])
	if options.is_empty():
		return {}
	var pick: Array = options[rng.randi() % options.size()]
	var to: Dictionary = pick[0]
	var dist: float = pick[1]
	var to_idx := rng.randi() % maxi(1, TownNode.villager_count(to))
	var tiles_per_hour := Content.cfg_f("player.speed", 64.0) / w.tile_size * Content.cfg_f("time.day_length_seconds", 600.0) / 24.0
	var relation: Array = ["sister", "brother", "cousin", "old friend", "mother", "son", "daughter", "sweetheart", "aunt", "uncle"]
	return {
		"title": "Errand: %s's letter to %s" % [person_name(town_id, index), person_name(str(to.id), to_idx)],
		"reward_gold": int(round(float(t.param("letter_base", 10)) + dist * float(t.param("letter_per_tile", 0.12)))),
		"duration_hours": ceili(dist / tiles_per_hour * float(t.param("letter_slack", 2.5)) + float(t.param("letter_grace_hours", 12))),
		"data": {"kind": "letter", "giver": index, "giver_name": person_name(town_id, index), "to_town": str(to.id), "to_idx": to_idx,
			"to_name": person_name(str(to.id), to_idx), "relation": relation[rng.randi() % relation.size()]},
	}


## What the person says when asking.
static func ask_text(q: Dictionary) -> String:
	var d: Dictionary = q.data
	if str(d.kind) == "letter":
		return "\"Are you headed toward %s? My %s %s lives there. Would you take a letter? I can give you %d gold for your trouble.\"" % [
			GameState.town_name(str(d.to_town)), d.relation, d.to_name, int(q.reward_gold)]
	var good := str(Content.get_entry("goods", str(d.good)).get("name", d.good)).to_lower()
	return "\"I don't suppose you could find me %d %s? The market's dear and I can't get away. I'd give you %d gold for them, within %d days.\"" % [
		int(d.qty), good, int(q.reward_gold), int(q.duration_hours) / 24]


## What they say about an errand still in progress.
static func reminder_text(q: Dictionary, town_id: String, index: int) -> String:
	var d: Dictionary = q.data
	if str(d.kind) == "letter":
		if str(d.to_town) == town_id and int(d.to_idx) == index:
			return "\"A letter from %s? You must have lost it on the road.\"" % d.giver_name
		return "\"Did my letter reach %s in %s yet?\"" % [d.to_name, GameState.town_name(str(d.to_town))]
	var good := str(Content.get_entry("goods", str(d.good)).get("name", d.good)).to_lower()
	return "\"Any luck with the %s? I still need %d, and you have %d.\"" % [good, int(d.qty), GameState.cargo_qty(str(d.good))]


## What they say as you hand it over.
static func thanks_text(q: Dictionary) -> String:
	var d: Dictionary = q.data
	if str(d.kind) == "letter":
		return "\"From my %s? Oh, from %s! Thank you, stranger. Here, %s said you'd be paid.\"" % ["family" if str(d.relation) != "old friend" else "old friend", d.giver_name, d.giver_name]
	return "\"Just what I needed. Thank you!\""


## One line of chatter from this person, picked fresh each time you talk.
static func chatter(town_id: String, rng: RandomNumberGenerator) -> String:
	var c: Dictionary = Content.single("chatter")
	if rng.randf() < Content.cfg_f("talk.hint_chance", 0.35):
		var hint := _price_hint(town_id, rng)
		if hint != "":
			return hint
	var pool: Array = []
	pool.append_array(c.get("any", []))
	if GameClock.is_night():
		pool.append_array(c.get("night", []))
	pool.append_array(c.get("weather_" + str(Weather.now().id), []))
	pool.append_array(c.get("town_" + str(GameState.world.town_by_id[town_id].type), []))
	var lvl := Danger.level_at(GameState.world.tile_center(GameState.world.town_by_id[town_id].tile))
	pool.append_array(c.get("danger_%d" % lvl, []))
	if pool.is_empty():
		return "\"Good day to you.\""
	return "\"%s\"" % str(pool[rng.randi() % pool.size()]).replace("{town}", GameState.town_name(town_id))


## "Salt's fetching a fine price in Coldwell, they say": a good that pays well in a town within
## reach right now. Hearsay: it doesn't go into your known prices.
static func _price_hint(town_id: String, rng: RandomNumberGenerator) -> String:
	var w := GameState.world
	var here := Vector2(w.town_by_id[town_id].tile)
	var picks: Array = []
	for t in w.towns:
		if t.id == town_id or Vector2(t.tile).distance_to(here) > Content.cfg_f("talk.hint_tiles", 600.0):
			continue
		var m: Market = GameState.markets.get(t.id)
		if m == null:
			continue
		for g in m.goods():
			var base := float(Content.get_entry("goods", g).get("base_price", 0))
			if base > 0.0 and m.sell_price(g) > base * 1.35:
				picks.append([t, g])
	if picks.is_empty():
		return ""
	var p: Array = picks[rng.randi() % picks.size()]
	var lines: Array = Content.single("chatter").get("price_hint", ["{good} fetches a good price in {town}, so I hear."])
	var good := str(Content.get_entry("goods", str(p[1])).get("name", p[1]))
	return "\"%s\"" % str(lines[rng.randi() % lines.size()]).replace("{good}", good).replace("{good_lc}", good.to_lower()).replace("{town}", str(p[0].name))
