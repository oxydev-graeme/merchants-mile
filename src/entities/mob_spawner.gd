class_name MobSpawner
extends Node
## Spawns mobs off-screen around the player. Rates and caps blend from day to night values
## (config.json "mobs"). Fewer spawns near roads, none near towns, lit campfires, or while in a town.
## A mob is eligible if its "active" matches the time and its "biomes" include the spot.

var entities: Node2D
var player: Node2D
var rng := RandomNumberGenerator.new()
var _timer := 0.0


func setup(p_entities: Node2D, p_player: Node2D) -> void:
	entities = p_entities
	player = p_player
	rng.randomize()


func mob_count() -> int:
	return get_tree().get_nodes_in_group("mobs").size()


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = Content.cfg_f("mobs.spawn_interval", 1.0)
	_bounty_packs()
	if GameState.current_town_id != "":
		return
	var dark := GameClock.darkness()
	var cap := roundi(lerpf(Content.cfg_f("mobs.day_max", 3), Content.cfg_f("mobs.night_max", 12) + Danger.extra_cap(Danger.level_at(player.global_position)), dark))
	if mob_count() >= cap:
		return
	var chance := lerpf(Content.cfg_f("mobs.day_spawn_chance", 0.08), Content.cfg_f("mobs.night_spawn_chance", 0.6), dark)
	if rng.randf() > chance:
		return
	try_spawn()


## Attempt one spawn near the player. Returns the mob or null. Also used by debug tools.
func try_spawn(min_tiles: float = -1.0, max_tiles: float = -1.0) -> Mob:
	var w := GameState.world
	if min_tiles < 0.0:
		min_tiles = Content.cfg_f("mobs.spawn_min_tiles", 16)
		max_tiles = Content.cfg_f("mobs.spawn_max_tiles", 24)
	var pos := player.global_position + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(min_tiles, max_tiles) * w.tile_size
	var t := w.tile_of(pos)
	if not w.is_walkable(t) or w.is_override(t) or not GameState.structure_at(t).is_empty():
		return null
	if not GameState.camp_at(pos, 2.0).is_empty():
		return null
	var near := w.nearest_town(pos)
	if not near.is_empty() and near.distance < w.town_radius_px(near.town) + Content.cfg_f("world.town_safe_radius", 9.0) * w.tile_size:
		return null
	if _near_road(t, 3) and rng.randf() > Content.cfg_f("mobs.road_spawn_factor", 0.35):
		return null
	var biome := w.biome_id(w.biome_at(t.x, t.y))
	var night := GameClock.is_night()
	var ids: Array = []
	var weights: Array = []
	var total := 0.0
	for m in Content.all("mobs"):
		var active := str(m.get("active", "always"))
		if (active == "night" and not night) or (active == "day" and night):
			continue
		if not m.get("biomes", []).has(biome):
			continue
		ids.append(m.id)
		weights.append(float(m.get("spawn_weight", 1.0)))
		total += weights[-1]
	if ids.is_empty():
		return null
	var r := rng.randf() * total
	var pick: String = ids[-1]
	for i in ids.size():
		r -= weights[i]
		if r <= 0.0:
			pick = ids[i]
			break
	var mob := Mob.new()
	mob.setup(pick)
	mob.position = w.tile_center(t)
	entities.add_child(mob)
	return mob


## Keeps each active bounty's pack at its lair while the player is near: up to "pack" of them
## alive at once (fewer as the bounty nears its count), topped up out of sight.
func _bounty_packs() -> void:
	if GameState.quests == null:
		return
	var w := GameState.world
	for q in GameState.quests.active:
		if str(q.template) != "bounty":
			continue
		var lair := BountyQuest.lair_pos(q)
		var dist := player.global_position.distance_to(lair)
		if dist > Content.cfg_f("mobs.despawn_tiles", 40.0) * w.tile_size * 0.8:
			continue
		var def := Content.get_entry("mobs", str(q.data.mob))
		var active := str(def.get("active", "always"))
		if (active == "night" and not GameClock.is_night()) or (active == "day" and GameClock.is_night()):
			continue
		var group := "bounty_%d" % int(q.uid)
		var want := mini(BountyQuest.remaining(q), int(GameState.quests.template("bounty").param("pack", 3)))
		if get_tree().get_nodes_in_group(group).size() >= want:
			continue
		var at := lair + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, 3.0) * w.tile_size
		if at.distance_to(player.global_position) < 7.0 * w.tile_size or not w.is_walkable(w.tile_of(at)):
			continue
		var mob := Mob.new()
		mob.setup(str(q.data.mob))
		mob.position = at
		mob.home = lair
		mob.add_to_group(group)
		entities.add_child(mob)


func _near_road(t: Vector2i, r: int) -> bool:
	var w := GameState.world
	for dy in range(-r, r + 1, 2):
		for dx in range(-r, r + 1, 2):
			if w.is_override(t + Vector2i(dx, dy)):
				return true
	return false
