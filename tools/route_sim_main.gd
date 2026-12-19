extends Node
## Runs RouteSim strategies on one or more seeds and prints a comparison.
## Usage: tools/route_sim.sh [--seeds=1,2,3] [--days=30] [--strategies=oracle,known,loop,random]
##        [--gold=N] [--no-upgrade] [--day-only] [--max-leg=16] [--log=strategy]


func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	var seeds: Array = str(args.get("seeds", "1,2,3")).split(",")
	if args.has("fleet"):
		_fleet(seeds, int(args.get("days", "30")))
		get_tree().quit()
		return
	var days := int(args.get("days", "30"))
	var strategies: Array = str(args.get("strategies", ",".join(RouteSim.STRATEGIES))).split(",")
	var log_strategy := str(args.get("log", ""))
	var all: Array = []
	print("Route sim: %d days, seeds %s, %s, %s" % [days, ",".join(seeds), "no upgrades" if args.has("no-upgrade") else "buys transport when it can",
		"day travel only (inn at night)" if args.has("day-only") else "walks through the night"])
	for s in seeds:
		print("\n== seed %s" % s)
		print("%-8s %8s %8s %6s %6s %7s %6s %6s %7s  %s" % ["strategy", "worth", "gold/d", "trips", "empty", "road h", "night", "tolls", "top %", "top route / upgrades"])
		for st in strategies:
			var sim := RouteSim.new()
			sim.strategy = st
			sim.seed_value = int(s)
			sim.upgrade = not args.has("no-upgrade")
			sim.max_leg_hours = float(args.get("max-leg", "16"))
			sim.day_only = args.has("day-only")
			if args.has("gold"):
				sim.start_gold = int(args.gold)
			sim.verbose = st == log_strategy
			var t0 := Time.get_ticks_msec()
			var r := sim.run(days)
			r["ms"] = Time.get_ticks_msec() - t0
			all.append(r)
			print("%-8s %8d %8.1f %6d %6d %7.0f %5.0f%% %6d %6.0f%%  %s | %s" % [st, r.worth, r.per_day, r.trips, r.empty, r.road_h, float(r.night_share) * 100.0, r.tolls, float(r.top_share) * 100.0, r.top_route, ", ".join(r.upgrades)])
			for l in sim.lines:
				print("    ", l)
	_summary(all, strategies)
	get_tree().quit()


## --fleet: one ship of each class on the best loop and on a lazy one, per seed.
func _fleet(seeds: Array, days: int) -> void:
	print("Fleet sim: %d days, seeds %s. Net gain per day including cargo at cost, and days to recover the hull price." % [days, ",".join(seeds)])
	for s in seeds:
		print("\n== seed %s" % s)
		for cls in Content.ids("ships"):
			for lazy in [false, true]:
				var sim := RouteSim.new()
				sim.seed_value = int(s)
				var r := sim.fleet_run(str(cls), days, lazy)
				print("%-8s %-5s %8.1f/d  payback %6s  %s%s" % [cls, "lazy" if lazy else "best", float(r.per_day), ("%.0f d" % float(r.payback)) if float(r.payback) < 9999.0 else "never",
					r.route, "  SANK" if r.sank else ""])


func _summary(all: Array, strategies: Array) -> void:
	var mean := {}
	for st in strategies:
		var rs := all.filter(func(r): return r.strategy == st)
		var sum := 0.0
		var top := 0.0
		for r in rs:
			sum += float(r.per_day)
			top += float(r.top_share)
		mean[st] = {"per_day": sum / maxf(1.0, rs.size()), "top": top / maxf(1.0, rs.size())}
	print("\n== mean gold per day")
	var ceiling := float(mean.get("oracle", {}).get("per_day", 0.0))
	for st in strategies:
		var pd: float = mean[st].per_day
		print("%-8s %8.1f   %s   top route %.0f%% of profit" % [st, pd, ("%3.0f%% of oracle" % (100.0 * pd / ceiling)) if ceiling > 0.0 else "", float(mean[st].top) * 100.0])
	if mean.has("loop") and ceiling > 0.0:
		var ratio := float(mean.loop.per_day) / ceiling
		print("\nVerdict: ", "one fixed route earns %.0f%% of the best play. " % (ratio * 100.0) + (
			"That's a dominant strategy: thinking barely pays." if ratio >= 0.8 else
			"Rethinking routes pays, but not by much." if ratio >= 0.6 else
			"Reading the market pays well over a fixed route."))
	if mean.has("oracle") and float(mean.oracle.top) >= 0.5:
		print("The oracle earns over half its profit on one route: the map has a money pump.")
