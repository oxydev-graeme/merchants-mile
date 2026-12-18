extends RefCounted
## Each town supports one company workshop. A batch uses one unit of local stock.

static func rules() -> Dictionary:
	return Content.single("travel").company


static func ledger() -> Dictionary:
	return GameState.player.company


static func found(title: String) -> String:
	title = title.strip_edges()
	if not ledger().is_empty() or title.is_empty() or title.length() > 24:
		return "Choose a company name of 1 to 24 characters."
	GameState.player.company = {"name": title, "since": GameClock.day(), "shops": {}, "net": 0}
	return ""


static func manage(tid: String, action: String) -> String:
	var c := ledger()
	if c.is_empty() or tid != GameState.current_town_id or not GameState.markets.has(tid):
		return "Visit the town to manage its workshop."
	var cfg := rules()
	var shop: Dictionary = c.shops.get(tid, {})
	var cost := 0
	if shop.is_empty() and cfg.shops.has(action):
		cost = int(cfg.shops[action].cost)
		if GameState.gold() < cost:
			return "You need %d gold." % cost
		c.shops[tid] = {"type": action, "worker": "", "shifts": 0, "paused": false,
			"net": -cost, "rival_net": 0, "report": "Hire a worker to begin."}
	elif not shop.is_empty() and shop.worker == "" and action == "Hire":
		cost = int(cfg.hire)
		if GameState.gold() < cost:
			return "You need %d gold." % cost
		shop.worker = cfg.staff[(c.shops.keys().find(tid)) % cfg.staff.size()]
		shop.net = int(shop.net) - cost
		shop.report = "First shift tomorrow."
	elif not shop.is_empty() and shop.worker != "" and action == "Toggle":
		shop.paused = not shop.paused
		return ""
	else:
		return "That action is unavailable."
	c.net = int(c.net) - cost
	GameState.add_gold(-cost, "Company / " + action, tid)
	return ""


static func margin(m: Market, recipe: Dictionary, wage: int) -> int:
	return m.sell_price(recipe.output) - m.buy_price(recipe.input) - wage


static func _batch(m: Market, recipe: Dictionary, rival: bool) -> int:
	var wage := int(recipe.wage)
	var gain := margin(m, recipe, wage)
	if gain <= 0 or m.available(recipe.input) < 1:
		return 0
	if not rival and GameState.gold() < m.buy_price(recipe.input) + wage:
		return 0
	m.apply_buy(recipe.input, 1)
	m.apply_sell(recipe.output, 1)
	return gain


static func dawn(day: int) -> void:
	var c := ledger()
	if c.is_empty() or day <= int(c.get("last", c.since)):
		return
	c.last = day
	var cfg := rules()
	for tid in c.shops:
		if not GameState.markets.has(tid):
			continue
		var shop: Dictionary = c.shops[tid]
		var recipe: Dictionary = cfg.shops[shop.type]
		var m: Market = GameState.markets[tid]
		var gain := 0
		var rival_gain := 0
		# Alternate first pick. An experienced employee can fill two orders.
		for rival in [day % 2 == 0, day % 2 != 0]:
			if rival:
				rival_gain = _batch(m, recipe, true)
			elif shop.worker != "" and not shop.paused:
				gain = _batch(m, recipe, false)
				if gain > 0 and int(shop.shifts) >= int(cfg.expert_after):
					gain += _batch(m, recipe, false)
		shop.rival_net = int(shop.rival_net) + rival_gain
		shop.report = "Day %d   /   You +%dg   /   %s +%dg" % [day, gain, cfg.rival, rival_gain]
		if gain > 0:
			shop.shifts = int(shop.shifts) + 1
			shop.net = int(shop.net) + gain
			c.net = int(c.net) + gain
			GameState.add_gold(gain, "Company / " + str(shop.type), tid)
		if tid == GameState.current_town_id and gain + rival_gain > 0:
			GameState.record_prices(tid)
