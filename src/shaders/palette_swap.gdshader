shader_type canvas_item;
// Swap exact palette colours (clothes, roofs) for another ramp: random looks per instance.
// Up to 12 pairs; `count` how many are in use.
uniform vec4 from_cols[12];
uniform vec4 to_cols[12];
uniform int count = 0;
varying vec4 vcol;

void vertex() {
	vcol = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	for (int i = 0; i < 12; i++) {
		if (i >= count) break;
		if (distance(c.rgb, from_cols[i].rgb) < 0.01 && c.a > 0.5) {
			c.rgb = to_cols[i].rgb;
			break;
		}
	}
	COLOR = c * vcol;
}
