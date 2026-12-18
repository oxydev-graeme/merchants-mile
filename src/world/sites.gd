class_name Sites
extends RefCounted
## Places of interest out in the wild (data/sites.json): ruined towers, wayside shrines, wrecked
## wagons, abandoned camps. Placed by WorldGen as its last stage (place()), from their own RNG
## so adding sites never moves towns or roads. Each clears a small patch of ground (overrides)
## and is a WorldModel.sites entry {id, type, tile}. SiteNode draws it.
## State lives in GameState.sites: site id -> {"seen", "looted", "prayed" (day)}. Saved.
##   search: one-time salvage (goods pop out onto the ground, plus gold). Ruins searched at
##           night wake what sleeps in them ("night_wakes": [mob, n]).
##   pray:   a shrine restores health and stamina, once a day each.

const SEE_TILES := 14.0
const REACH := 26.0  ## px from the player to the site's base


static func place(w: WorldModel) -> void:
	w.sites = []
	w.site_by_id = {}
	var defs := Content.all("sites")
	if defs.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = w.world_seed * 13 + 5
	var want := Content.cfg_i("sites.count", 140)
	var spacing := Content.cfg_f("sites.spacing_tiles", 90.0)
	var n := w.size_chunks
	var cs := w.chunk_size
	var total := 0.0
	for d in defs:
		total += float(d.get("weight", 1.0))
	for attempt in want * 40:
		if w.sites.size() >= want:
			break
		var r := rng.randf() * total
		var def: Dictionary = defs[-1]
		for d in defs:
			r -= float(d.get("weight", 1.0))
			if r <= 0.0:
				def = d
				break
		var tile := Vector2i.MAX
		if def.get("near_road", false):
			tile = _beside_road(w, rng)
		else:
			var c := Vector2i(rng.randi_range(3, n - 4), rng.randi_range(3, n - 4))
			tile = Vector2i(c.x * cs + rng.randi_range(2, cs - 3), c.y * cs + rng.randi_range(2, cs - 3))
			if not (def.get("biomes", []) as Array).has(w.biome_id(w.biome_at(tile.x, tile.y))):
				continue
		if tile == Vector2i.MAX or not _clear_ground(w, tile, 3) or _near_town(w, tile):
			continue
		var crowded := false
		for s in w.sites:
			if Vector2(s.tile).distance_to(Vector2(tile)) < spacing:
				crowded = true
				break
		if crowded:
			continue
		var site := {"id": "site_%d" % w.sites.size(), "type": str(def.id), "tile": tile}
		w.sites.append(site)
		w.site_by_id[site.id] = site
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				if dx * dx + dy * dy <= 5:
					var p := tile + Vector2i(dx, dy)
					w.set_override(p, w.base_tile_at(p.x, p.y))


## A tile a few steps off a random road, or Vector2i.MAX.
static func _beside_road(w: WorldModel, rng: RandomNumberGenerator) -> Vector2i:
	if w.roads.is_empty():
		return Vector2i.MAX
	var road: Dictionary = w.roads[rng.randi() % w.roads.size()]
	var pts: Array = road.get("points", [])
	if pts.size() < 3:
		return Vector2i.MAX
	var i := rng.randi_range(1, pts.size() - 2)
	var a := Vector2(pts[i])
	var b := Vector2(pts[i + 1])
	var at := a.lerp(b, rng.randf())
	var side := (b - a).normalized().orthogonal() * (1.0 if rng.randf() < 0.5 else -1.0)
	return Vector2i((at + side * rng.randf_range(5.0, 7.0)).round())


## Walkable plain ground (no road, river, town or water) in a radius.
static func _clear_ground(w: WorldModel, t: Vector2i, r: int) -> bool:
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var p := t + Vector2i(dx, dy)
			if not w.in_bounds(p.x, p.y) or w.is_override(p) or not w.tile_walkable(w.base_tile_at(p.x, p.y)):
				return false
	return true


static func _near_town(w: WorldModel, t: Vector2i) -> bool:
	for town in w.towns:
		var room := float(town.get("layout", {}).get("max_radius", TownLayout.clear_radius(town))) + 16.0
		if Vector2(town.tile).distance_to(Vector2(t)) < room:
			return true
	return false


# --- State --------------------------------------------------------------------

static func def_of(site: Dictionary) -> Dictionary:
	return Content.get_entry("sites", str(site.type))


static func name_of(site: Dictionary) -> String:
	return str(def_of(site).get("name", site.type))


static func state(site_id: String) -> Dictionary:
	if not GameState.sites.has(site_id):
		GameState.sites[site_id] = {}
	return GameState.sites[site_id]


static func is_seen(site_id: String) -> bool:
	return GameState.sites.get(site_id, {}).get("seen", false)


static func is_shrine(site: Dictionary) -> bool:
	return str(def_of(site).get("action", "")) == "pray"


static func is_spent(site: Dictionary) -> bool:
	var st: Dictionary = GameState.sites.get(str(site.id), {})
	if is_shrine(site):
		return int(st.get("prayed", -1)) == GameClock.day()
	return st.get("looted", false)


## Where the player stands to use it: the bottom centre of its tile.
static func base_of(site: Dictionary) -> Vector2:
	var w := GameState.world
	return w.tile_center(site.tile) + Vector2(0, w.tile_size / 2.0)


## Marks sites near `pos` as seen. Returns the newly seen ones.
static func look_around(pos: Vector2) -> Array:
	var w := GameState.world
	var out: Array = []
	var r := SEE_TILES * w.tile_size
	for s in w.sites_near_chunk(pos):
		if not is_seen(str(s.id)) and pos.distance_to(w.tile_center(s.tile)) < r:
			state(str(s.id)).seen = true
			out.append(s)
	return out


## The site within reach of `pos`, or {}.
static func near(pos: Vector2) -> Dictionary:
	for s in GameState.world.sites_near_chunk(pos):
		if pos.distance_to(base_of(s)) < REACH:
			return s
	return {}


static func prompt(site: Dictionary) -> String:
	if is_shrine(site):
		if is_spent(site):
			return "%s. You have rested here today." % name_of(site)
		return "[E] Rest at the %s (heals you)" % name_of(site).to_lower()
	if is_spent(site):
		if site.type == "ruin":
			return "[E] Descend into the cave"
		if str(site.id).begins_with("isle_wreck_"):
			return "[E] Row to the outlying islet"
		return "%s, picked clean." % name_of(site)
	return "[E] Search the %s" % name_of(site).to_lower()


## Uses the site. Returns {"msg": String, "wake": [mob id, n] (optional), "rest": bool}.
static func use(site: Dictionary) -> Dictionary:
	var d := def_of(site)
	var st := state(str(site.id))
	st.seen = true
	if is_shrine(site):
		if is_spent(site):
			return {"msg": "You have already rested at this shrine today. Come back tomorrow."}
		st.prayed = GameClock.day()
		GameState.heal(GameState.health_max())
		return {"msg": "You kneel at the shrine a while. Your wounds close and your legs feel fresh.", "rest": true}
	if st.get("looted", false):
		return {"msg": "There's nothing left here."}
	st.looted = true
	var gains := loot_for(site)
	var center := base_of(site) - Vector2(0, 8)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([GameState.world.world_seed, site.id, "drop"])
	var names: Array[String] = []
	for g in gains:
		if g == "gold":
			continue
		GameState.drop_on_ground(g, int(gains[g]), center + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(8.0, 16.0), center)
		names.append("%d %s" % [gains[g], str(Content.get_entry("goods", g).get("name", g)).to_lower()])
	var gold := roundi(int(gains.get("gold", 0)) * Danger.loot_mult(Danger.level_at(base_of(site))))  # wilder country, richer pickings
	if gold > 0:
		GameState.add_gold(gold, name_of(site))
		names.append("%d gold" % gold)
	var out := {"msg": "You search the %s and find %s." % [name_of(site).to_lower(), _list(names) if not names.is_empty() else "nothing worth carrying"]}
	out.msg += GameState.Almanac.discover(site)
	if d.has("night_wakes") and GameClock.is_night():
		out.wake = d.night_wakes
		out.msg += " Something stirs in the rubble."
	GameState.stats.sites_searched = int(GameState.stats.get("sites_searched", 0)) + 1
	return out


## What searching this site yields: good -> qty, plus "gold". Fixed per site (seeded).
static func loot_for(site: Dictionary) -> Dictionary:
	var d := def_of(site)
	if site.has("goods"):  # a ship that sank: what's left of her own cargo (Ports.add_wreck)
		var gs: Dictionary = (site.goods as Dictionary).duplicate()
		if int(site.get("gold", 0)) > 0:
			gs["gold"] = int(site.gold)
		return gs
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([GameState.world.world_seed, site.id, "loot"])
	var out := {}
	var loot: Dictionary = d.get("loot", {})
	for g in loot:
		out[g] = rng.randi_range(int(loot[g][0]), int(loot[g][1]))
	var ch: Dictionary = d.get("chance", {})
	for g in ch:
		if rng.randf() < float(ch[g][0]):
			out[g] = int(out.get(g, 0)) + rng.randi_range(int(ch[g][1]), int(ch[g][2]))
	if d.has("cargo"):  # a wreck: a few ordinary trade goods
		var pool: Array = []
		for g in Content.ids("goods"):
			var e := Content.get_entry("goods", g)
			var bp := float(e.get("base_price", 0))
			if e.get("tradeable", true) and not e.get("quest_item", false) and not e.get("contraband", false) and bp >= 6.0 and bp <= 60.0:
				pool.append(g)
		for i in rng.randi_range(int(d.cargo[0]), int(d.cargo[1])):
			if pool.is_empty():
				break
			var g: String = pool[rng.randi() % pool.size()]
			out[g] = int(out.get(g, 0)) + rng.randi_range(int(d.cargo_qty[0]), int(d.cargo_qty[1]))
	if d.has("gold"):
		var gold := rng.randi_range(int(d.gold[0]), int(d.gold[1]))
		if gold > 0:
			out["gold"] = gold
	return out


static func _list(items: Array[String]) -> String:
	if items.size() <= 1:
		return "".join(items)
	return ", ".join(items.slice(0, items.size() - 1)) + " and " + items[-1]
