shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_disabled;
#include "res://shaders/element_surface.gdshaderinc"
uniform vec3 glade : source_color = vec3(0.176,0.431,0.243);
uniform vec3 meadow : source_color = vec3(0.408,0.659,0.275);
uniform vec3 sun_patch : source_color = vec3(0.651,0.784,0.353);
uniform bool frontier = false;
uniform bool snow_cover = false;
uniform bool detail_ground = false;
uniform sampler2D ground_rough : filter_linear_mipmap, repeat_enable;
uniform sampler2D ground_glow : source_color, filter_linear_mipmap, repeat_enable;
uniform float green_ground = 1.0;

uniform float water_level = -0.35;
uniform sampler2D ground_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ground_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D path_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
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

	float light_pool = smoothstep(0.21,0.86, macro_n * 0.68 + mid_n * 0.32);
	vec3 local = texture(ground_albedo, xz * 0.14 + mid_n * 0.03).rgb;
	vec3 broad = texture(ground_albedo, xz.yx * 0.047 + 0.37).rgb;
	vec3 grass = mix(glade, meadow, smoothstep(0.0,0.63,light_pool));
	grass = mix(grass, sun_patch, smoothstep(0.62,1.0,light_pool));
	grass *= 0.73 + dot(local + broad,vec3(0.14,0.24,0.07));
	if (OUTPUT_IS_SRGB) { grass *= vec3(0.66,0.73,0.64); }
	grass = mix(mix(local,broad,0.34) * 0.72,grass,green_ground);
	if (frontier) {
		vec3 ink = v_col.gba;
		ink = OUTPUT_IS_SRGB ? ink * 0.77 : pow(ink,vec3(2.12));
		grass = ink * (0.62 + 0.50*light_pool + 0.16*mid_n);
		vec3 detail = texture(ground_albedo, xz*0.43 + mid_n*0.057).rgb;
		grass *= 0.62 + dot(local+broad,vec3(0.10,0.21,0.04)) + 0.58*detail.g;
		grass += detail*vec3(0.069,0.105,0.026);
	}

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
	float dry_shore = 1.0 - smoothstep(water_level + 0.04, water_level + 0.32, height);
	vec3 shore = mix(mix(sand_shore_col, vec3(0.18, 0.24, 0.22), wet_rim), vec3(0.10, 0.17, 0.20), sub_mask);

	// Tri-planar-inspired Nano Banana 3 hand-painted Ink-Wash Cliff Rock
	vec3 rock_xz = texture(cliff_albedo, xz * 0.10).rgb;
	vec3 rock_side = texture(cliff_albedo, vec2((xz.x + xz.y) * 0.09, height * 0.14)).rgb;
	vec3 rock = mix(rock_side, rock_xz, slope * 0.55) * mix(0.82, 1.16, macro_n);

	if (frontier) {
		vec3 weight = pow(abs(v_world_norm),vec3(4.0));
		weight /= max(0.001,dot(weight,vec3(1.0)));
		rock = texture(cliff_albedo,v_world_pos.zy*0.17).rgb*weight.x
			+ texture(cliff_albedo,v_world_pos.xy*0.17).rgb*weight.z + rock_xz*weight.y;
		float band = sin(height*1.46+xz.x*0.37+xz.y*0.18+2.8*mid_n);
		rock *= 0.53+0.31*mid_n+0.16*macro_n+0.10*band;
		rock = mix(rock,grass*0.61,smoothstep(0.44,0.73,slope+0.22*mid_n)*0.73);
	}
	rock = mix(rock * vec3(0.72,0.85,1.0),vec3(0.24,0.32,0.41),0.29);
	rock += vec3(0.036,0.047,0.009) * (1.0 - slope);
	rock = mix(rock,glade,smoothstep(0.68,0.84,slope) * mid_n);
	float rock_mask = 1.0 - smoothstep(0.60,0.84,slope + (mid_n - 0.5) * 0.10);
	float peak_rock = smoothstep(10.5, 20.5, height) * 0.70;
	rock_mask = clamp(max(rock_mask, peak_rock * (1.0 - smoothstep(0.85, 0.96, slope))), 0.0, 1.0);

	float joints = 1.0 - tile_grid;
	flagstone = mix(flagstone * vec3(0.80,0.88,0.91), glade, joints * mid_n * 0.68);
	if (snow_cover) {
		vec3 snow = mix(vec3(.35,.53,.72),vec3(.84,.91,.98),smoothstep(.18,.84,macro_n+mid_n*.18));
		grass = mix(grass,snow,.72);
	}
	vec3 col = mix(grass, flagstone, path_mask * 0.94);
	col = mix(col, shore, dry_shore * 0.88);
	col = mix(col, rock, rock_mask);

	vec4 paint = surface_state(xz);
	col = mix(col, vec3(0.03,0.48,0.19),paint.b * (0.57 + 0.36 * mid_n));
	if (paint.g > 0.01) {
		col = mix(col,ice_color(xz,(INV_VIEW_MATRIX * vec4(VIEW,0.0)).xyz),paint.g);
	}
	float charred = smoothstep(0.10,0.84,paint.r + (mid_n - 0.5) * 0.18);
	float coal = charred * (1.0 - charred) * 3.5;
	ALBEDO = mix(col,vec3(0.026,0.025,0.043),charred);
	EMISSION = vec3(0.66,0.046,0.005) * coal + vec3(0.006,0.018,0.026) * (1.0 - charred);
	vec3 gn = texture(ground_normal, xz * 0.14).rgb;
	vec3 cn = texture(cliff_normal, xz * 0.10).rgb;
	NORMAL_MAP = mix(gn, cn, rock_mask);
	NORMAL_MAP_DEPTH = normal_strength * (frontier ? mix(0.57,0.33,path_mask) : 0.24);
	float wet_gloss = clamp(wet_rim + sub_mask * 0.5, 0.0, 1.0);
	ROUGHNESS = mix(mix(0.86, 0.68, rock_mask), 0.24, wet_gloss);
	if (detail_ground) {
		vec2 uv = xz * 0.14 + mid_n * 0.03;
		ROUGHNESS = mix(texture(ground_rough,uv).r, ROUGHNESS, rock_mask);
		EMISSION += texture(ground_glow,uv).rgb * (1.0-rock_mask) * (1.0-charred);
	}
	SPECULAR = mix(0.22, 0.56, wet_gloss + rock_mask * 0.28);
	METALLIC = 0.0;
}
