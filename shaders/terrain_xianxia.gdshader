shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform float water_level = -0.35;
uniform sampler2D ground_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D ground_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D cliff_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D cliff_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D path_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform float use_path_albedo = 0.0;
uniform float normal_strength = 0.85;
uniform vec3 stone_path_col : source_color = vec3(0.50, 0.52, 0.48);
uniform vec3 sand_shore_col : source_color = vec3(0.50, 0.48, 0.38);

varying vec3 v_world_pos;
varying vec3 v_world_norm;
varying vec4 v_col;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_col = COLOR;
}

void fragment() {
	vec2 xz = v_world_pos.xz;
	float macro_n = noise2d(xz * 0.055);
	float mid_n = noise2d(xz * 0.35);
	float slope = clamp(v_world_norm.y, 0.0, 1.0);
	float height = v_world_pos.y;

	// Dual-scale Nano Banana 3 hand-painted emerald meadow texture (eliminates tiling repetition!)
	vec3 g_near = texture(ground_albedo, xz * 0.14).rgb;
	vec3 g_far = texture(ground_albedo, xz * 0.042 + vec2(0.37, 0.71)).rgb;
	vec3 grass = mix(g_near, g_far, 0.38) * mix(0.84, 1.14, macro_n);
	grass = mix(grass, grass * vec3(0.86, 1.06, 0.92), smoothstep(0.42, 0.85, v_col.b) * 0.45);

	// Ancient flagstone mountain path OR Nano Banana 3 hand-painted courtyard flagstone texture!
	float trail_w = clamp(v_col.r + (mid_n - 0.5) * 0.14, 0.0, 1.0);
	float path_mask = smoothstep(0.32, 0.70, trail_w);
	float tile_grid = step(0.08, fract(xz.x * 0.65 + mid_n * 0.10)) * step(0.08, fract(xz.y * 0.65 + mid_n * 0.10));
	vec3 proc_flagstone = mix(stone_path_col * 0.74, stone_path_col, tile_grid) * mix(0.88, 1.12, mid_n);
	vec3 tex_flagstone = texture(path_albedo, xz * 0.22).rgb * mix(0.90, 1.10, macro_n);
	vec3 flagstone = mix(proc_flagstone, tex_flagstone, clamp(use_path_albedo, 0.0, 1.0));

	// Riverbank wet silt & cobbles
	float sub_mask = 1.0 - smoothstep(water_level - 0.30, water_level + 0.06, height);
	float wet_rim = (1.0 - smoothstep(water_level + 0.02, water_level + 0.42, height)) * (1.0 - sub_mask * 0.5);
	float dry_shore = 1.0 - smoothstep(water_level + 0.24, water_level + 1.32, height);
	vec3 shore = mix(mix(sand_shore_col, vec3(0.18, 0.24, 0.22), wet_rim), vec3(0.10, 0.17, 0.20), sub_mask);

	// Tri-planar-inspired Nano Banana 3 hand-painted Ink-Wash Cliff Rock
	vec3 rock_xz = texture(cliff_albedo, xz * 0.10).rgb;
	vec3 rock_side = texture(cliff_albedo, vec2((xz.x + xz.y) * 0.09, height * 0.14)).rgb;
	vec3 rock = mix(rock_side, rock_xz, slope * 0.55) * mix(0.82, 1.16, macro_n);

	float rock_mask = smoothstep(0.84, 0.60, slope + (mid_n - 0.5) * 0.10);
	float peak_rock = smoothstep(10.5, 20.5, height) * 0.70;
	rock_mask = clamp(max(rock_mask, peak_rock * (1.0 - smoothstep(0.85, 0.96, slope))), 0.0, 1.0);

	vec3 col = mix(grass, flagstone, path_mask * 0.88);
	col = mix(col, shore, dry_shore * 0.88);
	col = mix(col, rock, rock_mask);

	ALBEDO = col;
	vec3 gn = texture(ground_normal, xz * 0.14).rgb;
	vec3 cn = texture(cliff_normal, xz * 0.10).rgb;
	NORMAL_MAP = mix(gn, cn, rock_mask);
	NORMAL_MAP_DEPTH = normal_strength;
	float wet_gloss = clamp(wet_rim + sub_mask * 0.5, 0.0, 1.0);
	ROUGHNESS = mix(mix(0.86, 0.68, rock_mask), 0.24, wet_gloss);
	SPECULAR = mix(0.22, 0.56, wet_gloss + rock_mask * 0.28);
	METALLIC = 0.0;
}
