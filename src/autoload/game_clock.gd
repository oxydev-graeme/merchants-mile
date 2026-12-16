extends Node
## Game time. One game day lasts `time.day_length_seconds` real seconds (config.json).
## Time is stored as total game hours since Day 1, 00:00. Pauses with the scene tree.
## Emits Events.hour_changed / day_started / phase_changed.

var total_hours: float = 8.0
var _phase: String = ""


func _ready() -> void:
	total_hours = Content.cfg_f("time.start_hour", 8.0)
	_phase = phase()


func _process(delta: float) -> void:
	var hours_per_second := 24.0 / maxf(1.0, Content.cfg_f("time.day_length_seconds", 600.0))
	var start := Time.get_ticks_usec()
	advance(delta * hours_per_second)
	var elapsed := Time.get_ticks_usec() - start
	if elapsed > 50000:
		print("Slow clock update (ms): ", elapsed / 1000.0, " at ", time_string())


## Move time forward, firing an hour_changed event for every whole hour crossed.
func advance(hours: float) -> void:
	var before := floori(total_hours)
	total_hours += hours
	var after := floori(total_hours)
	for h in range(before + 1, after + 1):
		Events.hour_changed.emit(h / 24 + 1, h % 24)
		if h % 24 == 0:
			Events.day_started.emit(h / 24 + 1)
	var p := phase()
	if p != _phase:
		_phase = p
		Events.phase_changed.emit(p)


## Jump forward to the next time the clock reads `hour` (0-23).
func skip_to_hour(hour: float) -> void:
	var diff := fposmod(hour - hour_f(), 24.0)
	if diff < 0.01:
		diff = 24.0
	advance(diff)


func set_time(hours: float) -> void:
	total_hours = hours
	_phase = phase()


func day() -> int:
	return floori(total_hours / 24.0) + 1


func hour_f() -> float:
	return fposmod(total_hours, 24.0)


func time_string() -> String:
	var h := hour_f()
	return "Day %d, %02d:%02d" % [day(), int(h), int((h - int(h)) * 60.0)]


## 0.0 in full daylight, 1.0 in deep night, smooth through dawn and dusk.
func darkness() -> float:
	return darkness_at(hour_f())


func darkness_at(h: float) -> float:
	var dawn: Array = Content.cfg("time.dawn", [5, 7])
	var dusk: Array = Content.cfg("time.dusk", [18, 20])
	var d0 := float(dawn[0])
	var d1 := float(dawn[1])
	var k0 := float(dusk[0])
	var k1 := float(dusk[1])
	if h < d0 or h >= k1:
		return 1.0
	if h < d1:
		return 1.0 - smoothstep(d0, d1, h)
	if h < k0:
		return 0.0
	return smoothstep(k0, k1, h)


func phase() -> String:
	var dawn: Array = Content.cfg("time.dawn", [5, 7])
	var dusk: Array = Content.cfg("time.dusk", [18, 20])
	var h := hour_f()
	if h >= float(dawn[0]) and h < float(dawn[1]):
		return "dawn"
	if h >= float(dawn[1]) and h < float(dusk[0]):
		return "day"
	if h >= float(dusk[0]) and h < float(dusk[1]):
		return "dusk"
	return "night"


func is_night() -> bool:
	return darkness() > 0.5
