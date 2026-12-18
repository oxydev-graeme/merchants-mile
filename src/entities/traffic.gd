extends Node
## Public freight visually retraces successful exchanges. The dawn ledger owns stock.
const Freight := preload("res://src/entities/freight.gd")
var entities: Node2D
var player: Node2D
var active := {}


static func progress(hour: float) -> float:
	# Outward 06-12, unload until 14, home by 20.
	return clampf((hour - 6.0) / 6.0, 0.0, 1.0) - clampf((hour - 14.0) / 6.0, 0.0, 1.0)


func _process(_delta: float) -> void:
	var seen := {}
	for tr in GameState.traders:
		if Fleet.is_ship(tr) and tr.state == "road":
			_show(seen, str(tr.id), TradingHouse.position(tr), Fleet.def_of(tr).get("sprite", "ship_cog"))
	var s := GameState.legacy
	var h := GameClock.hour_f()
	if h >= 6 and h < 20:
		for sea in [false, true]:
			if int(s.get("voyage_day" if sea else "exchange_day", -1)) != GameClock.day():
				continue
			var path := SeaLanes.route(s.gate, s.isle) if sea else TradingHouse.path(s.port, s.farm)
			if path.is_empty() or path.points.is_empty():
				continue
			var distance := progress(h) * float(path.length)
			var tile: Vector2 = SeaLanes.along(path.points, distance) if sea else Pedlars._along(path.points, distance)[0]
			var pos := GameState.world.tile_center(Vector2i.ZERO) + tile * GameState.world.tile_size
			_show(seen, "sea" if sea else "land", pos, "ship_coaster" if sea else "")
			if not sea and seen.has("land"):
				# Place the carter along the road, including around a corner.
				var lead := 14.0 / GameState.world.tile_size
				var ahead := distance + (lead if h < 12 else -lead)
				if ahead > path.length or ahead < 0:
					ahead = distance + (-lead if h < 12 else lead)
				var feet: Vector2 = Pedlars._along(path.points, ahead)[0]
				active.land.drive((feet - tile) * GameState.world.tile_size, h < 12 or h >= 14, _delta)
	for key in active.keys():
		if not seen.has(key):
			active[key].queue_free()
			active.erase(key)


func _show(seen: Dictionary, key: String, pos: Vector2, art: String) -> void:
	if pos.distance_to(player.global_position) > GameState.world.tile_size * 45:
		return
	seen[key] = true
	if not active.has(key):
		var vehicle := Freight.new()
		if art != "":
			vehicle.vessel(art)
		entities.add_child(vehicle)
		active[key] = vehicle
	active[key].position = pos
