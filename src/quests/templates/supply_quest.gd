extends QuestTemplate
## "Supply run": the town is short of something it consumes; bring N units here before the
## deadline. Pays more than selling the same goods would, so it's worth hauling for.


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
	var days := rng.randi_range(int(param("min_days", 3)), int(param("max_days", 5)))
	return {
		"title": "Supply %d %s" % [qty, str(good.name).to_lower()],
		"reward_gold": int(round(qty * float(good.base_price) * float(param("reward_mult", 1.8)))),
		"duration_hours": days * 24,
		"data": {"good": g, "qty": qty},
	}


func can_complete(q: Dictionary, town_id: String) -> bool:
	return town_id == q.town_id and GameState.cargo_qty(q.data.good) >= int(q.data.qty)


func complete(q: Dictionary) -> void:
	GameState.remove_cargo(q.data.good, int(q.data.qty))


func describe(q: Dictionary) -> String:
	var good := Content.get_entry("goods", str(q.data.good))
	return "%s is short of %s. Bring %d here." % [GameState.town_name(q.town_id), str(good.name).to_lower(), int(q.data.qty)]
