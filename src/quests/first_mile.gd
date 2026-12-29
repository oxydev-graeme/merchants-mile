class_name FirstMile
extends RefCounted
## The guided opening: Copper Finch's loan, a trading tip worked out from live prices, a stranded
## cart on the road, a return load and an introduction to The Salt Road. Words and numbers are in
## data/finch.json. State is GameState.player.finch, so it saves with the player:
##   mode    "road" (the opening) or "letter" (skipped, or a save from before v25)
##   step    meet -> tip -> sold -> return -> road -> done
##   tip     {kind: trade|delivery, from, to, good, qty, buy, sell, profit, stock_from, stock_to, until, reward}
##   debt    {total, paid, due, late, [cleared], [next_pick]}
##   sale    {town, row (first line in GameState.accounts), day, [made]}
##   cart    {x, y, town, idx, day, [choice], [good], [seen], [heard]}
##   at      the town Finch is standing in, "" once they have left (moved by FinchLayer)
## GameState.new_game() never starts it, so tests and simulations keep a clean start. The title,
## the pause menu and main's --new call begin() or by_letter().


static func cfg(section: String) -> Dictionary:
	return Content.single("finch").get(section, {})


static func state() -> Dictionary:
	return GameState.player.get("finch", {})


static func active() -> bool:
	var f := state()
	return str(f.get("mode", "")) == "road" and str(f.get("step", "done")) != "done"


static func step() -> String:
	return str(state().get("step", "done")) if active() else "done"


static func say(line: String, values: Dictionary = {}) -> String:
	return str(cfg("lines").get(line, "")).format(values)


static func _good(g: String) -> String:
	return str(Content.get_entry("goods", g).get("name", g))


# --- Starting ----------------------------------------------------------------------

static func begin() -> void:
	var loan := cfg("loan")
	var start := str(GameState.player.last_town)
	GameState.player.finch = {
		"mode": "road", "step": "meet", "met": false, "told": false, "start": start, "at": start,
		"last": GameClock.day(), "wins": 0, "tip": {},
		"debt": {"total": int(loan.repay), "paid": 0, "due": int(loan.due_day), "late": false},
	}
	_new_tip(start)
	var tip: Dictionary = state().tip
	if not tip.is_empty():
		state().cart = _place_cart(start, str(tip.to))


## No loan and no guide. Finch writes on `day` instead.
static func by_letter(day: int) -> void:
	GameState.player.finch = {"mode": "letter", "day": day, "sent": false}


# --- The tip -----------------------------------------------------------------------

## Toll posts on the road from a to b: Vector2i(bridges, city gates).
static func toll_posts(a: String, b: String) -> Vector2i:
	var route := TradingHouse.path(a, b)
	var posts := Vector2i.ZERO
	if route.is_empty():
		return posts
	var pts: Array = route.points
	for bridge in GameState.world.bridges:
		var mid := Vector2(bridge.mid)
		for k in pts.size() - 1:
			if Geometry2D.get_closest_point_to_segment(mid, pts[k], pts[k + 1]).distance_to(mid) <= 3.0:
				posts.x += 1
				break
	for tid in route.towns.slice(1):
		if Tolls.gated(tid):
			posts.y += 1
	return posts


static func tolls(posts: Vector2i, weight: float) -> int:
	return posts.x * maxi(1, ceili(weight * Content.cfg_f("tolls.bridge_per_weight", 0.1))) \
		+ posts.y * maxi(1, ceili(weight * Content.cfg_f("tolls.gate_per_weight", 0.15)))


## The best load of one good from a to b with `purse` gold and `room` in the pack, or {}.
static func _load(a: String, b: String, g: String, purse: int, room: float, posts: Vector2i) -> Dictionary:
	var here: Market = GameState.markets[a]
	var there: Market = GameState.markets[b]
	var def := Content.get_entry("goods", g)
	if not bool(def.get("tradeable", true)) or not there.stock.has(g) or here.available(g) < 1:
		return {}
	var weight := float(def.get("weight", 1.0))
	var length := float(TradingHouse.path(a, b).length)
	var walk := length / (Content.cfg_f("player.speed", 64.0) / GameState.world.tile_size * Content.cfg_f("time.day_length_seconds", 600.0) / 24.0)
	var age := walk * 2.0 + 2.0
	if Perish.is_perishable(g) and age * 2.0 > Perish.days(g) * 24.0:
		return {}
	var fresh := Perish.mult_at(g, age)
	var from_stock := float(here.stock[g])
	var to_stock := float(there.stock[g])
	var cost := 0
	var income := 0
	var best := {}
	var n := 0
	while from_stock >= 1.0 and weight * (n + 1) <= room + 0.0001:
		cost += here.buy_price_at(g, from_stock)
		income += maxi(1, floori(there.sell_price_at(g, to_stock) * fresh))
		from_stock -= 1.0
		to_stock += 1.0
		n += 1
		var toll := tolls(posts, weight * n)
		if cost + toll > purse:
			break
		var profit := income - cost - toll
		if profit > int(best.get("profit", 0)):
			best = {"kind": "trade", "from": a, "to": b, "good": g, "qty": n, "profit": profit,
				"buy": here.buy_price(g), "sell": there.sell_price(g),
				"stock_from": float(here.stock[g]), "stock_to": float(there.stock[g])}
	return best


## Towns by road from `a`, nearest first, within the tip's range.
static func _neighbours(a: String) -> Array:
	var out: Array = []
	for t in GameState.world.towns:
		var length := float(TradingHouse.path(a, t.id).get("length", INF)) if t.id != a else INF
		if length < INF:
			out.append([length, str(t.id)])
	out.sort_custom(func(x, y): return x[0] < y[0])
	return out


## The best trade out of `from` (to `only` if given), else a paid delivery, else {}.
static func choose(from: String, only: String = "") -> Dictionary:
	var c := cfg("tip")
	var towns := _neighbours(from)
	if only != "":
		towns = towns.filter(func(x): return x[1] == only)
	if towns.is_empty():
		return {}
	var best := {}
	var purse := GameState.gold() - int(c.spare_gold)
	for pair in towns:
		if float(pair[0]) > float(c.max_tiles):
			continue
		var posts := toll_posts(from, pair[1])
		for g in GameState.markets[from].goods():
			var trade := _load(from, pair[1], g, purse, GameState.free_capacity(), posts)
			if int(trade.get("profit", 0)) > int(best.get("profit", 0)):
				best = trade
	if int(best.get("profit", 0)) >= int(c.min_profit if only == "" else c.return_min_profit):
		best.until = GameClock.day() + 1  # prices hold until the end of tomorrow
		return best
	return {"kind": "delivery", "from": from, "to": towns[0][1], "until": GameClock.day() + 1,
		"reward": roundi(float(c.delivery_base) + float(towns[0][0]) * float(c.delivery_per_tile))}


static func _new_tip(from: String, only: String = "") -> void:
	var tip := choose(from, only)
	state().tip = tip
	if tip.get("kind", "") == "delivery":
		# An ordinary parcel job at the top of the notice board, so it can be taken there too.
		GameState.quests.offers_for(from)
		var hours := float(TradingHouse.path(from, tip.to).length) / 96.0
		GameState.quests.offers[from].list.push_front({
			"template": "courier", "town_id": from, "state": "offer", "offer_id": "mile-%s-%d" % [from, GameClock.day()],
			"title": "Parcel for %s" % GameState.town_name(tip.to), "reward_gold": int(tip.reward),
			"duration_hours": ceili(hours * 2.5 + 36.0), "data": {"target": tip.to, "mile": true}})


## The mile's parcel: the active quest, else the posted offer, else {}.
static func parcel() -> Dictionary:
	for q in GameState.quests.active:
		if q.data.has("mile"):
			return q
	var tip: Dictionary = state().get("tip", {})
	if tip.get("kind", "") == "delivery":
		for q in GameState.quests.offers_for(tip.from):
			if q.data.has("mile"):
				return q
	return {}


static func _tip_values() -> Dictionary:
	var tip: Dictionary = state().get("tip", {})
	if tip.is_empty():
		return {}
	var values := tip.duplicate()
	for k in values:  # JSON numbers come back as floats
		if values[k] is float:
			values[k] = int(values[k])
	values.from = GameState.town_name(tip.from)
	values.to = GameState.town_name(tip.to)
	values.good = _good(str(tip.get("good", "")))
	values.made = int(state().get("sale", {}).get("made", 0))
	return values


## A quoted price stays good until the goods are bought (here) and sold (there), or the tip runs out.
static func hold() -> void:
	if step() not in ["meet", "tip", "return"]:
		return
	var tip: Dictionary = state().tip
	if tip.get("kind", "") != "trade" or GameClock.day() > int(tip.until):
		return
	var g := str(tip.good)
	var there: Market = GameState.markets[tip.to]
	there.stock[g] = minf(float(there.stock[g]), float(tip.stock_to))
	if GameState.cargo_qty(g) == 0:
		var here: Market = GameState.markets[tip.from]
		here.stock[g] = maxf(float(here.stock[g]), float(tip.stock_from))


## Keep the next step possible: a new tip if the goods are gone or the quote ran out.
static func refresh() -> void:
	if not active():
		return
	var f := state()
	if f.step == "road" and not GameState.legacy.is_empty():
		_finish()
		return
	if f.step not in ["tip", "return"]:
		return
	var tip: Dictionary = f.tip
	var here := GameState.current_town_id
	var stale := tip.is_empty()
	if tip.get("kind", "") == "trade":
		stale = GameState.cargo_qty(tip.good) == 0 and (GameClock.day() > int(tip.until) or (here != "" and here != tip.from))
	elif tip.get("kind", "") == "delivery":
		stale = parcel().is_empty()
	if not stale:
		return
	if f.step == "return":
		_to_road()
	elif here != "":
		_new_tip(here)
		tip = f.tip
		if tip.is_empty():
			_to_road()
		elif tip.kind == "trade":
			GameState.record_prices(tip.to)
			Events.message.emit("Word from Copper Finch: %s costs %d gold here and %s pays %d." % [_good(tip.good).to_lower(), tip.buy, GameState.town_name(tip.to), tip.sell])
		else:
			Events.message.emit("Word from Copper Finch: the notice board has a parcel for %s." % GameState.town_name(tip.to))


# --- Selling ----------------------------------------------------------------------

static func on_trade(tid: String, _good_id: String, _qty: int, _total: int, is_buy: bool) -> void:
	if is_buy or not active() or GameState.accounts.is_empty():
		return
	var margin: Variant = GameState.accounts[-1].margin
	if margin == null or int(margin) <= 0:
		return
	var f := state()
	if f.step in ["meet", "tip"]:
		f.sale = {"town": tid, "row": GameState.accounts.size() - 1, "day": GameClock.day()}
		f.step = "sold"
		f.met = true
		f.tip = {}
	elif f.step == "return" and tid != str(f.tip.get("from", "")):
		_to_road()


static func on_quest_completed(q: Dictionary) -> void:
	if not active() or not q.data.has("mile"):
		return
	var f := state()
	if f.step in ["meet", "tip"]:
		f.sale = {"town": str(q.data.target), "day": GameClock.day(), "made": int(q.reward_gold)}
		f.step = "sold"
		f.met = true
		f.tip = {}
	elif f.step == "return":
		_to_road()


## Called when the market closes, on leaving town and at dawn: total the trip and offer a load home.
static func settle() -> void:
	if step() != "sold":
		return
	var f := state()
	var sale: Dictionary = f.sale
	if not sale.has("made"):
		var earned := 0
		var made := 0
		var first := int(sale.row)
		while first > 0 and GameState.accounts[first - 1].source == "Sold" and GameState.accounts[first - 1].place == sale.town:
			first -= 1  # units sold at a loss just before count too
		for row in GameState.accounts.slice(first):
			if row.source == "Sold" and row.place == sale.town and row.margin != null:
				earned += int(row.amount)
				made += int(row.margin)
		sale.made = made
		Events.message.emit("Trip profit: sold for %d gold, paid %d. You made %d." % [earned, earned - made, made])
	f.told = false
	f.back = GameClock.day()
	f.step = "return"
	f.tip = {}
	_new_tip(sale.town, str(f.start) if f.start != sale.town else "")
	var tip: Dictionary = f.tip
	if tip.is_empty():
		_to_road()
	elif tip.kind == "trade":
		GameState.record_prices(tip.to)
		Events.message.emit("Don't travel back empty: %s costs %d gold here and %s pays %d." % [_good(tip.good).to_lower(), tip.buy, GameState.town_name(tip.to), tip.sell])
	else:
		Events.message.emit("Don't travel back empty: the notice board has a parcel for %s." % GameState.town_name(tip.to))


static func _to_road() -> void:
	state().step = "road"
	state().tip = {}
	Events.message.emit("The locals have noticed you. Talk to a resident in any town.")
	if not GameState.legacy.is_empty():
		_finish()


static func _finish() -> void:
	state().step = "done"
	state().tip = {}
	GameState.player.tracking = "coast"


## A resident points the way to The Salt Road. Returns what they say.
static func introduce() -> String:
	var why := Legacies.begin()
	_finish()
	if why != "":
		return say("intro_none")
	var port := str(GameState.legacy.port)
	return say("intro_yes", {"seller": Errands.person_name(port, 0), "port": GameState.town_name(port)})


# --- The HUD goal -------------------------------------------------------------------

## {"title", "town" ("" = anywhere), "here" (shown in that town), ["pos"]}
static func goal() -> Dictionary:
	var f := state()
	match step():
		"meet":
			return {"title": "Talk to Copper Finch", "town": f.start, "here": "Talk to Copper Finch"}
		"sold":
			return {"title": "Count your takings", "town": f.sale.town, "here": "Sell the rest, then leave the market"}
		"road":
			return {"title": "Talk to a resident in any town", "town": "", "here": ""}
	var tip: Dictionary = f.get("tip", {})
	if tip.is_empty():
		return {"title": "Visit a town for work", "town": "", "here": ""}
	if tip.kind == "delivery":
		if parcel().get("state", "") == "active":
			return {"title": "Deliver the parcel", "town": tip.to, "here": "Hand in the parcel at the notice board", "tab": "Notices"}
		return {"title": "Collect a parcel", "town": tip.from, "here": "Take the parcel for %s from the notice board" % GameState.town_name(tip.to), "tab": "Notices"}
	var good := _good(tip.good).to_lower()
	var have := GameState.cargo_qty(tip.good)
	if have == 0 or (have < int(tip.qty) and GameState.current_town_id == tip.from):
		var note := "Buy %d %s at the market for %s" % [int(tip.qty), good, GameState.town_name(tip.to)] if have == 0 else "%d of %d %s bought. %s pays %d each" % [have, int(tip.qty), good, GameState.town_name(tip.to), int(tip.sell)]
		return {"title": "Buy " + good, "town": tip.from, "here": note, "tab": "Market"}
	return {"title": "Sell your " + good, "town": tip.to, "here": "Sell your %s at the market" % good, "tab": "Market"}


# --- The debt ----------------------------------------------------------------------

static func debt() -> Dictionary:
	return state().get("debt", {})


static func owed() -> int:
	var d := debt()
	return maxi(0, int(d.get("total", 0)) - int(d.get("paid", 0)))


## Pay up to `amount`, in person or from the journal. Returns Finch's answer.
static func pay(amount: int) -> String:
	var n := mini(mini(amount, owed()), GameState.gold())
	if n <= 0:
		return "You have no gold to spare."
	var d := debt()
	d.paid = int(d.paid) + n
	GameState.add_gold(-n, "Copper Finch's loan")
	if owed() > 0:
		return say("part_paid", {"owed": owed()})
	d.cleared = GameClock.day()
	if bool(d.late):
		return say("paid_late")
	state().wins = int(state().get("wins", 0)) + 1
	return say("paid_on_time")


static func dawn(day: int) -> void:
	var f := state()
	if f.is_empty():
		return
	if f.mode == "letter":
		if not bool(f.sent) and day >= int(f.day):
			f.sent = true
			var mail: Array = preload("res://src/world/country.gd").book().mail
			mail.push_front(str(Content.single("finch").letter).format({"day": day}))
			mail.resize(mini(24, mail.size()))
			Events.message.emit("Letter from Copper Finch  [H]")
		return
	if int(f.last) >= day:
		return
	f.last = day
	settle()
	if f.step == "return" and day > int(f.get("back", day)) + int(cfg("tip").return_days):
		_to_road()
	refresh()
	if owed() == 0:
		return
	var d := debt()
	if day <= int(d.due):
		return
	var loan := cfg("loan")
	if not bool(d.late):
		d.late = true
		d.next_pick = day
		Events.message.emit("Copper Finch's loan is overdue. It grows by %d gold a day until the total reaches %d." % [int(loan.late_fee_per_day), int(loan.cap)])
	d.total = mini(int(loan.cap), int(d.total) + int(loan.late_fee_per_day))
	if day >= int(d.next_pick) and _first_pick():
		d.next_pick = day + int(loan.contract_days)


## Finch takes the best-paid job off your local notice board.
static func _first_pick() -> bool:
	var tid := str(GameState.player.last_town)
	GameState.quests.offers_for(tid)
	var list: Array = GameState.quests.offers[tid].list
	var best := {}
	for q in list:
		if not q.data.has("mile") and int(q.reward_gold) > int(best.get("reward_gold", 0)):
			best = q
	if best.is_empty():
		return false
	list.erase(best)
	Events.message.emit("Copper Finch took first pick of the jobs in %s: %s." % [GameState.town_name(tid), best.title])
	return true


# --- Where Finch is -----------------------------------------------------------------

## The town Finch wants to be in: always a step ahead of you, gone once the loan is settled.
static func wants_town() -> String:
	var f := state()
	if str(f.get("mode", "")) != "road":
		return ""
	if owed() == 0 and GameClock.day() > int(debt().get("cleared", 0)) and f.step in ["road", "done"]:
		return ""
	match str(f.step):
		"meet":
			return str(f.start)
		"tip":
			return str(f.tip.get("to", f.at))
	return str(f.at)


## True while Finch has something to say and should walk over.
static func calls() -> bool:
	var f := state()
	return (step() == "meet" and not bool(f.met)) or (step() == "return" and not bool(f.told) and not f.tip.is_empty() and f.at == f.tip.from)


# --- Talking ----------------------------------------------------------------------
# Pages for TalkWindow.open_named: {"line", "buttons": [[text, Callable -> next page or {}]]}

static func _bye() -> Dictionary:
	return {}


static func finch_page() -> Dictionary:
	var f := state()
	if f.step == "meet":
		f.met = true
		f.step = "tip"
		refresh()  # you may have kept them waiting
		var tip: Dictionary = f.tip
		if tip.get("kind", "") == "trade":
			GameState.record_prices(tip.to)
		if tip.is_empty() and f.step == "tip":
			_to_road()
		Events.message.emit("Copper Finch's ledger is in your journal: %d gold due by the end of day %d." % [owed(), int(debt().due)])
		return {"line": say("hello"), "buttons": [["What do I owe you?", _ledger_page]]}
	if step() == "return" and not bool(f.told) and not f.tip.is_empty() and f.at == f.tip.from:
		f.told = true
		if f.tip.kind == "trade":
			return {"line": say("return_trade", _tip_values()), "buttons": [["I'll take it home", _bye]] + _pay_buttons()}
		return {"line": say("return_delivery", _tip_values()), "buttons": _parcel_buttons()}
	return hub_page()


static func _ledger_page() -> Dictionary:
	var loan := cfg("loan")
	return {"line": say("ledger", {"lent": int(loan.lent), "repay": int(loan.repay), "due": int(debt().due)}), "icon": "debt_ledger",
		"buttons": [["Fair enough", _tip_page], ["And if I'm late?", _late_page]]}


static func _late_page() -> Dictionary:
	var loan := cfg("loan")
	return {"line": say("late_terms", {"fee": int(loan.late_fee_per_day), "cap": int(loan.cap)}), "icon": "debt_ledger",
		"buttons": [["Then I won't be", _tip_page]]}


static func _tip_page() -> Dictionary:
	var tip: Dictionary = state().get("tip", {})
	if tip.is_empty():
		return {"line": say("tip_none"), "buttons": [["Goodbye", _bye]]}
	if tip.kind == "delivery":
		return {"line": say("tip_delivery", _tip_values()), "buttons": _parcel_buttons()}
	return {"line": say("tip_trade", _tip_values()), "buttons": [["I'm on my way", _bye]]}


static func _parcel_buttons() -> Array:
	if parcel().get("state", "") != "offer":
		return [["Goodbye", _bye]]
	return [["I'll carry it", func() -> Dictionary:
		var why := GameState.quests.accept(parcel())
		return {} if why == "" else {"line": why, "buttons": [["Goodbye", _bye]]}], ["Not now", _bye]]


static func _pay_buttons() -> Array:
	var out: Array = []
	var most := mini(owed(), GameState.gold())
	for n in [10, 50]:
		if n < most:
			out.append(["Pay %d" % n, _pay_page.bind(n)])
	if most > 0:
		out.append(["Pay all %d" % most if most == owed() else "Pay %d" % most, _pay_page.bind(most)])
	return out


static func _pay_page(n: int) -> Dictionary:
	return {"line": pay(n), "icon": "debt_ledger", "buttons": _pay_buttons() + [["Goodbye", _bye]]}


static func hub_page() -> Dictionary:
	var line := say("clear")
	if owed() > 0:
		line = say("overdue" if bool(debt().late) else "owing", {"owed": owed(), "due": int(debt().due)})
	var buttons := _pay_buttons()
	if step() in ["tip", "return"] and not state().tip.is_empty():
		buttons.append(["Remind me", _tip_page])
	return {"line": line, "buttons": buttons + [["Goodbye", _bye]]}


# --- The stranded cart ----------------------------------------------------------------

## A clear spot beside the road about halfway to `to`, away from bridges, paths and towns, or {}.
static func _place_cart(from: String, to: String) -> Dictionary:
	var w := GameState.world
	var route := TradingHouse.path(from, to)
	if route.is_empty():
		return {}
	var length := float(route.length)
	for k in 60:
		var share := 0.5 + (0.004 * k * (1 if k % 2 == 0 else -1))
		var at: Array = Pedlars._along(route.points, length * share)
		var side: Vector2 = (at[1] as Vector2).orthogonal()
		for offset in [3, -3, 4, -4, 5, -5]:
			var t := Vector2i((at[0] as Vector2 + side * offset).round())
			if _cart_fits(w, t):
				return {"x": t.x, "y": t.y, "town": to, "idx": mini(1, TownNode.villager_count(w.town_by_id[to]) - 1), "day": GameClock.day()}
	return {}


static func _cart_fits(w: WorldModel, t: Vector2i) -> bool:
	for y in range(t.y - 2, t.y + 2):
		for x in range(t.x - 2, t.x + 3):
			var q := Vector2i(x, y)
			if not w.in_bounds(x, y) or not w.is_walkable(q) or w.is_override(q) or not w.prop_covering(q).is_empty():
				return false
	for b in w.bridges:
		if Vector2(b.mid).distance_to(Vector2(t)) < 14.0:
			return false
	var near := w.nearest_town(w.tile_center(t))
	return near.distance > w.town_radius_px(near.town) + 12.0 * w.tile_size


static func cart() -> Dictionary:
	return state().get("cart", {})


## Still on the road: until a few days have passed. A helped carter goes sooner (see FinchLayer).
static func cart_waits() -> bool:
	var c := cart()
	return not c.is_empty() and not c.has("gone") and GameClock.day() <= int(c.day) + int(cfg("cart").days)


static func carter_name() -> String:
	return Errands.person_name(cart().town, int(cart().idx))


## What the carter would ask for: the tip's good, else whatever you carry most of.
static func _spare() -> String:
	var tip: Dictionary = state().get("tip", {})
	if GameState.cargo_qty(str(tip.get("good", ""))) > 0:
		return tip.good
	var best := ""
	for g in GameState.cargo():
		var def := Content.get_entry("goods", g)
		if bool(def.get("tradeable", true)) and not def.get("contraband", false) and GameState.cargo_qty(g) > GameState.cargo_qty(best):
			best = g
	return best


static func carter_page() -> Dictionary:
	var c := cart()
	var town := GameState.town_name(c.town)
	if c.has("choice"):
		return {"line": say("carter_after", {"town": town}), "buttons": [["Goodbye", _bye]]}
	var g := _spare()
	if g == "":
		return {"line": say("carter_empty"), "buttons": [["Goodbye", _bye]]}
	var price := (GameState.markets[c.town] as Market).sell_price(g)
	return {"line": say("carter_ask", {"good": _good(g).to_lower(), "town": town}), "buttons": [
		["Give it", _carter_choice.bind("give", g, price)],
		["Sell it for %d gold" % price, _carter_choice.bind("sell", g, price)],
		["Walk on", _carter_choice.bind("walk", g, price)]]}


static func _carter_choice(choice: String, g: String, price: int) -> Dictionary:
	var c := cart()
	c.choice = choice
	c.good = g
	if choice != "walk":
		GameState.remove_cargo(g, 1)
	if choice == "give":
		Errands._record(c.town, int(c.idx), "You gave me %s when my cart lost a wheel." % _good(g).to_lower())
	elif choice == "sell":
		GameState.add_gold(price, "Sold to a carter", "", g, 1)
	return {"line": say("carter_" + choice, {"name": carter_name(), "town": GameState.town_name(c.town), "price": price}), "buttons": [["Goodbye", _bye]]}


## What the carter says the first time you meet them at home, or "".
static func memory(tid: String, idx: int) -> String:
	var c := cart()
	if not c.has("choice") or c.has("heard") or c.town != tid or int(c.idx) != idx:
		return ""
	return say("memory_" + str(c.choice), {"good": _good(c.good).to_lower()})
