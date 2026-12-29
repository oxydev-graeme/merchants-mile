class_name TitleScreen
extends Control
## A native-pixel valley with overscan for integer scaling and ultrawide framing.

const SCENE_MAIN := "res://scenes/main.tscn"
const STAGE_SIZE := Vector2(1040, 490)
const ART_ORIGIN := Vector2(-200, -65)
const FRAME_CENTER := Vector2(320, 192)
const LOGO := preload("res://art/title/logo.png")
const MOTION := preload("res://art/title/caravan.png")
const TRACK := [
	Vector2(-220, 399), Vector2(-135, 367), Vector2(-43, 333), Vector2(54, 314),
	Vector2(146, 303), Vector2(214, 297), Vector2(285, 290), Vector2(366, 284),
	Vector2(447, 280), Vector2(521, 283), Vector2(595, 279), Vector2(671, 267),
	Vector2(750, 268), Vector2(863, 293),
]
const CHIMNEYS := [
	Vector2(471, 135), Vector2(541, 122), Vector2(594, 139),
	Vector2(478, 146), Vector2(528, 137), Vector2(555, 169), Vector2(352, 327),
]
const WATER := [
	Vector2(246, 227), Vector2(254, 246), Vector2(243, 264),
	Vector2(227, 319), Vector2(251, 339), Vector2(270, 353),
]
const FOLIAGE := [
	Vector2(-17, 257), Vector2(609, 267), Vector2(662, 286), Vector2(374, 227),
]
const BUTTERFLIES := [Vector2(102, 339), Vector2(475, 318), Vector2(358, 349)]
const BIRD_HEIGHTS := [86.0, 113.0, 129.0]
const MOTION_ROWS := 14

const BLUR := """
shader_type canvas_item;
uniform bool sway = false;
uniform float breeze = 0.0;
varying vec4 tint;
void vertex() {
	tint = COLOR;
}
void fragment() {
	vec2 p = UV;
	if (sway) {
		float canopy = 1.0 - smoothstep(0.70, 0.88, p.y);
		p.x += round(sin(breeze + p.x * 9.0 + p.y * 4.0) * canopy * 2.0)
			* TEXTURE_PIXEL_SIZE.x;
	}
	vec2 dx = vec2(TEXTURE_PIXEL_SIZE.x, 0.0);
	vec2 dy = vec2(0.0, TEXTURE_PIXEL_SIZE.y);
	vec4 c = texture(TEXTURE, p);
	vec4 a = texture(TEXTURE, p + dx);
	vec4 b = texture(TEXTURE, p - dx);
	vec4 d = texture(TEXTURE, p + dy);
	vec4 e = texture(TEXTURE, p - dy);
	float alpha = c.a * 0.68 + (a.a + b.a + d.a + e.a) * 0.08;
	vec3 rgb = c.rgb * c.a * 0.68
		+ (a.rgb*a.a + b.rgb*b.a + d.rgb*d.a + e.rgb*e.a) * 0.08;
	COLOR = tint * vec4(rgb / max(alpha, 0.001), alpha);
}
"""
const STARS := """
shader_type canvas_item;
uniform float elapsed = 0.0;
uniform float night = 0.0;
void fragment() {
	vec2 patch = floor(UV * vec2(127.0, 89.0));
	float phase = fract(sin(dot(patch, vec2(88.1, 73.7))) * 43758.5);
	float twinkle = pow(0.5 + 0.5 * sin(elapsed * (1.1 + phase) + phase * 55.0), 3.0);
	float altitude = 1.0 - smoothstep(0.17, 0.43, UV.y);
	COLOR.a *= altitude * (0.37 + 0.39 * night + twinkle * 0.34);
}
"""
const ADDITIVE := """
shader_type canvas_item;
render_mode blend_add, unshaded;
"""
const FIRE_GLOW := """
shader_type canvas_item;
render_mode blend_add, unshaded;
uniform float strength = 0.7;
void fragment() {
	float light = pow(max(1.0 - length((UV - 0.5) * 2.0), 0.0), 2.5);
	COLOR = vec4(0.83, 0.49, 0.20, light * strength);
}
"""
const VIGNETTE := """
shader_type canvas_item;
render_mode unshaded;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float edge = smoothstep(0.42, 1.43, length(p * vec2(0.92, 1.0)));
	COLOR = vec4(0.08, 0.08, 0.14, edge * 0.34);
}
"""
const GOLD_GLINT := """
shader_type canvas_item;
uniform float sweep = -0.2;
void fragment() {
	vec3 gold = COLOR.rgb;
	float edge = abs(UV.x + 0.23 * UV.y - sweep);
	float beam = 1.0 - smoothstep(0.008, 0.080, edge);
	float metal = smoothstep(0.57, 0.92, gold.r) * smoothstep(0.40, 0.68, gold.g);
	COLOR.rgb = mix(gold, vec3(1.0, 0.95, 0.78), beam * metal * 0.62);
}
"""

var _elapsed: float = 0.0
var _art_viewport: SubViewport
var _backdrop: TextureRect
var _stage: Node2D
var _sky: Sprite2D
var _clouds: Sprite2D
var _far: Sprite2D
var _land: Sprite2D
var _bridge_front: Sprite2D
var _grove: Sprite2D
var _near: Sprite2D
var _canopy: Sprite2D
var _windows: Sprite2D
var _glows: Sprite2D
var _star_material: ShaderMaterial
var _canopy_material: ShaderMaterial
var _fire_material: ShaderMaterial
var _logo_material: ShaderMaterial
var _player: Sprite2D
var _wagon: Sprite2D
var _pedlar: Sprite2D
var _mule: Sprite2D
var _cart: Sprite2D
var _cart_trader: Sprite2D
var _fire: Sprite2D
var _birds: Array[Sprite2D] = []
var _smoke: Array[Sprite2D] = []
var _leaves: Array[Sprite2D] = []
var _butterflies: Array[Sprite2D] = []
var _water: Array[Sprite2D] = []
var _fireflies: Array[ColorRect] = []
var _logo: TextureRect
var _menu_center: CenterContainer
var _menu_panel: PanelContainer
var _menu_content: VBoxContainer
var _tagline: Label
var _menu_spacer: Control
var _new_button: Button
var _modal_root: Control
var _world_seed := 0
var _first_button: Button
var _version: Label
const Updates := preload("res://src/core/release_update.gd")
var _release := {}
var _busy := false
var _installing := false
var _updates: Button
var _update_body: VBoxContainer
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
		get_tree().change_scene_to_file.call_deferred(SCENE_MAIN)
		return
	_build_background()
	_build_menu()
	resized.connect(_layout)
	if not shot_path.is_empty():
		# Reparent after the engine finishes adding the current scene.
		_prepare_capture_viewport.call_deferred(_capture_size(requested_size, shot_path))
	_layout()
	_first_button.grab_focus.call_deferred()
	if not shot_path.is_empty():
		if args.has("--open=chronicles"):
			_open_chronicles.call_deferred()
		elif args.has("--open=seed"):
			_new_world.call_deferred()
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


func _capture_size(window: Vector2i, path: String) -> Vector2i:
	var args: PackedStringArray = OS.get_cmdline_args()
	var resolution: int = args.find("--resolution")
	if resolution >= 0 and resolution + 1 < args.size():
		var explicit: Vector2i = _parse_resolution(args[resolution + 1])
		if explicit != Vector2i.ZERO:
			return explicit
	var parts: PackedStringArray = path.get_file().get_basename().split("_")
	var suffix: String = parts[-1]
	var named: Vector2i = _parse_resolution(suffix)
	if named != Vector2i.ZERO:
		return named
	# Preserve the short title_1440 naming convention when the desktop caps the height.
	if suffix.is_valid_int() and roundi(int(suffix) * 16.0 / 9.0) == window.x:
		window.y = int(suffix)
	return window


func _parse_resolution(text: String) -> Vector2i:
	var parts: PackedStringArray = text.split("x")
	if parts.size() == 2 and parts[0].is_valid_int() and parts[1].is_valid_int():
		var result := Vector2i(int(parts[0]), int(parts[1]))
		if result.x > 0 and result.y > 0:
			return result
	return Vector2i.ZERO


func _layer(texture: Texture2D, material: ShaderMaterial = null, bounds := Rect2()) -> Sprite2D:
	var layer := Sprite2D.new()
	layer.texture = texture
	layer.centered = false
	layer.position = ART_ORIGIN
	layer.material = material
	if bounds.has_area():
		layer.region_enabled = true
		layer.region_rect = bounds
		layer.position += bounds.position
	_stage.add_child(layer)
	return layer


func _cel(row: int) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = MOTION
	sprite.hframes = 12
	sprite.vframes = MOTION_ROWS
	sprite.frame_coords = Vector2i(0, row)
	# Center the cell on its foot anchor rather than its texture center.
	sprite.offset.y = -18
	_stage.add_child(sprite)
	return sprite


func _build_background() -> void:
	# Composite and shade the world once per native pixel. The interface is
	# drawn directly into the window, independently of the panorama scale.
	_art_viewport = SubViewport.new()
	_art_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_art_viewport)
	_backdrop = TextureRect.new()
	_backdrop.texture = _art_viewport.get_texture()
	_backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_backdrop.stretch_mode = TextureRect.STRETCH_SCALE
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_backdrop)
	_stage = Node2D.new()
	_stage.name = "Panorama"
	_stage.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_art_viewport.add_child(_stage)

	_sky = _layer(preload("res://art/title/sky.png"))
	_star_material = _make_shader(STARS)
	_layer(preload("res://art/title/stars.png"), _star_material)
	_clouds = _layer(preload("res://art/title/clouds.png"))
	for i: int in range(6):
		_birds.append(_cel(5 + i / 2))
	_far = _layer(preload("res://art/title/far.png"), _make_shader(BLUR), Rect2(0, 154, 1040, 160))
	_land = _layer(preload("res://art/title/mid.png"))
	_grove = _layer(preload("res://art/hd/woodland/grove.png"))
	for i: int in range(WATER.size()):
		_water.append(_cel(11))
	_near = _layer(preload("res://art/hd/woodland/bank.png"))
	_windows = _layer(preload("res://art/title/lights.png"))
	_glows = _layer(preload("res://art/title/glow.png"), _make_shader(ADDITIVE))

	_fire_material = _make_shader(FIRE_GLOW)
	var firelight := ColorRect.new()
	firelight.position = Vector2(310, 307)
	firelight.size = Vector2(84, 48)
	firelight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	firelight.material = _fire_material
	_stage.add_child(firelight)
	_fire = _cel(12)
	_fire.position = Vector2(352, 345)
	for i: int in range(CHIMNEYS.size() * 3):
		_smoke.append(_cel(9))
	for i: int in range(BUTTERFLIES.size()):
		_butterflies.append(_cel(10))
	_mule = _cel(3)
	_pedlar = _cel(2)
	_cart = _cel(4)
	_cart_trader = _cel(13)
	_wagon = _cel(1)
	_player = _cel(0)
	_bridge_front = _layer(preload("res://art/title/bridge_front.png"))
	_bridge_front.position = Vector2(182, 289)

	_canopy_material = _make_shader(BLUR)
	_canopy_material.set_shader_parameter("sway", true)
	_canopy = _layer(preload("res://art/hd/woodland/frame.png"), _canopy_material)
	for i: int in range(FOLIAGE.size() * 3):
		_leaves.append(_cel(8))
	for i: int in range(23):
		var fly := ColorRect.new()
		fly.color = Color("#f0cd75")
		fly.size = Vector2.ONE
		fly.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stage.add_child(fly)
		_fireflies.append(fly)
	var vignette := ColorRect.new()
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.material = _make_shader(VIGNETTE)
	add_child(vignette)


func _build_menu() -> void:
	_logo = TextureRect.new()
	_logo.texture = LOGO
	_logo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_SCALE
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo_material = _make_shader(GOLD_GLINT)
	_logo.material = _logo_material
	add_child(_logo)
	_menu_center = CenterContainer.new()
	_menu_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_menu_center)
	_menu_panel = UiKit.panel(0.94)
	var panel_style := _menu_panel.get_theme_stylebox("panel") as StyleBoxFlat
	panel_style.bg_color = Color("#151c27ed")
	panel_style.border_color = Color("#bc9159")
	panel_style.border_width_top = 2
	panel_style.border_width_bottom = 1
	panel_style.border_width_left = 1
	panel_style.border_width_right = 1
	panel_style.shadow_color = Color("#18162080")
	panel_style.shadow_offset = Vector2(3, 4)
	panel_style.shadow_size = 3
	_menu_center.add_child(_menu_panel)
	var content := VBoxContainer.new()
	_menu_content = content
	_menu_panel.add_child(content)
	_tagline = UiKit.label("Every road has its price.", UiKit.BODY, Color("#e6c991"))
	_tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_tagline)
	_menu_spacer = Control.new()
	content.add_child(_menu_spacer)
	if SaveSystem.has_any_save():
		_first_button = _add_button(content, "Continue", _continue_game)
	_new_button = _add_button(content, "New world", _new_world)
	if _first_button == null:
		_first_button = _new_button
	else:
		_add_button(content, "Load game", _open_slots.bind("load"))
	if not Legacies.chronicles().is_empty():
		_add_button(content, "Chronicles", _open_chronicles)
	_add_button(content, "Settings", _open_settings)
	_add_button(content, "Quit", _quit)
	_version = UiKit.label("v" + str(ProjectSettings.get_setting("application/config/version")), UiKit.BODY, UiKit.MUTED)
	_version.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_version)
	if OS.has_feature("template") and (OS.get_name() in ["Windows","Linux"]) and DisplayServer.get_name() != "headless" and not OS.has_feature("editor"):
		_setup_updates()


func _setup_updates() -> void:
	_updates = UiKit.button("Updates", _open_updates, UiKit.BODY)
	add_child(_updates)
	_updates.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_updates.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_updates.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_button_style(_updates, &"normal", Color("202b35ec"), Color("967649"))
	_button_style(_updates, &"hover", Color("384457"), UiKit.GOLD)
	_updates.hide()
	var refresh := Timer.new()
	refresh.wait_time = 1800
	refresh.timeout.connect(_check_release)
	add_child(refresh)
	refresh.start()
	_check_release.call_deferred()


func _add_button(parent: VBoxContainer, caption: String, action: Callable) -> Button:
	var button: Button = UiKit.button(caption, action, UiKit.TITLE)
	_button_style(button, &"normal", Color("#202b35ec"), Color("#44525a"))
	_button_style(button, &"hover", Color("#493b32f0"), Color("#a08a67"))
	_button_style(button, &"pressed", Color("#463749"), Color("#d49a48"))
	_button_style(button, &"focus", Color("#ffc56919"), Color("#f8cb80"))
	button.focus_mode = Control.FOCUS_ALL
	parent.add_child(button)
	return button



func _button_style(button: Button, state: StringName, fill: Color, border: Color) -> void:
	var style := button.get_theme_stylebox(state).duplicate() as StyleBoxFlat
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	button.add_theme_stylebox_override(state, style)


func _layout() -> void:
	if _stage == null:
		return
	var view: Vector2 = get_viewport_rect().size
	# Preserve the bridge, caravan and camp at intermediate window heights.
	var scene_scale := maxi(1, roundi(view.y / 360.0))
	if view.y / scene_scale < 350 and scene_scale > 1 and view.y / (scene_scale - 1) <= 460:
		scene_scale -= 1
	var fit := maxf(view.x / STAGE_SIZE.x, view.y / 460.0)
	var magnification := maxf(fit, minf(scene_scale, view.y / 350.0))
	var native_view: Vector2 = (view / magnification).ceil().max(Vector2(2, 2))
	_art_viewport.size = Vector2i(native_view)
	_stage.position = (native_view * 0.5 - FRAME_CENTER).round()
	_backdrop.size = (native_view * magnification).ceil()
	_backdrop.position = ((view - _backdrop.size) * 0.5).round()
	var logo_scale := clampi(mini(floori(view.x * 0.53 / LOGO.get_width()), roundi(view.y / 560.0)), 1, 4)
	_logo.size = LOGO.get_size() * logo_scale
	_layout_menu(view, clampi(roundi(view.y / 360.0), 1, 6))
	_update_logo(view)


func _layout_menu(view: Vector2, scene_scale: int) -> void:
	var button_font: int = UiKit.FONT_PX * maxi(2, roundi(scene_scale * 0.75))
	if view.y < 400:
		button_font = UiKit.FONT_PX
	var small_font: int = UiKit.FONT_PX * maxi(1, roundi(scene_scale * 0.42))
	var spacing: int = maxi(4, roundi(scene_scale * 5.0 / 3.0))
	var panel_style := _menu_panel.get_theme_stylebox("panel") as StyleBoxFlat
	panel_style.set_content_margin_all(4 * scene_scale)
	_menu_content.add_theme_constant_override("separation", spacing)
	_menu_spacer.custom_minimum_size.y = spacing
	_tagline.add_theme_font_size_override("font_size", small_font)
	_version.add_theme_font_size_override("font_size", small_font)
	for child: Node in _menu_content.get_children():
		if child is Button:
			child.add_theme_font_size_override("font_size", button_font)
			child.custom_minimum_size.y = 14 * scene_scale

	var menu_width: float = minf(view.x - 32.0, maxf(220.0, 103.0 * scene_scale))
	_menu_panel.custom_minimum_size.x = menu_width
	_menu_center.size = _menu_panel.get_combined_minimum_size()
	var menu_center: Vector2 = Vector2(maxf(menu_width * 0.5 + 20.0, view.x * 0.174),
		maxf(view.y * 0.514, _logo.size.y + view.y * 0.05 + _menu_center.size.y * 0.5))
	_menu_center.position = (menu_center - _menu_center.size * 0.5).round().clamp(
		Vector2(8, 8), (view - _menu_center.size - Vector2(8, 28)).max(Vector2(8, 8)))
	_version.position = Vector2(6 * scene_scale, view.y - 5 * scene_scale
		- _version.get_combined_minimum_size().y)


func _open_updates() -> void:
	if _modal_root:
		return
	var parts := UiKit.modal(Vector2(480,0))
	_modal_root = parts[0]
	add_child(_modal_root)
	_update_body = parts[1]
	if _release.has("tag"):
		_download_release()
	else:
		_refresh_updates()


func _refresh_updates() -> void:
	if not is_instance_valid(_update_body) or not _modal_root:
		return
	for child in _update_body.get_children():
		_update_body.remove_child(child)
		child.queue_free()
	_update_body.add_child(UiKit.label("Game updates", UiKit.TITLE, UiKit.GOLD))
	var message := str(_release.get("message","Checking GitHub..."))
	if _installing:
		message = "Downloading and verifying the release. Please leave the game open."
	var label := UiKit.label(message,UiKit.BODY)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 390
	_update_body.add_child(label)
	if not _busy:
		if _release.has("tag"):
			_update_body.add_child(UiKit.button("Install " + _release.tag + " and restart", _download_release))
		else:
			_update_body.add_child(UiKit.button("Check again", _check_release))
	if not _installing:
		var back := UiKit.button("Back", _close_settings)
		_update_body.add_child(back)
		back.grab_focus.call_deferred()


func _check_release() -> void:
	if _busy or (_modal_root and not _update_body):
		return
	_updates.disabled = true
	_release = {}
	var current := str(ProjectSettings.get_setting("application/config/version"))
	await _run_update_job(Updates.check.bind(self,current))


func _download_release() -> void:
	if _busy:
		return
	var exe := OS.get_executable_path()
	if exe.get_file() != ("MerchantsMile.exe" if OS.get_name()=="Windows" else "MerchantsMile.x86_64"):
		_release = {"message":"Restore the original game filename to install updates."}
		_refresh_updates()
		return
	_installing = true
	await _run_update_job(Updates.prepare.bind(self,_release,exe))


func _restart_updated_game(path: String) -> int:
	return OS.create_process(path,[])


func _run_update_job(job: Callable) -> void:
	_busy = true
	_refresh_updates()
	_release = await job.call()
	if _release.has("ready"):
		var error := Updates.install(OS.get_executable_path(),_release.ready,_restart_updated_game)
		if error.is_empty():
			get_tree().quit()
			return
		_release = {"message":error}
	_installing = false
	_busy = false
	_updates.disabled = false
	_updates.text = "Update to " + _release.tag if _release.has("tag") else "Updates"
	_updates.tooltip_text = "Download, verify and restart the game" if _release.has("tag") else "Check GitHub releases"
	_updates.reset_size()
	_updates.position = size - _updates.size - Vector2(18,16)
	_updates.add_theme_color_override("font_color", UiKit.GOLD if _release.has("tag") else UiKit.MUTED)
	_updates.show()
	_refresh_updates()


func _process(delta: float) -> void:
	_elapsed += delta
	if get_tree().root.content_scale_factor != 1.0:
		get_tree().root.content_scale_factor = 1.0
	if _stage == null:
		return
	_update_light()
	_update_road()
	_update_ambience()
	_update_logo(get_viewport_rect().size)


func _update_logo(view: Vector2) -> void:
	var opening: float = smoothstep(0.0, 0.8, _elapsed)
	var bob: float = sin(_elapsed * 1.2) * 1.5
	_logo.position = Vector2(roundf((view.x - _logo.size.x) * 0.5),
		roundf(view.y * 0.036 - 9.0 * (1.0 - opening) + bob))
	_logo.modulate.a = opening
	var sweep: float = fposmod(_elapsed + 1.2, 6.8) / 1.9 - 0.24
	_logo_material.set_shader_parameter("sweep", sweep)


func _update_light() -> void:
	var night: float = 0.5 - 0.5 * cos(TAU * fposmod(_elapsed + 5.0, 60.0) / 60.0)
	var land: Color = Color("#fff3f0").lerp(Color("#a0afd8"), night)
	var sky: Color = Color.WHITE.lerp(Color("#9db0e6"), night)
	_sky.modulate = sky
	_clouds.modulate = sky
	_far.modulate = sky
	_land.modulate = land
	_grove.modulate = land
	_bridge_front.modulate = land
	_near.modulate = land
	_canopy.modulate = land * Color("#c3c7cc")
	_player.modulate = land
	_wagon.modulate = land
	_pedlar.modulate = land
	_mule.modulate = land
	_cart.modulate = land
	_cart_trader.modulate = land
	_windows.modulate.a = 0.67 + night * 0.33
	_glows.modulate.a = 0.52 + night * 0.48
	_star_material.set_shader_parameter("elapsed", _elapsed)
	_star_material.set_shader_parameter("night", night)
	_canopy_material.set_shader_parameter("breeze", _elapsed * 0.68)
	_clouds.position.x = ART_ORIGIN.x + roundf(sin(_elapsed * 0.047) * 25.0)
	_far.position.x = ART_ORIGIN.x + roundf(sin(_elapsed * 0.045) * 9.0)
	var flicker: float = sin(_elapsed * 9.3) * 0.08 + sin(_elapsed * 19.1) * 0.043
	_fire_material.set_shader_parameter("strength", 0.58 + night * 0.26 + flicker)
	_fire.frame_coords.x = int(_elapsed * 7.8) % 4


func _road_y(x: float) -> float:
	for i: int in range(1, TRACK.size()):
		var a: Vector2 = TRACK[i - 1]
		var b: Vector2 = TRACK[i]
		if x <= b.x:
			return lerpf(a.y, b.y, inverse_lerp(a.x, b.x, x))
	var end: Vector2 = TRACK[-1]
	return end.y


func _walker(sprite: Sprite2D, x: float, lane: float, rate: float, count: int) -> void:
	sprite.position = Vector2(roundf(x), roundf(_road_y(x) + lane))
	sprite.frame_coords.x = int(_elapsed * rate) % count


func _update_road() -> void:
	var wagon_x: float = fposmod(369.0 + 9.1 * _elapsed + 270.0, 1200.0) - 270.0
	var pedlar_x: float = fposmod(581.0 - 11.6 * _elapsed + 270.0, 1200.0) - 270.0
	var cart_x: float = fposmod(-95.0 + 10.7 * _elapsed + 270.0, 1200.0) - 270.0
	_walker(_wagon, wagon_x, 7.0, 5.9, 6)
	_walker(_player, wagon_x - 37.0, 8.0, 7.5, 8)
	_walker(_mule, pedlar_x + 29.0, -6.0, 6.8, 6)
	_walker(_pedlar, pedlar_x, -5.0, 8.6, 8)
	_walker(_cart, cart_x, 4.0, 6.7, 4)
	_walker(_cart_trader, cart_x + 17.0, 5.0, 7.9, 8)


func _update_ambience() -> void:
	for i: int in range(_birds.size()):
		var flock: int = i / 2
		var flight: float = fposmod(_elapsed + 21.0 - flock * 11.0, 38.0)
		var speed: float = 36.0 + flock * 5.0
		var direction: float = -1.0 if flock == 1 else 1.0
		var x: float = (-233.0 if direction > 0.0 else 874.0) + direction * flight * speed
		var bird: Sprite2D = _birds[i]
		bird.visible = x > -255.0 and x < 880.0
		bird.flip_h = direction < 0.0
		bird.position = Vector2(x - (i % 2) * 18.0, float(BIRD_HEIGHTS[flock]) + (i % 2) * 6.0
			+ sin(flight * 1.1 + i * 0.5) * 3.0).round()
		bird.frame_coords.x = int(flight * (8.0 + flock * 0.7) + i * 2.0) % 12
	for i: int in range(_smoke.size()):
		var outlet: Vector2 = CHIMNEYS[i / 3]
		var age: float = fposmod(_elapsed / 4.8 + (i % 3) / 3.0 + i / 17.0, 1.0)
		var puff: Sprite2D = _smoke[i]
		puff.position = (outlet + Vector2(age * 28.0 + sin(age * 8.0 + i) * age * 4.0,
			-age * 31.0 + 4.0)).round()
		puff.frame_coords.x = mini(5, int(age * 6.0))
		puff.modulate.a = smoothstep(0.0, 0.16, age) * (1.0 - age) * 0.64
	for i: int in range(_water.size()):
		var glint: Sprite2D = _water[i]
		var time: float = fposmod(_elapsed + i * 0.81, 3.4)
		glint.visible = time < 1.15
		glint.position = WATER[i] + Vector2(roundf(time * 4.0), 1.0)
		glint.frame_coords.x = mini(5, int(time * 5.3))
		glint.modulate.a = 0.55
	for i: int in range(_leaves.size()):
		var leaf: Sprite2D = _leaves[i]
		var origin: Vector2 = FOLIAGE[i / 3]
		var fall: float = fposmod(_elapsed * 0.11 + i * 0.27, 1.0)
		leaf.position = (origin + Vector2(fall * 34.0 + sin(fall * 16.0 + i) * 8.0,
			fall * 73.0)).round()
		leaf.frame_coords.x = int(_elapsed * 3.0 + i) % 4
		leaf.modulate.a = sin(PI * fall) * 0.76
	for i: int in range(_butterflies.size()):
		var flutter: float = _elapsed * 0.83 + i * 2.3
		var butterfly: Sprite2D = _butterflies[i]
		butterfly.position = (BUTTERFLIES[i] + Vector2(sin(flutter) * 18.0,
			cos(flutter * 1.6) * 7.0)).round()
		butterfly.flip_h = cos(flutter) < 0.0
		butterfly.frame_coords.x = int(_elapsed * 11.0 + i) % 4
	for i: int in range(_fireflies.size()):
		var phase: float = _elapsed * 0.63 + i * 3.14
		var center_x: float = -98.0 + fposmod(i * 59.0, 884.0)
		var fly: ColorRect = _fireflies[i]
		fly.position = Vector2(center_x + sin(phase) * 12.0,
			314.0 + (i % 4) * 10.0 + cos(phase * 1.7) * 8.0).round()
		fly.modulate.a = pow(0.5 + 0.5 * sin(phase * 2.9), 3.0) * 0.9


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


var _know_road := false  ## the tick box: skip the guided opening (FirstMile)


## A new world goes into the first empty slot; with every slot full, pick one to replace.
func _new_world() -> void:
	_coin()
	var parts := UiKit.modal(Vector2(430, 0))
	_modal_root = parts[0]
	add_child(_modal_root)
	var body: VBoxContainer = parts[1]
	body.add_child(UiKit.label("New world", UiKit.TITLE, UiKit.GOLD))
	var field := LineEdit.new()
	field.placeholder_text = "World seed (blank for random)"
	field.max_length = 9
	body.add_child(field)
	var hint := UiKit.label("Use a number from 1 to 999999999.", 14, UiKit.MUTED)
	body.add_child(hint)
	var skip := CheckBox.new()
	skip.text = "I know the road (no loan and no guide)"
	skip.toggled.connect(func(on: bool): _know_road = on)
	_know_road = false
	body.add_child(skip)
	var start := UiKit.button("Start journey", _choose_seed.bind(field, hint))
	field.text_submitted.connect(func(_value): _choose_seed(field, hint))
	body.add_child(start)
	body.add_child(UiKit.button("Back", _close_settings))
	field.grab_focus.call_deferred()


func _choose_seed(field: LineEdit, hint: Label) -> void:
	var value := field.text.strip_edges()
	if value != "" and (not value.is_valid_int() or int(value) <= 0):
		hint.modulate = Color.SALMON
		field.grab_focus()
		return
	_world_seed = 0 if value == "" else int(value)
	_close_settings()
	var n: int = SaveSystem.free_slot()
	if n == 0:
		_open_slots("new")
		return
	_start_new(n)


func _start_new(n: int) -> void:
	SaveSystem.use_slot(n)
	SaveSystem.delete_slot(n)
	GameState.new_game(_world_seed)
	if _know_road:
		FirstMile.by_letter(int(Content.single("finch").letter_day))
	else:
		FirstMile.begin()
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


func _open_chronicles() -> void:
	var parts := UiKit.modal(Vector2(540, 0))
	_modal_root = parts[0]
	add_child(_modal_root)
	var body: VBoxContainer = parts[1]
	body.add_child(UiKit.label("Founders of the Free Coast", UiKit.TITLE, UiKit.GOLD))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 260
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var pages := VBoxContainer.new()
	pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(pages)
	for entry in Legacies.chronicles():
		var row := HBoxContainer.new()
		pages.add_child(row)
		for good in ["salt", "grain", "smoked_fish" if entry.yard == "smokehouse" else "grain", entry.export]:
			var icon := TextureRect.new()
			icon.texture = Visuals.item(good)
			if icon.texture == null:
				icon.texture = Visuals.icon(good)
			row.add_child(icon)
		row.add_child(UiKit.label("  Day %d to %d   /   World %d" % [entry.day, entry.finished, entry.seed], 14, UiKit.GOLD))
		var story := UiKit.label("%s of %s and %s of %s opened the %s. From %s to %s, the crossing now runs under the %s agreement. You retired with %d friends and %d independent traders." % [entry.seller, entry.port, entry.carter, entry.farm, entry.yard, entry.gate, entry.isle, entry.partner, entry.friends, entry.routes], 14)
		story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pages.add_child(story)
		pages.add_child(HSeparator.new())
	body.add_child(UiKit.button("Back", _close_settings))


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
	if _installing:
		return
	_update_body = null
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
