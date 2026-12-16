class_name Standing
extends RefCounted
## Your reputation in each town (GameState.player.standing: town_id -> points).
## Gained by trading there (by value, with diminishing returns per day so one big dump can't buy
## it), finishing quests for the town and supplying it in a shortage. Lost by failing its quests
## and by paying its credit back late. Ranks are data in config.json "standing":
##   Stranger -> Known (a slightly better spread) -> Trusted (credit at the market, first refusal
##   on stock in a shortage) -> Honoured (a plot in town for a workshop, better quest rewards).
## The discount is kept small on purpose: the unlocks are the point, not a grind for prices.

const RANKS_DEFAULT := [
	{"name": "Stranger", "points": 0, "spread_cut": 0.0, "credit": 0, "reward_mult": 1.0},
	{"name": "Known", "points": 15, "spread_cut": 0.02, "credit": 0, "reward_mult": 1.0},
	{"name": "Trusted", "points": 50, "spread_cut": 0.03, "credit": 150, "reward_mult": 1.1},
	{"name": "Honoured", "points": 120, "spread_cut": 0.04, "credit": 400, "reward_mult": 1.25},
]
const KNOWN := 1
const TRUSTED := 2
const HONOURED := 3


static func ranks() -> Array:
	return Content.cfg("standing.ranks", RANKS_DEFAULT)


static func _table() -> Dictionary:
	if GameState.player.is_empty():
		return {}
	if not GameState.player.has("standing"):
		GameState.player["standing"] = {}
	return GameState.player.standing


static func points(town_id: String) -> float:
	return float(_table().get(town_id, 0.0))


## Rank index (0 Stranger .. 3 Honoured).
static func rank(town_id: String) -> int:
	var p := points(town_id)
	var r := 0
	var rs := ranks()
	for i in rs.size():
		if p >= float(rs[i].points):
			r = i
	return r


static func rank_def(town_id: String) -> Dictionary:
	return ranks()[rank(town_id)]


static func rank_name(town_id: String) -> String:
	return str(rank_def(town_id).name)


static func is_at_least(town_id: String, r: int) -> bool:
	return rank(town_id) >= r


## Points still needed for the next rank, or -1 at the top.
static func to_next(town_id: String) -> float:
	var r := rank(town_id)
	var rs := ranks()
	if r >= rs.size() - 1:
		return -1.0
	return float(rs[r + 1].points) - points(town_id)


## "Known (28 more reputation to reach Trusted)" or "Honoured (the highest standing)".
static func summary(town_id: String) -> String:
	var nxt := to_next(town_id)
	if nxt < 0.0:
		return "%s (the highest standing)" % rank_name(town_id)
	return "%s (%d more reputation to reach %s)" % [rank_name(town_id), maxi(1, ceili(nxt)), str(ranks()[rank(town_id) + 1].name)]


## "Your standing here: Known. 28 more reputation to reach Trusted."
static func sentence(town_id: String) -> String:
	var nxt := to_next(town_id)
	var s := "Your standing here: %s." % rank_name(town_id)
	if nxt < 0.0:
		return s + " That's the highest there is."
	return s + " %d more reputation to reach %s." % [maxi(1, ceili(nxt)), str(ranks()[rank(town_id) + 1].name)]


## How reputation is earned and what each rank gives (a tooltip).
static func explain() -> String:
	var rs := ranks()
	var lines: Array[String] = ["You earn reputation in a town by trading there, doing jobs from its notice board and bringing goods it is short of. You lose it by failing jobs and paying debts late."]
	for i in range(1, rs.size()):
		var r: Dictionary = rs[i]
		var gives: Array[String] = []
		if float(r.get("spread_cut", 0.0)) > 0.0:
			gives.append("slightly better prices")
		if int(r.get("credit", 0)) > 0:
			gives.append("up to %d gold of credit at the market" % int(r.credit))
		if i == TRUSTED:
			gives.append("hiring traders")
		if i == HONOURED:
			gives.append("a plot for a workshop and no city gate toll")
		if float(r.get("reward_mult", 1.0)) > 1.0:
			gives.append("%d%% more for jobs" % roundi((float(r.reward_mult) - 1.0) * 100.0))
		lines.append("%s (%d reputation): %s." % [str(r.name), int(r.points), ", ".join(gives)])
	return "
".join(lines)


## Change standing; announces a new rank. Standing never drops below zero.
static func add(town_id: String, pts: float) -> void:
	var tb := _table()
	if tb.is_empty() and GameState.player.is_empty():
		return
	var before := rank(town_id)
	tb[town_id] = maxf(0.0, points(town_id) + pts)
	var after := rank(town_id)
	if after != before:
		Events.standing_changed.emit(town_id, after)
		if after > before:
			Events.message.emit("You are now %s in %s." % [rank_name(town_id), GameState.town_name(town_id)])
		else:
			Events.message.emit("%s thinks less of you: you are %s there now." % [GameState.town_name(town_id), rank_name(town_id)])


## A trade in `town_id` worth `value` gold. Today's trade there earns up to `trade_cap_per_day`
## points along a curve (1 - e^(-value/scale)), so the first few hundred gold count most.
## Selling a good the town is short of (an event marked dear or scarce) counts double.
static func on_trade(town_id: String, good: String, value: int, is_buy: bool) -> void:
	if GameState.player.is_empty():
		return
	var v := float(value)
	if not is_buy and ["dear", "scarce"].has(GameState.market_events.effect_on(town_id, good)):
		v *= Content.cfg_f("standing.shortage_mult", 2.0)
	var tlog: Dictionary = GameState.player.get("standing_trade", {})
	var day := GameClock.day()
	var e: Dictionary = tlog.get(town_id, {})
	if int(e.get("day", -1)) != day:
		e = {"day": day, "value": 0.0}
	var cap := Content.cfg_f("standing.trade_cap_per_day", 6.0)
	var scale := Content.cfg_f("standing.trade_scale", 300.0)
	var before := cap * (1.0 - exp(-float(e.value) / scale))
	e.value = float(e.value) + v
	var after := cap * (1.0 - exp(-float(e.value) / scale))
	tlog[town_id] = e
	GameState.player["standing_trade"] = tlog
	add(town_id, after - before)


# --- What standing buys ------------------------------------------------------------

## The market spread for you in this town (config economy.spread, less your rank's cut).
static func spread(town_id: String) -> float:
	var base := Content.cfg_f("economy.spread", 0.12)
	if GameState.player.is_empty():
		return base
	return maxf(0.0, base - float(rank_def(town_id).get("spread_cut", 0.0)))


static func reward_mult(town_id: String) -> float:
	return float(rank_def(town_id).get("reward_mult", 1.0))


# Credit (Trusted and up): buy now, pay within standing.credit_days. Paying late costs standing
# once and freezes credit in that town until the debt is cleared.

static func _debts() -> Dictionary:
	if not GameState.player.has("debts"):
		GameState.player["debts"] = {}
	return GameState.player.debts


static func debt(town_id: String) -> int:
	return int(_debts().get(town_id, {}).get("amount", 0))


## Game hour the debt in this town falls due (INF if none).
static func due_hour(town_id: String) -> float:
	var d: Dictionary = _debts().get(town_id, {})
	return float(d.get("due", INF)) if not d.is_empty() else INF


static func is_late(town_id: String) -> bool:
	return bool(_debts().get(town_id, {}).get("late", false))


static func credit_limit(town_id: String) -> int:
	return int(rank_def(town_id).get("credit", 0))


static func credit_left(town_id: String) -> int:
	if GameState.player.is_empty() or is_late(town_id):
		return 0
	return maxi(0, credit_limit(town_id) - debt(town_id))


## Borrow `amount` from the town's merchants (called by GameState.buy when gold runs short).
static func borrow(town_id: String, amount: int) -> bool:
	if amount <= 0 or amount > credit_left(town_id):
		return false
	var d: Dictionary = _debts().get(town_id, {})
	if d.is_empty():
		d = {"amount": 0, "due": GameClock.total_hours + Content.cfg_f("standing.credit_days", 5.0) * 24.0, "late": false}
	d.amount = int(d.amount) + amount
	_debts()[town_id] = d
	return true


## Pay back as much as you can. Returns the gold paid.
static func repay(town_id: String) -> int:
	var owed := debt(town_id)
	var n := mini(owed, GameState.gold())
	if n <= 0:
		return 0
	GameState.add_gold(-n, "Debt repaid", town_id)
	if n >= owed:
		_debts().erase(town_id)
		Events.message.emit("You settle your account in %s." % GameState.town_name(town_id))
	else:
		_debts()[town_id].amount = owed - n
	return n


## Hourly: a debt past its due date costs standing once and freezes credit there.
static func check_debts() -> void:
	if GameState.player.is_empty():
		return
	for tid in _debts().keys():
		var d: Dictionary = _debts()[tid]
		if not bool(d.get("late", false)) and GameClock.total_hours > float(d.get("due", INF)):
			d.late = true
			add(tid, -Content.cfg_f("standing.late_penalty", 30.0))
			Events.message.emit("Your debt of %d gold in %s is overdue. Your credit there is stopped until you pay." % [int(d.amount), GameState.town_name(tid)])


# First refusal (Trusted and up): while an event hits a good in a town, its merchants hold back
# a few units for you, sold at the going (shortage) price even when the shelves are bare.

static func reserve_left(town_id: String, good: String) -> int:
	if GameState.player.is_empty() or not is_at_least(town_id, TRUSTED):
		return 0
	var used: Dictionary = GameState.player.get("reserve_used", {})
	for e in GameState.market_events.events_in(town_id):
		if e.goods.has(good):
			return maxi(0, Content.cfg_i("standing.reserve_units", 6) - int(used.get("%s:%s" % [e.uid, good], 0)))
	return 0


static func use_reserve(town_id: String, good: String) -> void:
	var used: Dictionary = GameState.player.get("reserve_used", {})
	for e in GameState.market_events.events_in(town_id):
		if e.goods.has(good):
			var k := "%s:%s" % [e.uid, good]
			used[k] = int(used.get(k, 0)) + 1
			GameState.player["reserve_used"] = used
			return
