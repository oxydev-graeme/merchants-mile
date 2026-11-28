class_name QuestSystem
extends RefCounted
## Owns quest offers (per town, refreshed daily) and the player's active quests.
## Quest types are data-driven: each entry in data/quests.json names a QuestTemplate script.
## Game events reach templates through broadcast(); GameState forwards them (see its _ready).

var active: Array = []        ## accepted quest Dictionaries
var offers: Dictionary = {}   ## town_id -> {"day": int, "list": Array}
var _templates: Dictionary = {}
var _next_uid: int = 1


func _init() -> void:
	for q in Content.all("quests"):
		var script: Script = load(str(q.script))
		if script == null:
			continue
		var t: QuestTemplate = script.new()
		t.def = q
		_templates[q.id] = t


func template(id: String) -> QuestTemplate:
	return _templates.get(id)


func describe(q: Dictionary) -> String:
	var t := template(str(q.template))
	return t.describe(q) if t else str(q.get("title", ""))


func hours_left(q: Dictionary) -> float:
	return float(q.get("deadline_hour", 0.0)) - GameClock.total_hours


# --- Offers --------------------------------------------------------------------

func offers_for(town_id: String) -> Array:
	var day := GameClock.day()
	var entry: Dictionary = offers.get(town_id, {})
	if int(entry.get("day", -1)) != day:
		entry = {"day": day, "list": _generate_offers(town_id, day)}
		offers[town_id] = entry
	return entry.list


func _generate_offers(town_id: String, day: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([GameState.world.world_seed, town_id, day])
	var want := Content.cfg_i("quests.offers_per_town", 2)
	var ids: Array = _templates.keys()
	var total := 0.0
	for id in ids:
		total += float(_templates[id].def.get("weight", 1.0))
	var out: Array = []
	var ctx := {
		"town": GameState.world.town_by_id[town_id],
		"market": GameState.markets[town_id],
		"world": GameState.world,
		"rng": rng,
	}
	for attempt in want * 4:
		if out.size() >= want or total <= 0.0:
			break
		var r := rng.randf() * total
		var pick: String = ids[-1]
		for id in ids:
			r -= float(_templates[id].def.get("weight", 1.0))
			if r <= 0.0:
				pick = id
				break
		var q: Dictionary = _templates[pick].generate(ctx)
		if q.is_empty():
			continue
		q["template"] = pick
		q["town_id"] = town_id
		q["state"] = "offer"
		q["offer_id"] = "%s-%d-%d" % [town_id, day, attempt]
		out.append(q)
	return out


# --- Lifecycle -------------------------------------------------------------------

## Returns "" on success or the reason it was refused.
func accept(q: Dictionary) -> String:
	var t := template(str(q.template))
	if t == null:
		return "Unknown quest type."
	var why := t.on_accept(q)
	if why != "":
		return why
	var list: Array = offers.get(q.town_id, {}).get("list", [])
	list.erase(q)
	q.uid = _next_uid
	_next_uid += 1
	q.state = "active"
	q.accepted_hour = GameClock.total_hours
	q.deadline_hour = GameClock.total_hours + float(q.get("duration_hours", 72))
	active.append(q)
	Events.quest_added.emit(q)
	Events.message.emit("Quest accepted: " + str(q.title))
	return ""


func can_turn_in(q: Dictionary, town_id: String) -> bool:
	var t := template(str(q.template))
	return t != null and t.can_complete(q, town_id)


func turn_in(q: Dictionary, town_id: String) -> bool:
	if not can_turn_in(q, town_id):
		return false
	template(str(q.template)).complete(q)
	active.erase(q)
	GameState.add_gold(int(q.reward_gold))
	GameState.stats.quests_done = int(GameState.stats.get("quests_done", 0)) + 1
	Events.quest_completed.emit(q)
	Events.message.emit("Quest complete: %s (+%d gold)" % [q.title, int(q.reward_gold)])
	return true


func fail(q: Dictionary, reason: String) -> void:
	if not active.has(q):
		return
	var t := template(str(q.template))
	if t:
		t.on_fail(q)
	active.erase(q)
	Events.quest_failed.emit(q, reason)
	Events.message.emit("Quest failed: %s (%s)" % [q.title, reason])


func on_hour() -> void:
	for q in active.duplicate():
		if hours_left(q) <= 0.0:
			fail(q, "out of time")


func broadcast(event: String, args: Dictionary) -> void:
	for q in active.duplicate():
		var t := template(str(q.template))
		if t:
			t.on_event(q, event, args)


func to_save() -> Dictionary:
	return {"active": active.duplicate(true), "next_uid": _next_uid}


func from_save(d: Dictionary) -> void:
	active = []
	for q in d.get("active", []):
		if _templates.has(str(q.get("template", ""))):
			active.append(q)
	_next_uid = int(d.get("next_uid", 1))
	offers = {}
