class_name Workshops
extends RefCounted
## Workshops turn goods into other goods while you are away: a forge makes tools from ore and
## timber, a loom cloth from wool, a brewery ale from grain, a smokehouse smoked fish from fish
## and salt, an apothecary medicine from herbs. Each is a structure in data/structures.json with a "workshop" recipe:
##   {"inputs": {good: qty}, "output": good, "qty": n, "hours": h, "cap": units held, "hold": batches}
## Build one at a camp in the wild (free, but out there), or on a plot in town (bought where you
## are Honoured; GameState.plots). The state is a plain Dictionary (saved as JSON):
##   {"inputs": {good: qty loaded}, "output": units ready, "ready_at": GameClock hour the running
##    batch finishes, or -1 when idle}
## Time is lazy like campfire fuel: update() catches up on every batch finished since it last
## ran (called hourly, and whenever a window shows it), so a workshop works while you travel.
## Output waits until you collect it; a full workshop stops.


static func new_state() -> Dictionary:
	return {"inputs": {}, "output": 0, "ready_at": -1.0}


static func load_state(d: Dictionary) -> Dictionary:
	var ws := new_state()
	for g in d.get("inputs", {}):
		if Content.has("goods", str(g)):
			ws.inputs[str(g)] = int(d.inputs[g])
	ws.output = int(d.get("output", 0))
	ws.ready_at = float(d.get("ready_at", -1.0))
	return ws


static func load_plots(d: Dictionary) -> Dictionary:
	var out := {}
	for tid in d:
		if not GameState.world.town_by_id.has(str(tid)):
			continue
		var e: Dictionary = d[tid]
		var id := str(e.get("id", ""))
		var p := {"id": id if recipe(id).size() > 0 else ""}
		if p.id != "":
			p.workshop = load_state(e.get("workshop", {}))
		out[str(tid)] = p
	return out


static func recipe(structure_id: String) -> Dictionary:
	return Content.get_entry("structures", structure_id).get("workshop", {})


static func all_defs() -> Array:
	return Content.all("structures").filter(func(s): return s.has("workshop"))


static func is_empty(ws: Dictionary) -> bool:
	return int(ws.get("output", 0)) <= 0 and ws.get("inputs", {}).is_empty() and float(ws.get("ready_at", -1.0)) < 0.0


static func is_running(ws: Dictionary) -> bool:
	return float(ws.get("ready_at", -1.0)) >= 0.0


## Batches the loaded inputs are enough for.
static func batches_loaded(r: Dictionary, ws: Dictionary) -> int:
	var n := 999
	var ins: Dictionary = r.get("inputs", {})
	for g in ins:
		n = mini(n, floori(int(ws.inputs.get(g, 0)) / float(ins[g])))
	return 0 if ins.is_empty() else n


## 0..1 through the running batch.
static func progress(r: Dictionary, ws: Dictionary) -> float:
	if not is_running(ws):
		return 0.0
	var h := maxf(0.01, float(r.get("hours", 8.0)))
	return clampf(1.0 - (float(ws.ready_at) - GameClock.total_hours) / h, 0.0, 1.0)


## Catch up: finish every batch due by now, starting the next from where the last one ended.
## Returns the units made.
static func update(r: Dictionary, ws: Dictionary, now: float = GameClock.total_hours) -> int:
	if r.is_empty():
		return 0
	var made := 0
	if not is_running(ws):
		_start(r, ws, now)
	while is_running(ws) and float(ws.ready_at) <= now:
		var done_at := float(ws.ready_at)
		ws.output = int(ws.output) + int(r.get("qty", 1))
		made += int(r.get("qty", 1))
		ws.ready_at = -1.0
		_start(r, ws, done_at)
	return made


## Start a batch at hour `at` if there is room for its output and the inputs are loaded.
static func _start(r: Dictionary, ws: Dictionary, at: float) -> void:
	if int(ws.output) + int(r.get("qty", 1)) > int(r.get("cap", 12)) or batches_loaded(r, ws) < 1:
		return
	var ins: Dictionary = r.inputs
	for g in ins:
		var left := int(ws.inputs[g]) - int(ins[g])
		if left <= 0:
			ws.inputs.erase(g)
		else:
			ws.inputs[g] = left
	ws.ready_at = at + float(r.get("hours", 8.0))


## Load inputs from your cargo: as many whole batches as you carry, up to the workshop's
## `hold`. Returns the batches loaded.
static func load_inputs(r: Dictionary, ws: Dictionary) -> int:
	update(r, ws)
	var ins: Dictionary = r.get("inputs", {})
	var room := int(r.get("hold", 6)) - batches_loaded(r, ws)
	var n := room
	for g in ins:
		n = mini(n, floori(GameState.cargo_qty(g) / float(ins[g])))
	if n <= 0:
		return 0
	for g in ins:
		GameState.remove_cargo_silent(g, int(ins[g]) * n)
		ws.inputs[g] = int(ws.inputs.get(g, 0)) + int(ins[g]) * n
	update(r, ws)
	Events.inventory_changed.emit()
	Events.workshop_changed.emit()
	return n


## Take the finished goods (as many as fit in your pack). Returns the units taken.
static func collect(r: Dictionary, ws: Dictionary) -> int:
	update(r, ws)
	var got := GameState.add_cargo(str(r.get("output", "")), int(ws.output))
	if got <= 0:
		return 0
	ws.output = int(ws.output) - got
	update(r, ws)  # room again: a stopped workshop starts the next batch
	Events.workshop_changed.emit()
	return got


## Take the loaded inputs back out (before dismantling, or to use them elsewhere).
static func unload(r: Dictionary, ws: Dictionary) -> int:
	var n := 0
	for g in ws.inputs.keys():
		var got := GameState.add_cargo(g, int(ws.inputs[g]))
		n += got
		var left := int(ws.inputs[g]) - got
		if left <= 0:
			ws.inputs.erase(g)
		else:
			ws.inputs[g] = left
	Events.workshop_changed.emit()
	return n


## One line for a prompt or a list: "2 tools ready · making (60%) · 3 batches loaded".
static func status_text(r: Dictionary, ws: Dictionary) -> String:
	var out_name := str(Content.get_entry("goods", str(r.get("output", ""))).get("name", "")).to_lower()
	var parts: Array = []
	if int(ws.output) > 0:
		parts.append("%d %s ready" % [int(ws.output), out_name])
	if is_running(ws):
		parts.append("making (%d%%, %.0f h left)" % [roundi(progress(r, ws) * 100.0), maxf(0.0, float(ws.ready_at) - GameClock.total_hours)])
	elif int(ws.output) + int(r.get("qty", 1)) > int(r.get("cap", 12)):
		parts.append("full: collect to keep it working")
	else:
		parts.append("idle: needs %s" % GameState.cost_text(r.get("inputs", {})))
	var b := batches_loaded(r, ws)
	if b > 0:
		parts.append("%d more batch%s loaded" % [b, "" if b == 1 else "es"])
	return " · ".join(parts)


## "2 iron ore + 1 timber -> 1 tools, 8 h".
static func recipe_text(r: Dictionary) -> String:
	var out_name := str(Content.get_entry("goods", str(r.get("output", ""))).get("name", "")).to_lower()
	return "%s -> %d %s, %d h a batch" % [GameState.cost_text(r.get("inputs", {})).replace(", ", " + "), int(r.get("qty", 1)), out_name, int(r.get("hours", 8))]


# --- Every workshop you own ---------------------------------------------------------

## [{"def", "ws", "where" (text), "tile" (camp) or "town_id" (plot)}]
static func owned() -> Array:
	var out: Array = []
	for t in GameState.structures:
		var s: Dictionary = GameState.structures[t]
		if s.has("workshop"):
			out.append({"def": Content.get_entry("structures", str(s.id)), "ws": s.workshop, "where": "camp at %d, %d" % [t.x, t.y], "tile": t})
	for tid in GameState.plots:
		var p: Dictionary = GameState.plots[tid]
		if str(p.get("id", "")) != "":
			out.append({"def": Content.get_entry("structures", str(p.id)), "ws": p.workshop, "where": GameState.town_name(tid), "town_id": tid})
	return out


## Hourly: every workshop catches up.
static func tick() -> void:
	var made := 0
	for o in owned():
		made += update(o.def.workshop, o.ws)
	if made > 0:
		Events.workshop_changed.emit()


# --- Plots in town (Honoured only) ----------------------------------------------------

static func plot_price(town_id: String) -> int:
	return roundi(Content.cfg_f("workshops.plot_price", 300.0) * (1.0 + Content.cfg_f("workshops.plot_price_per_band", 0.25) * Prosperity.band(town_id)))


static func has_plot(town_id: String) -> bool:
	return GameState.plots.has(town_id)


## Buy the right to build in town. Returns "" or why not.
static func buy_plot(town_id: String) -> String:
	if has_plot(town_id):
		return "You already have a plot here."
	if not Standing.is_at_least(town_id, Standing.HONOURED):
		return "Only those Honoured in %s may buy land here." % GameState.town_name(town_id)
	var price := plot_price(town_id)
	if GameState.gold() < price:
		return "A plot costs %d gold." % price
	GameState.add_gold(-price, "Workshop")
	GameState.plots[town_id] = {"id": ""}
	Events.workshop_changed.emit()
	return ""


## Build workshop `id` on your plot here, paying materials from cargo. Returns "" or why not.
static func build_on_plot(town_id: String, id: String) -> String:
	var def := Content.get_entry("structures", id)
	if not def.has("workshop"):
		return "That isn't a workshop."
	if not has_plot(town_id):
		return "You have no plot here."
	if str(GameState.plots[town_id].get("id", "")) != "":
		return "Your plot already has a workshop on it."
	if not GameState.can_afford_structure(id):
		return "You need %s." % GameState.cost_text(def.get("cost", {}))
	var cost: Dictionary = def.get("cost", {})
	for g in cost:
		GameState.remove_cargo_silent(g, int(cost[g]))
	GameState.plots[town_id] = {"id": id, "workshop": new_state()}
	GameState.stats.built = int(GameState.stats.get("built", 0)) + 1
	Events.inventory_changed.emit()
	Events.workshop_changed.emit()
	return ""
