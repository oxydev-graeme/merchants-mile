shader_type canvas_item;
// Soft cloud shadows drifting over the land on fair days. World-space value noise, quantised to the
// HD pixel grid with a two-step dither edge so it reads as pixel art.
uniform vec2 offset = vec2(0.0);    // world px of drift so far (wind)
uniform float strength = 0.14;      // darkness at the shadow core (0 at night and in overcast)
uniform float scale = 0.0045;       // noise frequency per world px
uniform float cover = 0.6;         // higher = fewer clouds
uniform float hd = 0.6666667;
varying vec2 world_pos;

float hash(vec2 p) {  // sin-free hash: stable precision on every GPU at large world coords
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) {
	float v = 0.0; float a = 0.55;
	for (int i = 0; i < 4; i++) { v += a * noise(p); p *= 2.03; a *= 0.5; }
	return v;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 cellp = floor(world_pos / hd);
	vec2 p = (cellp * hd + offset) * scale;
	float n = fbm(p * vec2(1.0, 1.6));
	float a = 0.0;
	if (n > cover + 0.018) a = 1.0;
	else if (n > cover) a = mod(cellp.x + cellp.y, 2.0) < 1.0 ? 1.0 : 0.0;   // dithered rim
	COLOR = vec4(0.05, 0.07, 0.16, a * strength);
}
