class_name HdTexture
extends Texture2D
## Wraps an HD texture (drawn at Visuals.density() art pixels per world pixel) so it reports and
## draws at its size in world units. Code that measures sprites (town layouts, offsets, sheets
## split by hframes, AtlasTexture regions) works in world px and never sees the difference.
## Sprite2D, AtlasTexture and TextureRect all draw through the overrides below.
## (ImageTexture.set_size_override can't do this: the renderer still reads regions in real px.)

var inner: Texture2D
var k := 1.0
var _w := 0
var _h := 0


static func wrap(tex: Texture2D, density: float) -> Texture2D:
	if tex == null or density == 1.0:
		return tex
	var t := HdTexture.new()
	t.inner = tex
	t.k = density
	t._w = roundi(tex.get_width() / density)
	t._h = roundi(tex.get_height() / density)
	return t


func _get_width() -> int:
	return _w


func _get_height() -> int:
	return _h


func _has_alpha() -> bool:
	return true


func _is_pixel_opaque(x: int, y: int) -> bool:
	return true


func _draw(to_canvas_item: RID, pos: Vector2, modulate: Color, transpose: bool) -> void:
	inner.draw_rect(to_canvas_item, Rect2(pos, Vector2(_w, _h)), false, modulate, transpose)


func _draw_rect(to_canvas_item: RID, rect: Rect2, tile: bool, modulate: Color, transpose: bool) -> void:
	inner.draw_rect(to_canvas_item, rect, tile, modulate, transpose)


func _draw_rect_region(to_canvas_item: RID, rect: Rect2, src_rect: Rect2, modulate: Color, transpose: bool, clip_uv: bool) -> void:
	inner.draw_rect_region(to_canvas_item, rect, Rect2(src_rect.position * k, src_rect.size * k), modulate, transpose, clip_uv)
