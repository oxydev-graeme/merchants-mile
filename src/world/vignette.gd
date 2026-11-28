class_name Vignette
extends CanvasLayer
## A screen vignette over the whole game world (under the UI). Gentle by day; at night it
## closes in hard round the player, leaving a small pool of sight. Holding a torch, standing
## in a lamplit town or by a lit campfire pushes it back. Centred on the player's screen position (the camera lags a little behind them).
## Tuning: config.json "vignette" (day / night / night_torch: inner, outer, strength as
## fractions of the screen height).

const SHADER := """
shader_type canvas_item;
uniform vec2 center = vec2(0.5);
uniform float aspect = 1.7778;
uniform float inner = 0.5;
uniform float outer = 1.0;
uniform float strength = 0.3;
uniform vec4 tint : source_color = vec4(0.0, 0.0, 0.0, 1.0);

void fragment() {
	vec2 d = UV - center;
	d.x *= aspect;
	float r = length(d);
	float v = smoothstep(inner, outer, r);
	v = v * v * (3.0 - 2.0 * v);  // extra-soft shoulder
	// A touch of noise breaks up 8-bit banding in the dark gradient.
	float n = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
	COLOR = vec4(tint.rgb, clamp(v * strength + n / 255.0, 0.0, 1.0));
}
"""

const DAY_TINT := Color(0.05, 0.04, 0.03)
const NIGHT_TINT := Color(0.01, 0.015, 0.04)

var player: Player
var _rect: ColorRect
var _mat: ShaderMaterial
var _torch := 0.0  ## eased 0..1 so lighting/putting away a torch doesn't snap


func _ready() -> void:
	layer = 5  # above the world, below the UI (layer 10)
	_rect = ColorRect.new()
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SHADER
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_rect.material = _mat
	add_child(_rect)


func _cfg(phase: String) -> Vector3:
	var d: Dictionary = {"day": [0.42, 1.05, 0.38], "night": [0.06, 0.42, 0.97], "night_torch": [0.17, 0.62, 0.92]}
	var a: Array = Content.cfg("vignette." + phase, d[phase])
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


func _process(delta: float) -> void:
	var vp := get_viewport().get_visible_rect().size
	if vp.y <= 0.0:
		return
	var center := Vector2(0.5, 0.5)
	var held := false
	if player:
		var sp := player.get_global_transform_with_canvas().origin + Vector2(0, -8)
		center = sp / vp
		held = player.torch_held() or GameState.current_town_id != "" or not GameState.camp_at(player.global_position).is_empty()
	_torch = move_toward(_torch, 1.0 if held else 0.0, delta * 2.5)
	var dark := GameClock.darkness()
	var night := _cfg("night").lerp(_cfg("night_torch"), _torch)
	var v := _cfg("day").lerp(night, dark)
	_mat.set_shader_parameter("center", center)
	_mat.set_shader_parameter("aspect", vp.x / vp.y)
	_mat.set_shader_parameter("inner", v.x)
	_mat.set_shader_parameter("outer", v.y)
	_mat.set_shader_parameter("strength", v.z)
	_mat.set_shader_parameter("tint", DAY_TINT.lerp(NIGHT_TINT, dark))
