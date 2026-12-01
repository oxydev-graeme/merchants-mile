class_name TitleScreen
extends Control
## Native-pixel dusk panorama with independently drifting, tiled layers.

const SCENE_MAIN := "res://scenes/main.tscn"
const NATIVE := Vector2i(640, 360)
const BLUR := """
shader_type canvas_item;
render_mode unshaded;
void fragment() {
    vec4 center = texture(TEXTURE, UV);
    vec4 around = (texture(TEXTURE, UV + vec2(TEXTURE_PIXEL_SIZE.x, 0.0))
        + texture(TEXTURE, UV - vec2(TEXTURE_PIXEL_SIZE.x, 0.0))
        + texture(TEXTURE, UV + vec2(0.0, TEXTURE_PIXEL_SIZE.y))
        + texture(TEXTURE, UV - vec2(0.0, TEXTURE_PIXEL_SIZE.y))) * 0.25;
    COLOR = mix(center, around, 0.32);
}
"""
const VIGNETTE := """
shader_type canvas_item;
render_mode unshaded;
void fragment() {
    vec2 p = UV * 2.0 - 1.0;
    float edge = smoothstep(0.42, 1.32, length(p * vec2(0.86, 1.0)));
    COLOR = vec4(0.06, 0.055, 0.08, edge * 0.48);
}
"""

var _elapsed: float = 0.0
var _bg_scale: int = 2
var _rows: Dictionary = {}
var _caravans: Array[TextureRect] = []
var _caravan_atlas: AtlasTexture
var _logo: TextureRect
var _menu_center: CenterContainer
var _menu_panel: PanelContainer
var _new_button: Button
var _modal_root: Control
var _first_button: Button
var _version: Label
var _fireflies: Array[ColorRect] = []
var _shot_viewport: SubViewport


func _ready() -> void:
	var requested_size: Vector2i = DisplayServer.window_get_size()
	UiKit.install_theme()
	Settings.load_and_apply()
	# The panorama has its own integer pixel grid, independent of interface preferences.
	get_tree().root.content_scale_factor = 1.0
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var shot_path: String = ""
	for arg: String in args:
		if arg.begins_with("--title-shot="):
			shot_path = arg.trim_prefix("--title-shot=")
			break
	if not args.is_empty() and shot_path.is_empty():
		get_tree().change_scene_to_file(SCENE_MAIN)
		return
	clip_contents = true
	_build_background()
	_build_menu()
	resized.connect(_layout)
	if not shot_path.is_empty():
		# Reparent after the engine finishes adding the current scene.
		var capture_size: Vector2i = requested_size
		var filename_parts: PackedStringArray = shot_path.get_file().get_basename().split("_")
		var height_text: String = filename_parts[-1]
		if height_text.is_valid_int():
			var named_height: int = int(height_text)
			if roundi(float(named_height) * 16.0 / 9.0) == requested_size.x:
				capture_size.y = named_height
		_prepare_capture_viewport.call_deferred(capture_size)
	_layout()
	_first_button.grab_focus.call_deferred()
	if not shot_path.is_empty():
		_capture_after_delay(shot_path)


func _prepare_capture_viewport(requested_size: Vector2i) -> void:
	# A SubViewport can render 1440p even when the desktop is only 1080p tall.
	_shot_viewport = SubViewport.new()
	_shot_viewport.size = requested_size
	_shot_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_tree().root.add_child(_shot_viewport)
	reparent(_shot_viewport)
	_layout()


func _make_shader(code: String) -> ShaderMaterial:
	var shader: Shader = Shader.new()
	shader.code = code
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = shader
	return material


func _build_background() -> void:
	var blur: ShaderMaterial = _make_shader(BLUR)
	for name: String in ["sky", "far", "mid", "lights", "near"]:
		var row: Control = Control.new()
		row.name = name.capitalize()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(row)
		_rows[name] = row
		for i: int in range(8):
			var tile: TextureRect = TextureRect.new()
			tile.texture = load("res://art/title/%s.png" % name)
			tile.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tile.stretch_mode = TextureRect.STRETCH_SCALE
			tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if name == "far" or name == "near":
				tile.material = blur
			row.add_child(tile)
		if name == "mid":
			_caravan_atlas = AtlasTexture.new()
			_caravan_atlas.atlas = load("res://art/title/caravan.png")
			_caravan_atlas.region = Rect2(0, 0, 64, 32)
			for i: int in range(8):
				var caravan: TextureRect = TextureRect.new()
				caravan.texture = _caravan_atlas
				caravan.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				caravan.stretch_mode = TextureRect.STRETCH_SCALE
				caravan.mouse_filter = Control.MOUSE_FILTER_IGNORE
				row.add_child(caravan)
				_caravans.append(caravan)
	var vignette: ColorRect = ColorRect.new()
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.material = _make_shader(VIGNETTE)
	add_child(vignette)
	for i: int in range(11):
		var fly: ColorRect = ColorRect.new()
		fly.color = Color("#f0cd75")
		fly.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(fly)
		_fireflies.append(fly)


func _build_menu() -> void:
	_logo = TextureRect.new()
	_logo.texture = load("res://art/title/logo.png")
	_logo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_logo.stretch_mode = TextureRect.STRETCH_SCALE
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_logo)
	_menu_center = CenterContainer.new()
	_menu_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_menu_center)
	_menu_panel = UiKit.panel(0.91)
	_menu_panel.custom_minimum_size = Vector2(440, 0)
	_menu_center.add_child(_menu_panel)
	var content: VBoxContainer = VBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	_menu_panel.add_child(content)
	var tagline: Label = UiKit.label("Every road has its price.", UiKit.BODY, UiKit.GOLD)
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(tagline)
	var spacer: Control = Control.new()
	spacer.custom_minimum_size.y = 3
	content.add_child(spacer)
	if SaveSystem.has_any_save():
		_first_button = _add_button(content, "Continue", _continue_game)
	_new_button = _add_button(content, "New world", _new_world)
	if _first_button == null:
		_first_button = _new_button
	else:
		_add_button(content, "Load game", _open_slots.bind("load"))
	_add_button(content, "Settings", _open_settings)
	_add_button(content, "Quit", _quit)
	_version = UiKit.label("v0.11", UiKit.BODY, UiKit.MUTED)
	_version.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_version)


func _add_button(parent: VBoxContainer, caption: String, action: Callable) -> Button:
	var button: Button = UiKit.button(caption, action, 24)
	button.custom_minimum_size = Vector2(0, 45)
	button.focus_mode = Control.FOCUS_ALL
	parent.add_child(button)
	return button


func _layout() -> void:
	var view: Vector2 = get_viewport_rect().size
	_bg_scale = maxi(1, ceili(view.y / float(NATIVE.y)))
	_logo.size = Vector2(300, 75) * _bg_scale
	_logo.position = Vector2(roundf((view.x - _logo.size.x) * 0.5), roundf(view.y * 0.052))
	_version.position = Vector2(19, view.y - 29)
	_update_layers()


func _process(delta: float) -> void:
	_elapsed += delta
	if get_tree().root.content_scale_factor != 1.0:
		get_tree().root.content_scale_factor = 1.0
	_update_layers()


func _update_layers() -> void:
	var view: Vector2 = get_viewport_rect().size
	var tile_w: int = NATIVE.x * _bg_scale
	var tile_h: int = NATIVE.y * _bg_scale
	var top: int = roundi((view.y - tile_h) * 0.5)
	var speeds: Dictionary = {"sky": 0.0, "far": 0.8, "mid": 2.3, "lights": 2.3, "near": 4.6}
	for name: String in ["sky", "far", "mid", "lights", "near"]:
		if not _rows.has(name):
			return  # torn down already (a --shot or --new start skips the title)
		var row: Control = _rows[name]
		var offset: int = posmod(roundi(_elapsed * float(speeds[name]) * _bg_scale), tile_w)
		var tiles: Array[Node] = row.get_children()
		for i: int in range(8):
			var tile: TextureRect = tiles[i] as TextureRect
			tile.position = Vector2((i - 1) * tile_w - offset, top)
			tile.size = Vector2(tile_w, tile_h)
			tile.visible = tile.position.x < view.x and tile.position.x + tile_w > 0
			if name == "lights":
				tile.modulate.a = 0.78 + 0.22 * sin(_elapsed * 2.1 + float(i) * 1.7)
	for i: int in range(_caravans.size()):
		var world_x: float = fposmod(420.0 + _elapsed * 6.0, float(NATIVE.x))
		var road_y: float = 286.0 + 9.0 * sin(TAU * world_x / 640.0 + 0.9) + 3.0 * sin(2.0 * TAU * world_x / 640.0 + 0.477)
		var offset: int = posmod(roundi(_elapsed * 2.3 * _bg_scale), tile_w)
		var caravan: TextureRect = _caravans[i]
		caravan.position = Vector2((i - 1) * tile_w - offset + roundi(world_x * _bg_scale), top + roundi((road_y - 24.0) * _bg_scale))
		caravan.size = Vector2(64, 32) * _bg_scale
		caravan.visible = caravan.position.x < view.x and caravan.position.x + caravan.size.x > 0
	_caravan_atlas.region.position.x = 64.0 if int(_elapsed * 4.0) % 2 else 0.0
	# Fireflies float in front of the shallow-focus foreground.
	var s: float = float(_bg_scale)
	for i: int in range(11):
		var x: float = fposmod(47.0 + i * 73.0 + sin(_elapsed * 0.43 + i) * 13.0, 640.0) * s
		var y: float = (318.0 + sin(_elapsed * 0.8 + i * 1.9) * 12.0 + float(i % 3) * 4.0) * s
		x = fposmod(x + view.x * 0.22, view.x)
		var fly: ColorRect = _fireflies[i]
		fly.position = Vector2(roundf(x), roundf(y))
		fly.size = Vector2(s, s)
		fly.modulate.a = 0.65 + 0.3 * sin(_elapsed * 2.0 + i)


func _coin() -> void:
	Sfx.play("coin", -6.0)


## Continue the most recently saved game.
func _continue_game() -> void:
	_coin()
	_play_slot(SaveSystem.latest_slot())


func _play_slot(n: int) -> void:
	SaveSystem.use_slot(n)
	if not SaveSystem.load_game():
		return
	get_tree().change_scene_to_file(SCENE_MAIN)


## A new world goes into the first empty slot; with every slot full, pick one to replace.
func _new_world() -> void:
	_coin()
	var n: int = SaveSystem.free_slot()
	if n == 0:
		_open_slots("new")
		return
	_start_new(n)


func _start_new(n: int) -> void:
	SaveSystem.use_slot(n)
	SaveSystem.delete_slot(n)
	GameState.new_game(-1)
	get_tree().change_scene_to_file(SCENE_MAIN)


func _open_slots(mode: String) -> void:
	_coin()
	var parts: Array = UiKit.modal(Vector2(560, 0))
	_modal_root = parts[0] as Control
	add_child(_modal_root)
	var body: VBoxContainer = parts[1] as VBoxContainer
	body.add_child(UiKit.label("Load which game?" if mode == "load" else "Every slot is full. Replace which?", UiKit.TITLE))
	var panel: SaveSlotsPanel = SaveSlotsPanel.new(mode)
	panel.back.connect(_close_settings)
	panel.picked.connect(_play_slot if mode == "load" else _start_new)
	body.add_child(panel)


func _open_settings() -> void:
	_coin()
	var parts: Array = UiKit.modal(Vector2(520, 0))
	_modal_root = parts[0] as Control
	add_child(_modal_root)
	var body: VBoxContainer = parts[1] as VBoxContainer
	body.add_child(UiKit.label("Settings", UiKit.TITLE))
	var panel: SettingsPanel = SettingsPanel.new()
	panel.back.connect(_close_settings)
	body.add_child(panel)


func _close_settings() -> void:
	if _modal_root == null:
		return
	if _first_button != _new_button and not SaveSystem.has_any_save():
		get_tree().reload_current_scene()  # the last save was deleted: drop Continue and Load
		return
	_modal_root.queue_free()
	_modal_root = null
	_first_button.grab_focus.call_deferred()


func _quit() -> void:
	_coin()
	get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if _modal_root != null:
			_close_settings()
		else:
			_quit()
		get_viewport().set_input_as_handled()


func _capture_after_delay(path: String) -> void:
	await get_tree().create_timer(3.0).timeout
	var image: Image = get_viewport().get_texture().get_image()
	if image == null:
		push_error("Could not capture title viewport")
		get_tree().quit()
		return
	var error: Error = image.save_png(path)
	if error != OK:
		push_error("Could not write title capture: %s" % path)
	get_tree().quit()
