class_name UiKit
extends RefCounted
## Shared UI building blocks so every window looks the same. Colours meet WCAG AA contrast
## against the panel background.
##
## Font: Ark Pixel 12px (OFL, fonts/OFL.txt). It's drawn on a 12px pixel grid, so it's only
## crisp at 12, 24, 36...; the FontFile is rasterised at 12 and scaled by whole numbers only,
## so ANY font size snaps: 12-17 -> 12px, 18-29 -> 24px, 30+ -> 36px. Use SMALL/BODY (12) and
## TITLE (24) and expect those. Swap the font by changing FONT_PATH and FONT_PX.
## main.gd calls `install_theme()`, which merges `theme()` into Godot's default theme, so every
## Control everywhere (including under CanvasLayers) picks it up.

const BG := Color("#161a22")
const BORDER := Color("#4a5468")
const TEXT := Color("#eceae4")
const MUTED := Color("#a9b0bd")
const GOOD := Color("#8fe08f")
const BAD := Color("#ff9a8a")
const GOLD := Color("#f2cc5b")
const SLOT := Color("#2a303c")
const ACCENT := Color("#e8b04a")

const FONT_PATH := "res://fonts/ark-pixel-12px-proportional-latin.ttf"
const FONT_PX := 12
const BODY := 12
const TITLE := 24

static var _font: Font
static var _theme: Theme


## The pixel font, set up to stay crisp (see the header). Falls back to Godot's font.
static func font() -> Font:
	if _font:
		return _font
	var f: FontFile = null
	if ResourceLoader.exists(FONT_PATH):
		f = load(FONT_PATH)
	if f == null:
		f = FontFile.new()
		if f.load_dynamic_font(FONT_PATH) != OK:
			_font = ThemeDB.fallback_font
			return _font
	f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY  # exact multiples leave no partial pixels
	f.hinting = TextServer.HINTING_NONE
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	f.fixed_size = FONT_PX
	f.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY
	_font = f
	return _font


## Make the pixel theme the game-wide default (call once, before building UI).
static func install_theme() -> void:
	var d := ThemeDB.get_default_theme()
	if d.has_meta("pixel_theme"):
		return
	d.merge_with(theme())
	d.default_font = font()
	d.default_font_size = BODY
	d.set_meta("pixel_theme", true)
	ThemeDB.fallback_font = font()
	ThemeDB.fallback_font_size = BODY


static func _box(bg: Color, border: Color, width: int = 2, margin: float = 6.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(0)  # square corners: rounded ones anti-alias and look un-pixel
	sb.set_content_margin_all(margin)
	sb.anti_aliasing = false
	return sb


## The game-wide theme: pixel font, square pixel-style buttons, tabs, sliders and checkboxes.
static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = BODY
	var btn_bg := Color("#262c38")
	t.set_stylebox("normal", "Button", _box(btn_bg, BORDER, 2, 6))
	t.set_stylebox("hover", "Button", _box(Color("#323a4a"), Color("#7d8aa3"), 2, 6))
	t.set_stylebox("pressed", "Button", _box(Color("#1b2029"), ACCENT, 2, 6))
	t.set_stylebox("disabled", "Button", _box(Color("#1d222b"), Color("#353c4a"), 2, 6))
	t.set_stylebox("focus", "Button", _box(Color(0, 0, 0, 0), ACCENT, 2, 6))
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", ACCENT)
	t.set_color("font_focus_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color("#7c8494"))
	t.set_color("font_color", "Label", TEXT)
	t.set_stylebox("panel", "PanelContainer", _box(Color(BG, 0.94), BORDER, 2, 12))
	# Tabs
	t.set_stylebox("tab_selected", "TabContainer", _box(Color("#2b3240"), ACCENT, 2, 6))
	t.set_stylebox("tab_unselected", "TabContainer", _box(Color("#1b2029"), BORDER, 2, 6))
	t.set_stylebox("tab_hovered", "TabContainer", _box(Color("#262c38"), Color("#7d8aa3"), 2, 6))
	t.set_stylebox("tab_focus", "TabContainer", _box(Color(0, 0, 0, 0), ACCENT, 2, 6))
	t.set_stylebox("panel", "TabContainer", _box(Color("#1b2029"), BORDER, 2, 8))
	t.set_color("font_selected_color", "TabContainer", Color.WHITE)
	t.set_color("font_unselected_color", "TabContainer", MUTED)
	t.set_color("font_hovered_color", "TabContainer", TEXT)
	# Sliders, checkboxes, scrollbars, tooltips
	var groove := _box(SLOT, BORDER, 2, 2)
	groove.content_margin_top = 4
	groove.content_margin_bottom = 4
	t.set_stylebox("slider", "HSlider", groove)
	t.set_stylebox("grabber_area", "HSlider", _box(Color("#7d6a3a"), Color(0, 0, 0, 0), 0, 4))
	t.set_stylebox("grabber_area_highlight", "HSlider", _box(Color("#9b8248"), Color(0, 0, 0, 0), 0, 4))
	t.set_icon("grabber", "HSlider", _square_icon(12, ACCENT))
	t.set_icon("grabber_highlight", "HSlider", _square_icon(12, Color.WHITE))
	t.set_stylebox("focus", "HSlider", _box(Color(0, 0, 0, 0), ACCENT, 2, 2))
	t.set_icon("checked", "CheckBox", _check_icon(true))
	t.set_icon("unchecked", "CheckBox", _check_icon(false))
	for st in ["normal", "hover", "pressed", "hover_pressed"]:
		t.set_stylebox(st, "CheckBox", _box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 4))
	t.set_stylebox("focus", "CheckBox", _box(Color(0, 0, 0, 0), ACCENT, 2, 4))
	t.set_color("font_color", "CheckBox", TEXT)
	t.set_color("font_hover_color", "CheckBox", Color.WHITE)
	t.set_color("font_pressed_color", "CheckBox", TEXT)
	t.set_color("font_focus_color", "CheckBox", Color.WHITE)
	t.set_stylebox("scroll", "VScrollBar", _box(Color("#1b2029"), Color(0, 0, 0, 0), 0, 2))
	t.set_stylebox("grabber", "VScrollBar", _box(BORDER, Color(0, 0, 0, 0), 0, 2))
	t.set_stylebox("grabber_highlight", "VScrollBar", _box(Color("#7d8aa3"), Color(0, 0, 0, 0), 0, 2))
	t.set_stylebox("grabber_pressed", "VScrollBar", _box(ACCENT, Color(0, 0, 0, 0), 0, 2))
	t.set_stylebox("panel", "TooltipPanel", _box(BG, BORDER, 2, 6))
	t.set_color("font_color", "TooltipLabel", TEXT)
	_theme = t
	return t


static func _square_icon(size: int, c: Color) -> Texture2D:
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	img.fill(c)
	var edge := c.darkened(0.5)
	for i in size:
		img.set_pixel(i, 0, edge)
		img.set_pixel(i, size - 1, edge)
		img.set_pixel(0, i, edge)
		img.set_pixel(size - 1, i, edge)
	return ImageTexture.create_from_image(img)


static func _check_icon(on: bool) -> Texture2D:
	var img := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(1, 15):
		for x in range(1, 15):
			var edge := x == 1 or y == 1 or x == 14 or y == 14
			img.set_pixel(x, y, BORDER if edge else SLOT)
	if on:
		for y in range(4, 12):
			for x in range(4, 12):
				img.set_pixel(x, y, ACCENT)
	return ImageTexture.create_from_image(img)


static func panel(alpha: float = 0.94) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _box(Color(BG, alpha), BORDER, 2, 12))
	return p


static func label(text: String, size: int = 15, color: Color = TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


## A label on a translucent dark strip, for text drawn straight over the world.
static func world_label(text: String, size: int = BODY, color: Color = TEXT) -> Label:
	var l := label(text, size, color)
	var sb := _box(Color(0.03, 0.04, 0.06, 0.62), Color(0, 0, 0, 0), 0, 0)
	sb.content_margin_left = 5
	sb.content_margin_right = 5
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	l.add_theme_stylebox_override("normal", sb)
	return l


static func button(text: String, on_press: Callable, size: int = 14) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.pressed.connect(on_press)
	return b


static func bar(color: Color, width: float = 170.0) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.custom_minimum_size = Vector2(width, 12)
	pb.show_percentage = false
	var fill := _box(color, Color(0, 0, 0, 0), 0, 0)
	var bg := _box(SLOT, Color(0, 0, 0, 0), 0, 0)
	pb.add_theme_stylebox_override("fill", fill)
	pb.add_theme_stylebox_override("background", bg)
	return pb


static func item(g: String, caption: String = "", pixels: int = 24) -> HBoxContainer:
	var row := HBoxContainer.new()
	var icon := TextureRect.new()
	icon.texture = Visuals.icon(g)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2.ONE * pixels
	icon.tooltip_text = str(Content.get_entry("goods", g).get("name", g))
	row.add_child(icon)
	if caption != "":
		row.add_child(label(caption, BODY))
	return row


static func clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()


## A full-screen modal: dimmed backdrop + centred panel. Returns [root, content VBox].
static func modal(min_size: Vector2) -> Array:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var p := panel()
	p.custom_minimum_size = min_size
	center.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	return [root, v]
