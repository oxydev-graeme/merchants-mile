class_name Lights
extends RefCounted
## Helpers for 2D point lights (lantern, town lamps). Night darkness comes from DayNight.

static var _tex: Texture2D


static func radial_texture() -> Texture2D:
	if _tex:
		return _tex
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.5, Color(1, 1, 1, 0.55))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 256
	gt.height = 256
	_tex = gt
	return gt


static func make(radius_px: float, color: Color) -> PointLight2D:
	var l := PointLight2D.new()
	l.texture = radial_texture()
	l.texture_scale = radius_px * 2.0 / 256.0
	l.color = color
	l.energy = 0.0
	return l
