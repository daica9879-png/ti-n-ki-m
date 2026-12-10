shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque;
// Tiên Cảnh Mirror Water Shader — Crisp Analytical Ripples + Fresnel Sky/Cloud Reflection + Real Shoreline Foam!
// Paired with our sculpted sunken 3D riverbed (`terrain_xianxia.gdshader`) and splat map shoreline distance!

uniform sampler2D u_splat_map : filter_linear, repeat_disable;
uniform float u_map_size = 76.0;
uniform vec3 u_shallow : source_color = vec3(0.10, 0.62, 0.66);
uniform vec3 u_deep : source_color = vec3(0.02, 0.16, 0.28);
uniform vec3 u_sky_reflect : source_color = vec3(0.72, 0.88, 0.96);
uniform vec3 u_horizon_reflect : source_color = vec3(1.0, 0.86, 0.68);
uniform vec3 u_moon : source_color = vec3(1.0, 0.94, 0.78);
uniform vec2 u_flow_dir = vec2(0.85, 0.18);
uniform float u_rain_amp : hint_range(0.0, 1.0) = 0.22;

varying vec3 v_world_pos;

float wave_height(vec2 p, float t) {
	vec2 f1 = p - u_flow_dir * t * 0.85;
	vec2 f2 = p + vec2(-u_flow_dir.y, u_flow_dir.x) * t * 0.48;
	float h = 0.0;
	h += sin(f1.x * 2.2 + f1.y * 0.95 + t * 2.0) * 0.028;
	h += cos(f2.x * 1.7 - f2.y * 2.5 + t * 1.6) * 0.022;
	h += sin((f1.x * 4.2 - f1.y * 3.4) - t * 3.1) * 0.012;
	h += cos((p.x * 7.0 + p.y * 6.2) + t * 3.8) * 0.007;
	return h;
}

void vertex() {
	vec4 wp = MODEL_MATRIX * vec4(VERTEX, 1.0);
	float h = wave_height(wp.xz, TIME);
	VERTEX.y += h;
	v_world_pos = vec3(wp.x, wp.y + h, wp.z);
}

void fragment() {
	vec2 wp = v_world_pos.xz;
	float t = TIME;

	// Sample riverbed/water depth mask from splat map Blue channel (1.0 = deep mid-river, 0.3..0.6 = shallow edge!)
	float water_mask = texture(u_splat_map, clamp(wp / u_map_size, vec2(0.004), vec2(0.996))).b;
	float depth_f = smoothstep(0.28, 0.85, water_mask);

	// 1. Analytical 3D Wave Normal -> crisp realistic shimmering ripples!
	float eps = 0.07;
	float hc = wave_height(wp, t);
	float hx = wave_height(wp + vec2(eps, 0.0), t);
	float hz = wave_height(wp + vec2(0.0, eps), t);
	vec3 wave_n = normalize(vec3((hc - hx) * 8.5, 1.0, (hc - hz) * 8.5));
	vec3 view_n = normalize((VIEW_MATRIX * vec4(wave_n, 0.0)).xyz);
	NORMAL = view_n;

	// 2. Schlick Fresnel Mirror Reflection ("Bóng Nước" reflecting Xianxia sky, golden clouds & moon!)
	float ndotv = clamp(dot(view_n, VIEW), 0.0, 1.0);
	float fresnel = clamp(0.10 + 0.90 * pow(1.0 - ndotv, 2.8), 0.0, 1.0);

	vec2 refl_uv = wp * 0.16 + wave_n.xz * 2.8 - u_flow_dir * t * 0.16;
	float cloud_a = sin(refl_uv.x * 1.9 + cos(refl_uv.y * 1.5 + t * 0.25));
	float cloud_b = cos(refl_uv.y * 2.2 - sin(refl_uv.x * 1.6 - t * 0.22));
	float cloud_mask = smoothstep(0.12, 0.84, (cloud_a + cloud_b) * 0.5 + 0.35);
	vec3 sky_mirror = mix(u_sky_reflect, u_horizon_reflect, clamp(cloud_mask * 0.65 + (1.0 - ndotv) * 0.45, 0.0, 1.0));

	// 3. Sharp Submerged Jade Spirit Caustics & Delicate Concentric Lotus Ripples
	vec2 cp = wp - u_flow_dir * t * 0.72 + wave_n.xz * 0.65;
	float c1 = sin(cp.x * 3.1 + sin(cp.y * 2.5 + t * 1.5));
	float c2 = cos(cp.y * 3.4 - cos(cp.x * 2.8 - t * 1.7));
	float caustic = pow(clamp(1.0 - abs(c1 + c2) * 0.5, 0.0, 1.0), 5.0);

	// Subtle crisp animated shoreline foam lapping gently against the curved riverbed banks!
	float foam_wave = sin(water_mask * 26.0 - t * 3.2 + sin(wp.x * 1.8 + wp.y * 1.5) * 1.5);
	float shore_foam = smoothstep(0.72, 0.32, water_mask) * smoothstep(0.25, 0.88, foam_wave) * 0.65;

	vec2 r_cell = fract(wp * 0.26) - 0.5;
	float r_dist = length(r_cell);
	float ring_wave = sin(r_dist * 36.0 - t * 4.8 + sin(floor(wp.x * 0.26) * 7.1 + floor(wp.y * 0.26) * 13.7) * 6.28);
	float ripple_ring = smoothstep(0.86, 0.99, ring_wave) * smoothstep(0.45, 0.08, r_dist) * (0.22 + u_rain_amp * 0.40);

	float glint_raw = sin(wp.x * 5.8 + wave_n.x * 10.0 + t * 3.1) * cos(wp.y * 6.2 + wave_n.z * 10.0 - t * 2.7);
	float glint = smoothstep(0.89, 0.996, glint_raw) * (0.50 + fresnel * 0.50);

	// Blend Shallow Clear Jade -> Deep Abyssal Teal -> Sky/Cloud Mirror -> Crisp Foam & Sparkle!
	vec3 water_body = mix(u_shallow, u_deep, clamp(depth_f * 0.82 - hc * 4.0, 0.0, 1.0));
	water_body += mix(u_shallow, u_moon, 0.6) * caustic * (0.42 * (1.0 - depth_f * 0.45));
	vec3 final_col = mix(water_body, sky_mirror, clamp(fresnel * 0.82, 0.0, 0.86));
	final_col = mix(final_col, vec3(0.92, 0.98, 0.99), shore_foam);
	final_col = mix(final_col, u_moon, clamp(ripple_ring * 0.45 + glint * 0.90, 0.0, 1.0));

	ALBEDO = final_col;
	EMISSION = mix(u_shallow, u_moon, 0.68) * (caustic * 0.14 + glint * 0.62 + shore_foam * 0.12);
	ROUGHNESS = 0.06;
	METALLIC = 0.38;
	SPECULAR = 0.90;
	ALPHA = clamp(mix(0.48, 0.92, depth_f) + fresnel * 0.22 + shore_foam * 0.35, 0.0, 0.98);
}
