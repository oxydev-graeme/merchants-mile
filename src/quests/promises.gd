extends RefCounted
## A promise belongs to the resident, independently of any paid errand.
## Due dates include the whole named day. Derive overdue status even on a clock jump.

static func cfg() -> Dictionary:
	return Content.single("legacies").promises


static func request(p: Dictionary) -> Dictionary:
	var choices: Array = cfg().requests
	return choices[absi(hash([GameState.world.world_seed, p.town, int(p.index)])) % choices.size()]


static func status(p: Dictionary) -> String:
	var job: Dictionary = p.get("promise", {})
	if job.is_empty():
		return "offer"
	if job.has("outcome"):
		return job.outcome
	return "late" if GameClock.day() > int(job.due) else "open"


static func trusted(p: Dictionary) -> bool:
	return status(p) in ["kept", "mended"]


static func bond(p: Dictionary) -> String:
	match status(p):
		"kept": return "Confidant"
		"mended": return "Trust restored"
		"late": return "Disappointed"
		"open": return "Counting on you"
	return "Close friend" if int(p.count) >= int(GameState.Community.cfg().favours) else "Friend"


static func quantity(p: Dictionary) -> int:
	return int(p.promise.qty) + (int(cfg().extra) if status(p) == "late" else 0)


static func memory(p: Dictionary) -> String:
	var job: Dictionary = p.get("promise", {})
	for r in cfg().requests:
		if r.good == job.get("good", ""):
			return str(r.get(status(p), ""))
	return ""


static func reminder(p: Dictionary) -> String:
	match status(p):
		"open":
			return "Bring %d %s by the end of day %d." % [quantity(p), p.promise.good, int(p.promise.due)]
		"late":
			return "Missed day %d. Bring %d %s to make amends." % [int(p.promise.due), quantity(p), p.promise.good]
		"kept":
			return "Promise kept on day %d. I knew I could count on you." % int(p.promise.finished)
		"mended":
			return "We made peace on day %d. Next time, tell me if you're running late." % int(p.promise.finished)
	return "Ask about a promise in person."


static func act(tid: String, idx: int, action: String) -> String:
	var p := Errands.memory(tid, idx)
	if p.is_empty() or GameState.current_town_id != tid:
		return "Speak to your friend in their town."
	var stage := status(p)
	if stage == "offer" and action == "accept":
		var r := request(p)
		p.promise = {"good": r.good, "qty": int(r.qty), "due": GameClock.day() + int(cfg().days)}
		return "I'll save you a place at the table. " + reminder(p)
	if (stage == "open" and action == "deliver") or (stage == "late" and action == "repair"):
		var qty := quantity(p)
		if GameState.cargo_qty(p.promise.good) < qty:
			return reminder(p)
		p.promise.outcome = "kept" if stage == "open" else "mended"
		p.promise.finished = GameClock.day()
		GameState.remove_cargo(p.promise.good, qty)
		return memory(p) + " " + reminder(p)
	return reminder(p)


static func dawn(day: int) -> void:
	for p in GameState.contacts.values():
		var job: Dictionary = p.get("promise", {})
		if job.is_empty() or job.has("outcome"):
			continue
		var who := Errands.person_name(p.town, int(p.index))
		if day == int(job.due):
			Events.message.emit("Last day to bring %d %s to %s in %s." % [int(job.qty), job.good, who, GameState.town_name(p.town)])
		elif day == int(job.due) + 1:
			Events.message.emit("You missed your promise to %s. Check Community to make amends." % who)
