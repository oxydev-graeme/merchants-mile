class_name Weather
extends RefCounted
## Rain, storms and fog. A pure function of the world seed and the game hour (nothing saved):
## the sky rolls a new state every `weather.block_hours` from weighted chances in config, and
## eases from one to the next over the first hour of a block. Effects:
##   rain   carts bog down off the road (GameState.speed_mult), creatures see less far
##   storm  heavier rain, a darker sky, lightning; creatures see much less far
##   fog    only in the small hours and the morning: a white haze that hides you and them
## The first day is always fair. Deserts stay dry (rain falls as nothing there; WeatherLayer checks the biome).
## Console: `weather rain|storm|fog|clear|auto`.

const STATES := {
	"clear":    {"rain": 0.0, "dark": 0.0,  "fog": 0.0, "sight": 1.0},
	"overcast": {"rain": 0.0, "dark": 0.12, "fog": 0.0, "sight": 1.0},
	"rain":     {"rain": 0.55, "dark": 0.2, "fog": 0.0, "sight": 0.8},
	"storm":    {"rain": 1.0, "dark": 0.38, "fog": 0.0, "sight": 0.6},
	"fog":      {"rain": 0.0, "dark": 0.08, "fog": 1.0, "sight": 0.55},
}

static var forced := ""  ## console override ("" = follow the sky)


## The state id for the block containing game hour `h`.
static func state_at(h: float) -> String:
	if forced != "":
		return forced
	if h < 24.0:
		return "clear"  # the first day is always fair
	var block_h := Content.cfg_f("weather.block_hours", 6.0)
	var block := floori(h / block_h)
	var seed_v := GameState.world.world_seed if GameState.world else 0
	var r := WorldModel.hash2(block, 17, seed_v + 4049)
	var hour_of_day := fposmod(block * block_h, 24.0)
	var chances: Dictionary = Content.cfg("weather.chances", {"overcast": 0.2, "rain": 0.16, "storm": 0.05, "fog": 0.2})
	for id in ["storm", "rain", "fog", "overcast"]:
		var c := float(chances.get(id, 0.0))
		if id == "fog" and not (hour_of_day < 10.0):
			continue  # mist only in the small hours and the morning
		if r < c:
			return id
		r -= c
	return "clear"


## Current blended values: {"id", "rain", "dark", "fog", "sight"}.
static func now() -> Dictionary:
	return at(GameClock.total_hours)


static func at(h: float) -> Dictionary:
	var block_h := Content.cfg_f("weather.block_hours", 6.0)
	var cur := state_at(h)
	var into := fposmod(h, block_h)
	var out: Dictionary = STATES[cur].duplicate()
	out["id"] = cur
	if into < 1.0 and forced == "":
		var prev: Dictionary = STATES[state_at(h - block_h)]
		for k in ["rain", "dark", "fog", "sight"]:
			out[k] = lerpf(float(prev[k]), float(out[k]), into)
	return out


static func label(id: String) -> String:
	return {"clear": "", "overcast": "Overcast", "rain": "Rain", "storm": "Storm", "fog": "Fog"}.get(id, "")


## Multiplier on creatures' sight range.
static func sight_mult() -> float:
	return float(now().sight)


## Multiplier on a cart's off-road speed: wet ground bogs wheels down.
static func mud_mult() -> float:
	return 1.0 - float(now().rain) * Content.cfg_f("weather.mud_slow", 0.35)
