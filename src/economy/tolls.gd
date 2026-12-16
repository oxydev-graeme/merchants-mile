class_name Tolls
extends RefCounted
## Tolls on road bridges and at city gates, charged by the weight of what you carry.
##
## - **Bridges**: every bridge a road lays over a river (WorldModel.bridges) has a keeper.
##   Stepping onto the deck costs `tolls.bridge_per_weight` gold per unit of cargo weight
##   (nothing with an empty pack). Once paid, the bridge is yours until you are
##   `tolls.rearm_tiles` away from it. Can't pay: you're turned back.
## - **City gates**: a town of size band `tolls.gate_band` or more (a city) charges
##   `tolls.gate_per_weight` when you come in along the road. Honoured there: no toll.
##   Coming in across the fields avoids the gate, but the watch may catch you
##   (`tolls.watch_chance`): a fine of `tolls.fine_mult` times the toll and a search.
## - **The back way**: fords (WorldModel.fords, tile "ford") cross rivers away from the roads.
##   Wading is slow (half speed, slower still with wheels), and off the road the creatures are
##   thicker. That's the price of not paying.
## - **Searches**: a keeper or the watch searches your pack (`tolls.search_chance` at a toll;
##   always when the watch catches you). Contraband (Smugglers) is seized, with a fine per unit
##   and a loss of standing in the nearest town.
## Rolls are passed in (randf() in play), so tests can force them.


static func due_for(per_weight: float) -> int:
	var w := GameState.cargo_weight()
	if w < 0.5:
		return 0
	return maxi(1, ceili(w * per_weight))


static func bridge_due() -> int:
	return due_for(Content.cfg_f("tolls.bridge_per_weight", 0.1))


static func gated(town_id: String) -> bool:
	return Prosperity.band(town_id) >= Content.cfg_i("tolls.gate_band", 3)


static func gate_due(town_id: String) -> int:
	if not gated(town_id) or Standing.is_at_least(town_id, Standing.HONOURED):
		return 0
	return due_for(Content.cfg_f("tolls.gate_per_weight", 0.15))


## Pay `amount` at a toll post (`where`: "the bridge", "the gate of X"). `town_id` is whose
## standing a seized cargo costs. Returns {"ok": bool, "msg": String}. Not ok = turned back.
static func pay(amount: int, where: String, town_id: String, roll: float) -> Dictionary:
	if amount <= 0:
		return {"ok": true, "msg": ""}
	if GameState.gold() < amount:
		return {"ok": false, "msg": "The keeper bars the way: %d gold toll at %s for your load, and you have %d. Lighten your pack, or find another way across." % [amount, where, GameState.gold()]}
	GameState.add_gold(-amount, "Toll", town_id)
	GameState.stats.tolls = int(GameState.stats.get("tolls", 0)) + amount
	Events.toll_paid.emit(amount)
	var msg := "You pay %d gold toll at %s." % [amount, where]
	if roll < Content.cfg_f("tolls.search_chance", 0.35):
		var s := search(town_id)
		if s != "":
			msg += " " + s
	return {"ok": true, "msg": msg}


## Units of contraband in the pack.
static func contraband_units() -> int:
	var k := 0
	for g in GameState.cargo():
		if Content.get_entry("goods", g).get("contraband", false):
			k += GameState.cargo_qty(g)
	return k


## The pack is searched: contraband is seized, with a fine and lost standing. Returns the
## message, or "" if there was nothing to find.
static func search(town_id: String) -> String:
	var units := contraband_units()
	if units == 0:
		return ""
	for g in GameState.cargo().keys():
		if Content.get_entry("goods", g).get("contraband", false):
			GameState.remove_cargo(g, GameState.cargo_qty(g))
	var fine := mini(GameState.gold(), units * Content.cfg_i("tolls.fine_per_unit", 8))
	GameState.add_gold(-fine, "Fine", town_id)
	GameState.stats.seized = int(GameState.stats.get("seized", 0)) + units
	if town_id != "":
		Standing.add(town_id, -Content.cfg_f("tolls.standing_loss", 8.0))
	Events.contraband_seized.emit(units)
	return "They search your pack and seize %d contraband%s." % [units, ", and fine you %d gold" % fine if fine > 0 else ""]


## You come into a gated town across the fields, not by its gate. Returns the message
## ("" if nothing happened worth saying).
static func sneak_in(town_id: String, roll: float) -> String:
	var due := gate_due(town_id)
	if due <= 0 and contraband_units() == 0:
		return ""
	if roll >= Content.cfg_f("tolls.watch_chance", 0.3):
		return "You slip into %s past the gate, toll unpaid." % GameState.town_name(town_id) if due > 0 else ""
	var fine := mini(GameState.gold(), ceili(due * Content.cfg_f("tolls.fine_mult", 2.0)))
	GameState.add_gold(-fine, "Fine", town_id)
	var msg := "The watch catches you coming into %s the back way%s." % [GameState.town_name(town_id), " and fines you %d gold" % fine if fine > 0 else ""]
	var s := search(town_id)
	return msg + (" " + s if s != "" else "")
