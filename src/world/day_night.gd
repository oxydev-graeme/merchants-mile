class_name DayNight
extends CanvasModulate
## Tints the world by time of day: day -> warm dusk -> dark blue night. Lights (torch, town
## lamps) cut through it. Colours are tunable here.

const DAY := Color(1, 1, 1)
const SUNSET := Color(0.98, 0.64, 0.46)
const DAWN := Color(0.87, 0.74, 0.81)
const NIGHT := Color(0.16, 0.19, 0.33)


func _process(_delta: float) -> void:
	var d := GameClock.darkness()
	var twilight := DAWN if GameClock.hour_f() < 12 else SUNSET
	color = DAY.lerp(twilight, smoothstep(0, 0.5, d)) if d < 0.5 else twilight.lerp(NIGHT, smoothstep(0.5, 1, d))
	var season := GameState.Almanac.season(GameClock.day())
	color *= Color(season.tint).lerp(Color.WHITE, d)
	var wd := float(Weather.now().dark)  # cloud: greyer and a little bluer
	color = color * Color(1.0 - wd, 1.0 - wd * 0.9, 1.0 - wd * 0.7)
