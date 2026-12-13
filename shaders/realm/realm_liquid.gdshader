shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Still pools on the continents: jade lotus ponds in Thiên Giới (lava = 0) and
// crusted lava lakes in Ma Giới (lava = 1), whose seams glow and drift.

uniform bool has_mirror = false;
uniform sampler2D mirror_map : filter_linear, repeat_disable;
uniform float lava = 0.0;
uniform float souls = 0.0;
uniform vec3 deep_col : source_color = vec3(0.04, 0.24, 0.26);
uniform vec3 shallow_col : source_color = vec3(0.20, 0.52, 0.46);
uniform vec3 sky_col : source_color = vec3(0.78, 0.88, 0.96);
uniform vec3 hot_col = vec3(3.8, 0.85, 0.14);
uniform vec3 centre = vec3(0.0);
uniform float radius = 12.0;

varying vec3 world_pos;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), u.x),
			mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), u.x), u.y);
}

float crack_edge(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = 0.5 + 0.45 * sin(TIME * 0.15 + 6.2831 * hash22(i + g));
			float d = length(g + o - f);
			if (d < d1) {
				d2 = d1;
				d1 = d;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return d2 - d1;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float r = length(world_pos.xz - centre.xz) / max(radius, 0.1);
	if (lava > 0.5) {
		vec2 p = world_pos.xz * 0.22 + vec2(TIME*0.11,0.0);
		float seam = crack_edge(p + value_noise(p * 1.7 + TIME * 0.05) * 0.5);
		float hot = 1.0 - smoothstep(0.0, 0.10, seam);
		float glow = 1.0 - smoothstep(0.0, 0.5, seam);
		float pulse = 0.8 + 0.2 * sin(TIME * 1.1 + value_noise(p) * 7.0);
		ALBEDO = mix(vec3(0.05, 0.02, 0.02), vec3(0.35, 0.06, 0.02), glow);
		ROUGHNESS = 0.9;
		EMISSION = hot_col * (hot * pulse + glow * 0.12 + smoothstep(0.75, 1.0, r) * 0.35);
	} else {
		vec2 uv1 = world_pos.xz * 0.6 + vec2(TIME * 0.05, TIME * 0.03);
		vec2 uv2 = world_pos.xz * 1.3 - vec2(TIME * 0.04, -TIME * 0.06);
		float n1 = value_noise(uv1);
		float n2 = value_noise(uv2);
		vec3 n_ws = normalize(vec3((n1 - value_noise(uv1 + vec2(0.2, 0.0))) * 0.6, 1.0,
				(n2 - value_noise(uv2 + vec2(0.0, 0.2))) * 0.6));
		vec3 v_ws = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
		float fres = pow(1.0 - clamp(dot(n_ws, v_ws), 0.0, 1.0), 4.0);
		vec3 body = mix(deep_col, shallow_col, smoothstep(0.55, 1.0, r));
		if (has_mirror) {
			vec2 uv = vec2(SCREEN_UV.x,1.0-SCREEN_UV.y)+(vec2(n1,n2)-.5)*vec2(.014,.04);
			vec4 reflected = texture(mirror_map,clamp(uv,vec2(.001),vec2(.999)));
			vec3 color = OUTPUT_IS_SRGB ? reflected.rgb : pow(max(reflected.rgb,vec3(0.)),vec3(2.2));
			body = mix(body,color,reflected.a*(.42+.38*fres));
		}
		ALBEDO = body * (1.0 - fres * 0.6);
		EMISSION = sky_col * (fres * 0.55 + souls * (0.26 + 0.55 * n1 * n2));
		ROUGHNESS = 0.06;
		SPECULAR = 0.6;
		NORMAL = normalize((VIEW_MATRIX * vec4(n_ws, 0.0)).xyz);
	}
}
