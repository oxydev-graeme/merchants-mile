shader_type canvas_item;
// Object-tile layer: grass, flowers, bushes and herbs sway (their top rows shift by whole texels
// within their own atlas cell); rocks and everything else stay still. `sway_rows` flags which
// atlas rows sway; `cell` is the atlas cell size in texels (Visuals.art_tile_size()).
uniform float wind = 0.4;
uniform int season = 0;
uniform int tree_row = -1;
uniform int wave_row = -1;
uniform float cell = 24.0;
uniform float sway_rows[96];
varying vec2 world_pos;
varying vec4 vcol;

void vertex() {
	vcol = COLOR;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 tex_size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 texel = floor(UV * tex_size);
	// Both tile atlases use Godot's one-texel border on every side.
	float stride = cell + 2.0;
	vec2 tile = floor(texel / stride);
	vec2 origin = tile * stride + 1.0;
	int row = int(tile.y);
	float local_y = clamp(texel.y - origin.y, 0.0, cell - 1.0);
	vec4 col = texture(TEXTURE, UV);
	if (row >= 0 && row < 96 && sway_rows[row] > 0.5) {
		float up = 1.0 - local_y / cell;              // 1 at the top of the cell, 0 at the base
		float wave = sin(TIME * 2.1 + world_pos.x * 0.21 + world_pos.y * 0.07);
		float dx = round(wave * wind * 1.6 * up * up);
		float x0 = origin.x;
		float sx = clamp(texel.x - dx, x0, x0 + cell - 1.0);
		col = texture(TEXTURE, (vec2(sx, texel.y) + 0.5) * TEXTURE_PIXEL_SIZE);
		if (season == 3) {
			float frost = smoothstep(0.3, 0.62, col.g) * smoothstep(0.05, 0.46, up);
			col.rgb = mix(col.rgb * vec3(0.83, 0.85, 1.06), vec3(0.71, 0.8, 0.87), frost);
		} else if (season == 2 && col.g > max(col.r, col.b)) {
			// The third sapling is evergreen.
			if (row == tree_row && int(tile.x) != 2) {
				col.rgb = mix(col.rgb, vec3(1.4, 0.86, 0.32) * col.g, smoothstep(0.17, 0.46, col.g));
			} else if (row != tree_row) {
				col.rgb *= vec3(1.29, 0.96, 0.8);
			}
		}
	}
	if (row == wave_row) {
		float shimmer = sin(TIME * 2.4 + world_pos.x * 0.13 + world_pos.y * 0.31);
		col.a *= 0.55 + 0.45 * shimmer;
	}
	COLOR = col * vcol;
}
