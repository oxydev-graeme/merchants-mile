extends QuestTemplate
## "Courier": carry a parcel (a quest-only cargo item that takes space) to another town before
## the deadline. Reward scales with distance. Dying loses the parcel and fails the quest.


func generate(ctx: Dictionary) -> Dictionary:
	var w: WorldModel = ctx.world
	var rng: RandomNumberGenerator = ctx.rng
	var from: Dictionary = ctx.town
	var min_t := float(param("min_tiles", 150))
	var max_t := float(param("max_tiles", 900))
	var options: Array = []
	for t in w.towns:
		if t.id == from.id:
			continue
		var d := Vector2(t.tile).distance_to(Vector2(from.tile))
		if d >= min_t and d <= max_t:
			options.append([t, d])
	if options.is_empty():
		return {}
	var pick: Array = options[rng.randi() % options.size()]
	var target: Dictionary = pick[0]
	var dist: float = pick[1]
	# Estimated travel hours at walking speed, with slack, plus a grace period.
	var tiles_per_sec := Content.cfg_f("player.speed", 64.0) / w.tile_size
	var sec_per_hour := Content.cfg_f("time.day_length_seconds", 600.0) / 24.0
	var travel_hours := dist / (tiles_per_sec * sec_per_hour)
	return {
		"title": "Parcel for %s" % target.name,
		"reward_gold": int(round(float(param("base_reward", 20)) + dist * float(param("reward_per_tile", 0.25)))),
		"duration_hours": ceili(travel_hours * float(param("slack", 2.5)) + float(param("grace_hours", 12))),
		"data": {"target": target.id},
	}


func on_accept(_q: Dictionary) -> String:
	if GameState.add_cargo("parcel", 1) < 1:
		return "Not enough cargo space for the parcel."
	return ""


func can_complete(q: Dictionary, town_id: String) -> bool:
	return town_id == q.data.target and GameState.cargo_qty("parcel") >= 1


func complete(_q: Dictionary) -> void:
	GameState.remove_cargo("parcel", 1)


func on_fail(_q: Dictionary) -> void:
	GameState.remove_cargo("parcel", 1)


func on_event(q: Dictionary, event: String, _args: Dictionary) -> void:
	if event == "player_died":
		GameState.quests.fail(q, "the parcel was lost")


func describe(q: Dictionary) -> String:
	return "Deliver a parcel from %s to %s." % [GameState.town_name(q.town_id), GameState.town_name(q.data.target)]
