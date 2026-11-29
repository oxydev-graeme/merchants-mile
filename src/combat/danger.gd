class_name Danger
extends RefCounted
## How dangerous the country is, by region rather than by player level (no kill XP: pillar 4,
## see DECISIONS.md). Level 1 round the starting town rises to config "danger.levels" toward the
## far side of the continent; some biomes (swamps, mountains) add to it. Creatures born in
## harder country have more health, hit harder and are a little quicker (never enough to
## out-run a sprinting player), drop more, and more of them come out at night. Ruins and
## wrecks out there hold more gold. Pure functions of the world and a position.


static func _cfg(key: String, default_value: float) -> float:
	return Content.cfg_f("danger." + key, default_value)


static func max_level() -> int:
	return Content.cfg_i("danger.levels", 5)


## Danger level (1..max) at world px `pos`.
static func level_at(pos: Vector2) -> int:
	var w := GameState.world
	if w == null or w.towns.is_empty():
		return 1
	var start := w.tile_center(w.towns[0].tile)
	var full := _cfg("full_tiles", 1400.0) * w.tile_size
	var f := clampf(pos.distance_to(start) / full, 0.0, 1.0)
	var lvl := 1 + floori(f * (max_level() - 1) + 0.0001)
	var t := w.tile_of(pos)
	if w.in_bounds(t.x, t.y):
		var biome := w.biome_id(w.biome_at(t.x, t.y))
		lvl += int(Content.cfg("danger.biome_bonus", {}).get(biome, 0))
	return clampi(lvl, 1, max_level())


static func name_of(level: int) -> String:
	var names: Array = Content.cfg("danger.names", ["Tame", "Wild", "Dangerous", "Perilous", "Deadly"])
	return str(names[clampi(level - 1, 0, names.size() - 1)])


## A creature's stats for `level`: a copy of its mobs.json entry with hp, damage, speed and
## drop chances scaled, and a name prefix at the top levels ("Dire wolf").
static func scaled_def(def: Dictionary, level: int) -> Dictionary:
	var d := def.duplicate(true)
	var k := float(maxi(0, level - 1))
	if k == 0.0:
		d["level"] = 1
		return d
	d["level"] = level
	d["hp"] = float(def.get("hp", 20)) * (1.0 + _cfg("hp_per_level", 0.35) * k)
	d["damage"] = float(def.get("damage", 5)) * (1.0 + _cfg("damage_per_level", 0.25) * k)
	d["speed"] = float(def.get("speed", 50)) * minf(1.0 + _cfg("speed_per_level", 0.03) * k, _cfg("max_speed_mult", 1.1))
	var drops: Array = []
	for dr in def.get("drops", []):
		var e: Dictionary = (dr as Dictionary).duplicate()
		e["chance"] = minf(1.0, float(dr.get("chance", 1.0)) + _cfg("drop_chance_per_level", 0.1) * k)
		drops.append(e)
	d["drops"] = drops
	var prefixes: Dictionary = Content.cfg("danger.prefixes", {})
	if prefixes.has(str(level)):
		d["name"] = "%s %s" % [str(prefixes[str(level)]), str(def.get("name", def.get("id", ""))).to_lower()]
	return d


## The night spawn cap gains this many creatures at `level`.
static func extra_cap(level: int) -> int:
	return roundi(_cfg("night_cap_per_level", 1.0) * (level - 1))


## Gold multiplier for searching places at `level`.
static func loot_mult(level: int) -> float:
	return 1.0 + _cfg("loot_per_level", 0.25) * (level - 1)


## Tint for a creature of `level` (harder ones look darker and redder).
static func tint(level: int) -> Color:
	var k := float(level - 1) / maxf(1.0, max_level() - 1)
	return Color.WHITE.lerp(Color(1.0, 0.72, 0.68), k * 0.8)
