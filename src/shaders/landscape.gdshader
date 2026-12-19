shader_type canvas_item;
// Broad, world-anchored patches cross tile and chunk edges. Water and masonry retain their palette.
uniform int season = 0;
varying vec2 point;
void vertex() {
	point = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}
void fragment() {
	vec3 c = COLOR.rgb;
	float grass = smoothstep(0.01, 0.09, c.g - max(c.r, c.b));
	vec2 p = floor(point * 1.5) / 1.5;
	float field = sin(p.x * 0.037 + sin(p.y * 0.059)) + sin(p.y * 0.032 - p.x * 0.049)
		+ 0.55 * sin((p.x + p.y) * 0.122 + sin(p.x * 0.087));
	float tone = floor(field * 2.0 + 0.5) * 0.5;
	vec3 meadow = c + vec3(0.032, 0.021, -0.007) * tone;
	if (season == 1) meadow *= vec3(1.07, 1.0, 0.91);
	if (season == 2) meadow *= vec3(1.33, 0.97, 0.79);
	if (season == 3) {
		float frost = smoothstep(-1.8, 1.6, tone + c.g);
		meadow = mix(c * vec3(0.95, 0.98, 1.14), vec3(0.78,0.85,0.87) + (c.g - 0.4) * 0.4, 0.28 + frost * 0.53);
	}
	COLOR.rgb = mix(c, meadow, grass);
}
