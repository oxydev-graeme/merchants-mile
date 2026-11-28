class_name Settings
extends RefCounted
## Player preferences (not game state): volumes, mute, fullscreen, key hints. Stored in
## user://settings.cfg, separate from saves, so they survive new games. `apply()` pushes them
## into Sfx and the window; main.gd calls load_and_apply() at start, the pause menu calls
## set_value() whenever something changes.

const PATH := "user://settings.cfg"
const DEFAULTS := {
	"sfx_volume": 1.0,        ## 0..1, multiplies sound effects
	"ambience_volume": 1.0,   ## 0..1, multiplies the day/night ambience
	"muted": false,
	"fullscreen": false,
	"show_hints": true,       ## the key-hint line along the bottom of the screen
}

static var values: Dictionary = DEFAULTS.duplicate()


static func get_value(key: String) -> Variant:
	return values.get(key, DEFAULTS.get(key))


static func set_value(key: String, v: Variant) -> void:
	values[key] = v
	apply()
	save()


static func load_and_apply() -> void:
	values = DEFAULTS.duplicate()
	var cf := ConfigFile.new()
	if cf.load(PATH) == OK:
		for k in DEFAULTS:
			values[k] = cf.get_value("settings", k, DEFAULTS[k])
	apply()


static func save() -> void:
	var cf := ConfigFile.new()
	for k in values:
		cf.set_value("settings", k, values[k])
	cf.save(PATH)


static func apply() -> void:
	Sfx.sfx_volume = clampf(float(get_value("sfx_volume")), 0.0, 1.0)
	Sfx.ambience_volume = clampf(float(get_value("ambience_volume")), 0.0, 1.0)
	Sfx.muted = bool(get_value("muted"))
	if DisplayServer.get_name() != "headless":
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if bool(get_value("fullscreen")) else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want and not (want == DisplayServer.WINDOW_MODE_WINDOWED and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MAXIMIZED):
			DisplayServer.window_set_mode(want)
