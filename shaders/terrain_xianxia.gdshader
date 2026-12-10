shader_type spatial;
render_mode blend_mix, depth_draw_opaque;
// Seamless Organic Sculpted Terrain Shader (1 Draw Call for entire 76x76 map!)
// Eliminates ALL 90-degree blocky square tile corners!
// Splat RGBA: R = Hand-Hewn Stone Plaza/Road, G = Lush Meadow Turf, B = Sandy/Pebble Riverbed & Shore, A = Mountain Cliff Strata

uniform sampler2D u_splat_map : filter_linear, repeat_disable;
uniform sampler2D u_stone_alb : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D u_stone_nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D u_meadow_alb : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D u_meadow_nrm : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D u_cliff_alb : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D u_cliff_nrm : hint_normal, filter_linear_mipmap, repeat_enable;

uniform vec3 u_meadow_tint : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 u_stone_tint : source_color = vec3(0.92, 0.95, 0.96);
uniform vec3 u_cliff_tint : source_color = vec3(0.85, 0.90, 0.96);
uniform vec3 u_shore_color : source_color = vec3(0.32, 0.44, 0.39);
uniform float u_map_size = 76.0;

varying vec3 v_world_pos;

float h2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 wp = v_world_pos.xz;
	// High-frequency organic domain warp breaks up EVERY grid line into natural curved trails & shorelines!
	vec2 warp = vec2(vnoise(wp * 0.45) - 0.5, vnoise(wp * 0.45 + vec2(17.3, 9.1)) - 0.5) * 0.65;
	vec2 splat_uv = clamp((wp + warp) / u_map_size, vec2(0.004), vec2(0.996));
	vec4 sp = texture(u_splat_map, splat_uv);

	// Crisp high-res tiled UV coordinates (0.28 = ~3.5m per flagstone repeat so every slab & moss crack is sharp!)
	vec2 uv_stone = wp * 0.28;
	vec2 uv_meadow = wp * 0.22;
	vec2 uv_cliff = wp * 0.18;

	vec3 c_stone = texture(u_stone_alb, uv_stone).rgb * u_stone_tint;
	vec3 c_meadow = texture(u_meadow_alb, uv_meadow).rgb * u_meadow_tint;
	vec3 c_cliff = texture(u_cliff_alb, uv_cliff).rgb * u_cliff_tint;
	// Riverbed & pebble shore mixes cliff gravel with emerald-sandy shade
	vec3 c_shore = mix(c_cliff * 0.85, u_shore_color, 0.48);

	vec3 n_stone = texture(u_stone_nrm, uv_stone).rgb;
	vec3 n_meadow = texture(u_meadow_nrm, uv_meadow).rgb;
	vec3 n_cliff = texture(u_cliff_nrm, uv_cliff).rgb;

	// Sharp painterly transition weights (no muddy grey blur between stone & grass!)
	float w_stone = smoothstep(0.28, 0.62, sp.r);
	float w_shore = smoothstep(0.18, 0.58, sp.b);
	float w_cliff = smoothstep(0.22, 0.62, sp.a);
	float w_meadow = max(0.001, 1.0 - max(w_stone, max(w_shore, w_cliff)));
	float w_sum = w_stone + w_shore + w_cliff + w_meadow;
	w_stone /= w_sum; w_shore /= w_sum; w_cliff /= w_sum; w_meadow /= w_sum;

	vec3 alb = c_meadow * w_meadow + c_stone * w_stone + c_shore * w_shore + c_cliff * w_cliff;
	vec3 nrm = normalize(n_meadow * w_meadow + n_stone * w_stone + n_cliff * (w_shore + w_cliff));

	// Darken & gloss wet stone/pebbles right along the sunken river waterline!
	float wet = smoothstep(0.16, -0.14, v_world_pos.y);
	alb *= mix(1.0, 0.56, wet);

	// PixelCore Contact & Crevice Occlusion (cliff bases, stone-edge seams, shore lip!)
	float cliff_ao = smoothstep(0.08, 0.52, sp.a) * 0.28;
	float edge_ao = smoothstep(0.10, 0.42, sp.r) * (1.0 - smoothstep(0.45, 0.78, sp.r)) * 0.14;
	float contact_ao = 1.0 - clamp(cliff_ao + edge_ao, 0.0, 0.36);

	// PixelCore Law #5: Mid-tone albedo grounding + sunlit cloud-shadow macro light-wells (3:1 lit-to-shade feel!)
	float macro_shade = 0.78 + 0.26 * vnoise(wp * 0.075);
	ALBEDO = alb * 0.86 * contact_ao * macro_shade;
	NORMAL_MAP = nrm;
	NORMAL_MAP_DEPTH = 1.32;
	ROUGHNESS = mix(mix(0.84, 0.64, w_stone), 0.22, wet);
	METALLIC = mix(0.06, 0.18, wet);
}
