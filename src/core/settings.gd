class_name Settings
extends RefCounted
## Player preferences (not game state): sound, display, UI scale, gameplay. Stored in
## user://settings.cfg, separate from saves, so they survive new games. `apply()` pushes them
## into Sfx, the engine and the window; main.gd calls load_and_apply() at start, SettingsPanel
## calls set_value() whenever something changes.

const PATH := "user://settings.cfg"
const DEFAULTS := {
	"sfx_volume": 1.0,        ## 0..1, multiplies sound effects
	"ambience_volume": 1.0,   ## 0..1, multiplies the day/night ambience
	"muted": false,
	"window_mode": "windowed",  ## windowed | maximised | borderless | fullscreen (see WINDOW_MODES)
	"vsync": true,
	"max_fps": 0,             ## frame cap; 0 = none
	"ui_scale": 0.0,          ## UI size multiplier; 0 = auto (by screen height, see auto_ui_scale)
	"show_hints": true,       ## the key-hint line along the bottom of the screen
	"zoom": 0.0,              ## camera zoom picked with the mouse wheel (0 = config "camera.zoom")
	"autosave": true,         ## save on arriving in a town
	"pause_on_focus_loss": true,  ## open the pause menu when the window loses focus
}
const WINDOW_MODES := {
	"windowed": DisplayServer.WINDOW_MODE_WINDOWED,
	"maximised": DisplayServer.WINDOW_MODE_MAXIMIZED,
	"borderless": DisplayServer.WINDOW_MODE_FULLSCREEN,
	"fullscreen": DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN,
}
const UI_SCALES := [1.0, 1.25, 1.5, 2.0]
const FPS_CAPS := [30, 60, 120, 144, 0]
## The UI is laid out for this many pixels at scale 1 (project.godot's viewport size).
const DESIGN_SIZE := Vector2i(1280, 720)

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
		# Before window modes there was one "fullscreen" tick box (borderless).
		if not cf.has_section_key("settings", "window_mode") and bool(cf.get_value("settings", "fullscreen", false)):
			values["window_mode"] = "borderless"
	_applied_mode = ""
	apply()


static func save() -> void:
	var cf := ConfigFile.new()
	for k in values:
		cf.set_value("settings", k, values[k])
	cf.save(PATH)


static var _applied_mode := ""  ## the window mode last pushed, so a manual maximise isn't undone


static func apply() -> void:
	Sfx.sfx_volume = clampf(float(get_value("sfx_volume")), 0.0, 1.0)
	Sfx.ambience_volume = clampf(float(get_value("ambience_volume")), 0.0, 1.0)
	Sfx.muted = bool(get_value("muted"))
	Engine.max_fps = maxi(0, int(get_value("max_fps")))
	var tree := Engine.get_main_loop() as SceneTree
	if tree:
		var sc := ui_scale()
		tree.root.content_scale_factor = sc
		tree.root.min_size = Vector2i((Vector2(DESIGN_SIZE) * sc).min(Vector2(DisplayServer.screen_get_usable_rect().size)))
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if bool(get_value("vsync")) else DisplayServer.VSYNC_DISABLED)
	var mode := str(get_value("window_mode"))
	if mode != _applied_mode and WINDOW_MODES.has(mode):
		_applied_mode = mode
		DisplayServer.window_set_mode(WINDOW_MODES[mode])


## The UI scale in use: the chosen one if it fits the screen, else auto.
static func ui_scale() -> float:
	var v := float(get_value("ui_scale"))
	if v > 0.0 and fits(v):
		return v
	return auto_ui_scale()


## Auto: 1, or 2 on a screen at least twice the design size (4K). Whole numbers only: the pixel
## font goes soft at 1.25x and 1.5x. By screen, so maximising doesn't change it.
static func auto_ui_scale() -> float:
	return 2.0 if fits(2.0) and DisplayServer.screen_get_size().y >= DESIGN_SIZE.y * 3 else 1.0


## True if the UI at scale `s` fits on this screen.
static func fits(s: float) -> bool:
	if DisplayServer.get_name() == "headless":
		return s <= 1.0
	var scr := DisplayServer.screen_get_usable_rect().size  # less the taskbar
	return scr.x >= int(DESIGN_SIZE.x * s) and scr.y >= int(DESIGN_SIZE.y * s)
