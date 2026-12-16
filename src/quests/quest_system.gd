class_name QuestSystem
extends RefCounted
## Owns quest offers (per town, refreshed daily) and the player's active quests.
## Quest types are data-driven: each entry in data/quests.json names a QuestTemplate script.
## Game events reach templates through broadcast(); GameState forwards them (see its _ready).

var active: Array = []        ## accepted quest Dictionaries
var offers: Dictionary = {}   ## town_id -> {"day": int, "list": Array}
## Urgent supply notices posted by market events (shortages, festivals...): event uid -> quest.
## Saved with partial deliveries; `event_taken` (saved) remembers which
## ones the player has already accepted so they don't reappear.
var _event_offers: Dictionary = {}
var event_taken: Dictionary = {}  ## event uid -> true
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
	return event_offers_for(town_id) + entry.list


## Urgent notices from the market events running in this town (first on the board).
func event_offers_for(town_id: String) -> Array:
	var out: Array = []
	var me := GameState.market_events
	var t := template("supply")
	if me == null or t == null:
		return out
	var effects: Array = Content.cfg("quests.event_effects", ["dear", "scarce"])
	for e in me.events_in(town_id):
		var uid := str(e.uid)
		if event_taken.has(uid) or not effects.has(str(me.def_of(e).get("effect", ""))):
			continue
		if not _event_offers.has(uid):
			var rng := RandomNumberGenerator.new()
			rng.seed = hash([GameState.world.world_seed, "event_quest", uid])
			var q: Dictionary = t.generate_for_event(e, rng)
			if q.is_empty():
				continue
			q["template"] = "supply"
			q["town_id"] = town_id
			q["state"] = "offer"
			q["offer_id"] = "event-%s" % uid
			_event_offers[uid] = q
		out.append(_event_offers[uid])
	return out


## True if a running event in this town has an urgent notice the player could still take.
func has_event_offer(ev: Dictionary) -> bool:
	return not event_offers_for(str(ev.town_id)).filter(func(q): return q.event_uid == str(ev.uid)).is_empty()


func _generate_offers(town_id: String, day: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([GameState.world.world_seed, town_id, day])
	var want := Content.cfg_i("quests.offers_per_town", 2) + Prosperity.grown(town_id)  # bigger towns post more
	var ids: Array = _templates.keys().filter(func(id): return _templates[id].def.get("board", true) and float(_templates[id].def.get("weight", 1.0)) > 0.0)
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

## Allocate each sold unit and its exact price to at most one matching notice.
func credit_sale(tid: String, good: String, receipts: PackedInt32Array) -> void:
	# Existing promises first, then urgent notices, then today's ordinary board.
	var used := 0
	for q in active.duplicate() + offers_for(tid):
		if used >= receipts.size():
			break
		if q.template != "supply" or q.town_id != tid or q.data.good != good:
			continue
		var remaining := int(q.data.qty) - int(q.data.get("sold", 0))
		var count := mini(remaining, receipts.size() - used)
		for i in range(used, used + count):
			q.data.proceeds = int(q.data.get("proceeds", 0)) + receipts[i]
		used += count
		q.data.sold = int(q.data.get("sold", 0)) + count
		if count == remaining:
			if q.get("state", "active") == "offer" and accept(q, true) != "":
				continue
			turn_in(q, tid)
		else:
			Events.message.emit("%s  /  %d still needed" % [q.title, remaining - count])


## Returns "" on success or the reason it was refused.
func accept(q: Dictionary, automatic: bool = false) -> String:
	if q.get("state", "") in ["active", "completed"]:
		return "This notice has already been taken."
	var t := template(str(q.template))
	if t == null:
		return "Unknown quest type."
	var why := t.on_accept(q)
	if why != "":
		return why
	var list: Array = offers.get(q.town_id, {}).get("list", [])
	list.erase(q)
	if q.has("event_uid"):
		event_taken[str(q.event_uid)] = true
		_event_offers.erase(str(q.event_uid))
		q.duration_hours = maxf(1.0, float(q.event_end_hour) - GameClock.total_hours)
	q.uid = _next_uid
	_next_uid += 1
	q.state = "active"
	q.accepted_hour = GameClock.total_hours
	q.deadline_hour = GameClock.total_hours + float(q.get("duration_hours", 72))
	active.append(q)
	if not automatic:
		Events.quest_added.emit(q)
		Events.message.emit("Quest accepted: " + str(q.title))
	return ""


func can_turn_in(q: Dictionary, town_id: String) -> bool:
	var t := template(str(q.template))
	return t != null and t.can_complete(q, town_id)


## `handed` skips the template's check: the caller has already made sure (an errand handed to
## the right person: Errands).
func turn_in(q: Dictionary, town_id: String, handed: bool = false) -> bool:
	if not active.has(q) or (not handed and not can_turn_in(q, town_id)):
		return false
	template(str(q.template)).complete(q)
	active.erase(q)
	q.state = "completed"
	var pay := reward_for(q)
	GameState.add_gold(pay, ("Notice bonus" if q.data.has("proceeds") else str(q.title)), town_id, str(q.data.get("good", "")), int(q.data.get("qty", 0)) - int(q.data.get("sold", 0)) if q.template == "supply" else 0)
	GameState.stats.quests_done = int(GameState.stats.get("quests_done", 0)) + 1
	Events.quest_completed.emit(q)
	if q.data.has("proceeds"):
		Events.message.emit("%s complete. %d from sales, %d bonus gold." % [q.title, int(q.data.proceeds), pay])
	else:
		Events.message.emit("Quest complete: %s (+%d gold)" % [q.title, pay])
	Standing.add(str(q.town_id), Content.cfg_f("standing.quest_points", 8.0) * (1.5 if q.data.get("urgent", false) else 1.0))
	return true


## What handing this quest in pays: the posted reward, more where you are Trusted or Honoured.
func reward_for(q: Dictionary) -> int:
	return maxi(0, roundi(int(q.reward_gold) * Standing.reward_mult(str(q.town_id))) - int(q.get("data", {}).get("proceeds", 0)))


func fail(q: Dictionary, reason: String) -> void:
	if not active.has(q):
		return
	var t := template(str(q.template))
	if t:
		t.on_fail(q)
	active.erase(q)
	Standing.add(str(q.town_id), -Content.cfg_f("standing.fail_points", 10.0))
	Events.quest_failed.emit(q, reason)
	Events.message.emit("Quest failed: %s (%s)" % [q.title, reason])


func on_hour() -> void:
	for tid in offers.keys():
		if int(offers[tid].day) != GameClock.day():
			offers.erase(tid)
	for uid in _event_offers.keys():
		if float(_event_offers[uid].event_end_hour) <= GameClock.total_hours:
			_event_offers.erase(uid)
	for q in active.duplicate():
		if hours_left(q) <= 0.0:
			fail(q, "out of time")


func broadcast(event: String, args: Dictionary) -> void:
	for q in active.duplicate():
		var t := template(str(q.template))
		if t:
			t.on_event(q, event, args)


func to_save() -> Dictionary:
	return {"offers": offers.duplicate(true), "urgent": _event_offers.duplicate(true), "active": active.duplicate(true), "next_uid": _next_uid, "event_taken": event_taken.keys()}


func from_save(d: Dictionary) -> void:
	active = []
	for q in d.get("active", []):
		if _templates.has(str(q.get("template", ""))):
			active.append(q)
	_next_uid = int(d.get("next_uid", 1))
	offers = d.get("offers", {}).duplicate(true)
	_event_offers = d.get("urgent", {}).duplicate(true)
	event_taken = {}
	for u in d.get("event_taken", []):
		event_taken[str(u)] = true
