shader_type canvas_item;
// Sample the crown by whole texels. The shared sheet has adjacent, independent frames.
uniform int season = 0;
varying float variety;
uniform float wind = 0.4;
uniform float density = 1.5;
varying vec2 local;
varying vec4 tint;
varying float swing;
varying float half_width;
void vertex() {
	local = VERTEX;
	half_width = abs(VERTEX.x);
	tint = COLOR;
	vec2 origin = MODEL_MATRIX[3].xy;
	variety = fract(origin.x * 0.173 + origin.y * 0.317);
	float phase = dot(origin, vec2(0.057, 0.031));
	swing = wind * (1.15 * sin(TIME * 1.44 + phase) + 0.6 * sin(TIME * 0.83 + phase * 3.1));
}
void fragment() {
	float height = smoothstep(8.0, 39.0, -local.y);
	float shift = round(swing * height);
	vec2 uv = UV - vec2(shift * TEXTURE_PIXEL_SIZE.x, 0.0);
	vec4 c = texture(TEXTURE, uv);
	// Warm deciduous leaves only. The narrower fir frames keep their needles.
	if (c.g > c.r && c.g > c.b) {
		if (season == 2 && half_width > 14.0) {
			vec3 fall = mix(vec3(1.34, 0.52, 0.32), vec3(1.5, 1.13, 0.35), variety);
			c.rgb = mix(c.rgb, fall * c.g + vec3(0.02,0.0,0.055), smoothstep(0.17, 0.46, c.g));
		} else if (season == 3) {
			float frost = smoothstep(0.32, 0.58, c.g + 0.08 * variety);
			c.rgb = mix(c.rgb * vec3(0.87, 0.92, 1.1), vec3(0.63, 0.73, 0.80) + (c.g - 0.4) * 0.7, frost);
		} else if (season == 1) {
			c.rgb *= vec3(0.9, 0.96, 1.05);
		}
	}
	COLOR = abs(local.x - shift / density) >= half_width ? vec4(0.0) : c * tint;
}
