shader_type canvas_item;
// Preserve the hand-painted value steps, transparent edges and blue window glass.
uniform vec4 roof : source_color;
uniform vec4 plaster : source_color;
uniform float phase;

void fragment() {
	vec4 texel = texture(TEXTURE, UV);
	vec3 c = texel.rgb;
	float light = dot(c, vec3(0.30,0.59,0.11));
	float warm = c.r-c.g;
	if (UV.y < 0.52 && warm > 0.135 && c.g-c.b < 0.185) {
		c = mix(c,roof.rgb * (light*1.83 + phase),0.84);
	} else if (light > 0.52 && c.r>c.g && c.g>c.b && UV.y>0.26) {
		c = mix(c,plaster.rgb*(light*1.35),0.78);
	}
	COLOR.rgb *= c / max(texel.rgb,vec3(0.001));
}
