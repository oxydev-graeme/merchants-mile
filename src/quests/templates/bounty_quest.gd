class_name BountyQuest
extends QuestTemplate
## "Bounty": a pack of beasts is harrying one of the town's roads. Kill N of them near their
## lair (a point part-way along the road) and come back for the reward. The pack lives at the
## lair while the bounty is open (MobSpawner._bounty_packs); kills of that kind of creature
## anywhere near the lair count. Night creatures only come out after dark. Optional, like all
## combat: the reward is the reason to fight, and you can always leave it on the board.


func generate(ctx: Dictionary) -> Dictionary:
	var w: WorldModel = ctx.world
	var rng: RandomNumberGenerator = ctx.rng
	var town: Dictionary = ctx.town
	var pirates := _pirates(w, town, rng)
	if not pirates.is_empty():
		return pirates
	var roads: Array = w.roads.filter(func(r): return r.a == town.id or r.b == town.id)
	if roads.is_empty():
		return {}
	var road: Dictionary = roads[rng.randi() % roads.size()]
	var pts: Array = road.get("points", [])
	if pts.size() < 3:
		return {}
	var other := str(road.b if road.a == town.id else road.a)
	var lair := Vector2i.MAX
	var min_town := float(param("min_town_tiles", 40))
	for attempt in 8:
		var p: Vector2i = pts[rng.randi_range(1, pts.size() - 2)]
		var near := w.nearest_town(w.tile_center(p))
		if not near.is_empty() and near.distance / w.tile_size < min_town:
			continue
		lair = p
		break
	if lair == Vector2i.MAX:
		return {}
	var mob := _pick_mob(w.biome_id(w.biome_at(lair.x, lair.y)), rng)
	if mob == "":
		return {}
	var need := rng.randi_range(int(param("min_kills", 3)), int(param("max_kills", 5)))
	var mdef := Content.get_entry("mobs", mob)
	var tough := float(mdef.get("hp", 30)) * float(mdef.get("damage", 8)) / 240.0  # a wolf is 1
	var days := rng.randi_range(int(param("min_days", 3)), int(param("max_days", 5)))
	return {
		"title": "Bounty: %d %s" % [need, _plural(mdef, need)],
		"reward_gold": int(round(float(param("base_reward", 30)) + need * float(param("reward_per_kill", 14)) * clampf(tough, 0.6, 3.0))),
		"duration_hours": days * 24,
		"data": {"mob": mob, "need": need, "killed": 0, "lair": [lair.x, lair.y], "road_to": other},
	}


## At a port city near an uncleared pirate haven: sometimes a bounty on the pirates themselves.
## Their lair is the cove; clearing it makes the sea lanes round it safe for a while (Ports).
func _pirates(w: WorldModel, town: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	if not GameState.has_game() or not Ports.has(str(town.id), "customs") or rng.randf() > float(param("pirate_chance", 0.5)):
		return {}
	var reach := Content.cfg_f("sea.haven_radius_tiles", 260.0) * 3.0
	for s in Ports.havens():
		if Vector2(s.tile).distance_to(Vector2(town.tile)) > reach:
			continue
		var need := rng.randi_range(int(param("min_kills", 3)) + 1, int(param("max_kills", 5)) + 1)
		var days := rng.randi_range(int(param("min_days", 3)) + 2, int(param("max_days", 5)) + 3)
		var near := w.nearest_town(w.tile_center(s.tile))
		return {
			"title": "Bounty: the pirates of %s" % str(near.get("town", {}).get("name", "the coast")),
			"reward_gold": int(round(float(param("base_reward", 30)) * 3.0 + need * float(param("reward_per_kill", 14)) * 2.0)),
			"duration_hours": days * 24,
			"data": {"mob": "pirate", "need": need, "killed": 0, "lair": [s.tile.x, s.tile.y], "road_to": str(near.get("town", {}).get("id", town.id)), "cove": str(s.id)},
		}
	return {}


func complete(q: Dictionary) -> void:
	if q.get("data", {}).has("cove"):
		Ports.clear_haven(str(q.data.cove))
		Events.message.emit("With the cove cleared, the lanes round it will be safe for %d days." % Content.cfg_i("sea.bounty_safe_days", 10))


## A creature that lives where the lair is, preferring ones about by day.
func _pick_mob(biome: String, rng: RandomNumberGenerator) -> String:
	var day: Array = []
	var night: Array = []
	for m in Content.all("mobs"):
		if not (m.get("biomes", []) as Array).has(biome):
			continue
		(night if str(m.get("active", "always")) == "night" else day).append(str(m.id))
	var pool := day if not day.is_empty() else night
	return "" if pool.is_empty() else str(pool[rng.randi() % pool.size()])


func on_event(q: Dictionary, event: String, args: Dictionary) -> void:
	if event != "mob_killed" or str(args.get("mob_id", "")) != str(q.data.mob) or remaining(q) <= 0:
		return
	var pos: Vector2 = args.get("position", Vector2.INF)
	if pos.distance_to(lair_pos(q)) > float(param("radius_tiles", 22)) * GameState.world.tile_size:
		return
	q.data.killed = int(q.data.killed) + 1
	var mdef := Content.get_entry("mobs", str(q.data.mob))
	if remaining(q) <= 0:
		Events.message.emit("Bounty done: the %s on the road to %s are dealt with. Collect in %s." % [_plural(mdef, 2), GameState.town_name(str(q.data.road_to)), GameState.town_name(str(q.town_id))])
	else:
		Events.message.emit("Bounty: %d of %d %s." % [int(q.data.killed), int(q.data.need), _plural(mdef, int(q.data.need))])


func can_complete(q: Dictionary, town_id: String) -> bool:
	return town_id == str(q.town_id) and remaining(q) <= 0


func describe(q: Dictionary) -> String:
	var mdef := Content.get_entry("mobs", str(q.data.mob))
	if q.data.has("cove"):
		return "Pirates working out of a cove near %s are taking ships on the lanes. Kill %d of them at the cove (marked on the map) and come back to %s%s. Clear it and the lanes round it stay safe for a while." % [
			GameState.town_name(str(q.data.road_to)), int(q.data.need), GameState.town_name(str(q.town_id)), " (%d done)" % int(q.data.killed) if str(q.get("state", "")) == "active" else ""]
	var when := " They come out after dark." if str(mdef.get("active", "always")) == "night" else ""
	var done := " (%d done)" % int(q.data.killed) if str(q.get("state", "")) == "active" else ""
	return "%s are harrying the road from %s to %s. Kill %d near their lair (marked on the map) and come back to %s%s.%s" % [
		_cap(_plural(mdef, 2)), GameState.town_name(str(q.town_id)), GameState.town_name(str(q.data.road_to)),
		int(q.data.need), GameState.town_name(str(q.town_id)), done, when]


static func lair_pos(q: Dictionary) -> Vector2:
	var l: Array = q.data.lair
	return GameState.world.tile_center(Vector2i(int(l[0]), int(l[1])))


static func remaining(q: Dictionary) -> int:
	return int(q.data.need) - int(q.data.killed)


static func _cap(s: String) -> String:
	return s.left(1).to_upper() + s.substr(1)


static func _plural(mdef: Dictionary, n: int) -> String:
	var name := str(mdef.get("name", "creature")).to_lower()
	if n == 1:
		return name
	if name.ends_with("f"):
		return name.left(-1) + "ves"
	return name + "s"
