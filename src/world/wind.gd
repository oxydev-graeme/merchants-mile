class_name Wind
extends RefCounted
## One wind for everything that sways or drifts (grass, canopies, smoke, falling leaves, cloud
## shadows). A steady breeze with slow random gusts, stronger in rain and storms. Pure function of
## time, so every system agrees without talking. Tuning: config.json "wind".


## Signed strength, roughly -1..1 (positive blows to the right).
static func strength(t: float = -1.0) -> float:
	if t < 0.0:
		t = Time.get_ticks_msec() / 1000.0
	var base := Content.cfg_f("wind.base", 0.35)
	var gust := Content.cfg_f("wind.gust", 0.45)
	# Slow gusts: a few incommensurate sines read as random without being noisy.
	var g := 0.5 + 0.5 * sin(t * 0.31) * sin(t * 0.137 + 1.7) + 0.25 * sin(t * 0.83 + 0.4)
	var w := Weather.now()
	var storm := 1.0 + float(w.get("rain", 0.0)) * Content.cfg_f("wind.rain_boost", 0.8)
	return clampf((base + gust * maxf(0.0, g)) * storm, 0.0, 1.6)
