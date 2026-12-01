shader_type canvas_item;
// Trees and other tall props lean with the wind: the top shifts by whole HD pixels, the base
// stays put (a shear, so it reads as pixel art). Phase comes from the prop's world position.
uniform float wind = 0.4;      // Wind.strength(), set each frame
uniform float amount = 1.2;    // HD px of lean at the top per unit of wind
uniform float hd = 0.6666667;  // world px per HD px

void vertex() {
	vec2 origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	float h = clamp(-VERTEX.y / 40.0, 0.0, 1.0);
	float wave = sin(TIME * 1.3 + origin.x * 0.045 + origin.y * 0.02) * 0.5 + 0.5;
	float lean = round((wind * amount) * (0.35 + 0.65 * wave) * h * 2.0) * hd;
	VERTEX.x += lean;
}
