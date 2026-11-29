class_name DayNight
extends CanvasModulate
## Tints the world by time of day: day -> warm dusk -> dark blue night. Lights (torch, town
## lamps) cut through it. Colours are tunable here.

const DAY := Color(1, 1, 1)
const TWILIGHT := Color(0.86, 0.66, 0.6)
const NIGHT := Color(0.16, 0.19, 0.33)


func _process(_delta: float) -> void:
	var d := GameClock.darkness()
	color = DAY.lerp(TWILIGHT, d * 2.0) if d < 0.5 else TWILIGHT.lerp(NIGHT, (d - 0.5) * 2.0)
	var wd := float(Weather.now().dark)  # cloud: greyer and a little bluer
	color = color * Color(1.0 - wd, 1.0 - wd * 0.9, 1.0 - wd * 0.7)
