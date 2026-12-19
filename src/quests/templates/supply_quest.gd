extends QuestTemplate
## "Supply run": the town is short of something it consumes; bring N units here before the
## deadline. Pays more than selling the same goods would, so it's worth hauling for.


# Limit the goods requested, preserving the per-unit reward for costly cargo.
# A larger vehicle expands the order book, up to double the starter budget.
func _order_limit(good: Dictionary, urgent: bool) -> int:
	var budget := Content.cfg_i("quests.urgent_value", 240) if urgent else Content.cfg_i("quests.supply_value", 180)
	var scale := clampf(sqrt(GameState.capacity() / GameState.base_capacity()), 1.0, 2.0)
	return maxi(1, floori(budget * scale / maxf(1.0, float(good.base_price))))


func generate(ctx: Dictionary) -> Dictionary:
	var m: Market = ctx.market
	var rng: RandomNumberGenerator = ctx.rng
	var wanted: Array = []
	for g in m.goods():
		if m.is_consumer(g):
			wanted.append(g)
	if wanted.is_empty():
		return {}
	var g: String = wanted[rng.randi() % wanted.size()]
	var good := Content.get_entry("goods", g)
	var weight := maxf(0.1, float(good.get("weight", 1.0)))
	var max_fit := floori(GameState.capacity() * 0.8 / weight)
	var qty := mini(rng.randi_range(int(param("min_qty", 8)), int(param("max_qty", 20))), max_fit)
	if qty < 1:
		return {}
	qty = mini(qty, _order_limit(good, false))
	var days := rng.randi_range(int(param("min_days", 3)), int(param("max_days", 5)))
	return {
		"title": "Supply %d %s" % [qty, str(good.name).to_lower()],
		"reward_gold": int(round(qty * float(good.base_price) * float(param("reward_mult", 1.8)))),
		"duration_hours": days * 24,
		"data": {"good": g, "qty": qty},
	}


## An urgent supply notice posted by a market event (a shortage, festival, sickness...): one of
## the event's goods, a better reward, and a deadline that ends with the event. Called by
## QuestSystem.offers_for; returns {} if the event ends too soon to be worth posting.
func generate_for_event(ev: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var goods: Array = ev.get("goods", [])
	if goods.is_empty():
		return {}
	var end_hour := (int(ev.end_day) - 1) * 24.0
	if end_hour - GameClock.total_hours < float(param("event_min_hours", 18)):
		return {}
	var g: String = goods[rng.randi() % goods.size()]
	var good := Content.get_entry("goods", g)
	var weight := maxf(0.1, float(good.get("weight", 1.0)))
	var max_fit := floori(GameState.capacity() * 0.8 / weight)
	var qty := mini(rng.randi_range(int(param("min_qty", 8)), int(param("max_qty", 20))), max_fit)
	if qty < 1:
		return {}
	qty = mini(qty, _order_limit(good, true))
	return {
		"title": "Urgent: supply %d %s" % [qty, str(good.name).to_lower()],
		"reward_gold": int(round(qty * float(good.base_price) * Content.cfg_f("quests.event_reward_mult", 2.6))),
		"duration_hours": int(end_hour - GameClock.total_hours),
		"event_uid": str(ev.uid),
		"event_end_hour": end_hour,
		"data": {"good": g, "qty": qty, "urgent": true},
	}


func remaining(q: Dictionary) -> int:
	return maxi(0, int(q.data.qty) - int(q.data.get("sold", 0)))


func can_complete(q: Dictionary, town_id: String) -> bool:
	return town_id == q.town_id and (remaining(q) == 0 or GameState.cargo_qty(q.data.good) >= remaining(q) + GameState.local_purchases(town_id, q.data.good))


func complete(q: Dictionary) -> void:
	var n := remaining(q)
	if n > 0:
		GameState.remove_cargo(q.data.good, n)
		GameState.markets[q.town_id].apply_sell(q.data.good, n)


func describe(q: Dictionary) -> String:
	var good := Content.get_entry("goods", str(q.data.good))
	var local := GameState.local_purchases(q.town_id, q.data.good)
	if local > 0:
		return "Bring %d %s. The first %d sold back here today count as returns." % [remaining(q), str(good.name).to_lower(), local]
	if q.data.has("sold"):
		return "%d delivered. Bring %d more. Sales count toward the reward." % [int(q.data.sold), remaining(q)]
	if q.data.get("urgent", false):
		return "%s needs %s while the trouble lasts. Bring %d here before it's over." % [GameState.town_name(q.town_id), str(good.name).to_lower(), int(q.data.qty)]
	return "%s is short of %s. Bring %d here." % [GameState.town_name(q.town_id), str(good.name).to_lower(), int(q.data.qty)]
