shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

#include "res://shaders/element_surface.gdshaderinc"
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform bool has_mirror = false;
uniform sampler2D mirror_map : filter_linear, repeat_disable;
uniform float winter = 0.0;
uniform vec3 deep_color : source_color = vec3(0.03, 0.22, 0.28);
uniform vec3 mid_color : source_color = vec3(0.06, 0.38, 0.40);
uniform vec3 shallow_color : source_color = vec3(0.16, 0.54, 0.48);
uniform vec3 sky_reflect_col : source_color = vec3(0.62, 0.86, 0.94);
uniform vec3 foam_color : source_color = vec3(0.92, 0.98, 1.0);
uniform float flow_speed = 0.65;

varying vec3 v_world_pos;


float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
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
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float w1 = sin(wp.x * 1.15 + TIME * 1.9) * cos(wp.z * 0.75 - TIME * 1.6);
	float w2 = sin(wp.z * 1.9 - wp.x * 0.65 - TIME * 2.4);
	VERTEX.y += (w1 * 0.018 + w2 * 0.008) * (1.0 - smoothstep(0.20,0.25,max(winter,surface_state(wp.xz).g)));
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;

}

void fragment() {
	float z = textureLod(depth_tex,SCREEN_UV,0.0).r;
	vec3 clip = vec3(SCREEN_UV * 2.0 - 1.0,OUTPUT_IS_SRGB ? z * 2.0 - 1.0 : z);
	vec4 floor_point = INV_PROJECTION_MATRIX * vec4(clip,1.0);
	float v_depth = max(0.0, VERTEX.z - floor_point.z / max(floor_point.w,0.00001));
	vec2 uv1 = v_world_pos.xz * vec2(0.95, 0.62) + vec2(0.08, -1.0) * TIME * flow_speed;
	vec2 uv2 = v_world_pos.xz * vec2(1.95, 1.35) + vec2(-0.16, -0.88) * TIME * (flow_speed * 1.35);
	float n1 = noise2d(uv1);
	float n2 = noise2d(uv2);
	float n1_dx = noise2d(uv1 + vec2(0.14, 0.0));
	float n2_dz = noise2d(uv2 + vec2(0.0, 0.14));

	vec3 n_ws = normalize(vec3((n1 - n1_dx) * 1.45, 1.0, (n2 - n2_dz) * 1.45));
	vec3 v_norm = normalize((VIEW_MATRIX * vec4(n_ws, 0.0)).xyz);
	NORMAL = v_norm;

	float d_mid = smoothstep(0.04, 0.55, v_depth);
	float d_deep = smoothstep(0.45, 1.45, v_depth);
	vec3 body_col = mix(shallow_color, mid_color, d_mid);
	body_col = mix(body_col, deep_color, d_deep);

	float ndv = clamp(dot(v_norm, VIEW), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 3.0);
	vec3 water_col = mix(body_col, sky_reflect_col, fresnel * 0.62);

	if (has_mirror) {
		vec2 uv = vec2(SCREEN_UV.x,1.0-SCREEN_UV.y) + (vec2(n1,n2)-.5)*vec2(.012,.035);
		vec4 reflected = texture(mirror_map,clamp(uv,vec2(.001),vec2(.999)));
		vec3 color = OUTPUT_IS_SRGB ? reflected.rgb : pow(max(reflected.rgb,vec3(0.)),vec3(2.2));
		water_col = mix(water_col,color,reflected.a*(.38+.42*fresnel));
	}
	float shore_band = 1.0 - smoothstep(0.02, 0.30, v_depth);
	float shore_wave = 0.5 + 0.5 * sin(v_depth * 24.0 - TIME * 2.6 + n1 * 4.5);
	float shore_foam = shore_band * smoothstep(0.38, 0.78, shore_wave * (0.55 + n2 * 0.65)) * 0.72;

	float streak_n = noise2d(vec2(v_world_pos.x * 2.4 + n1 * 0.6, v_world_pos.z * 0.38 - TIME * (flow_speed * 1.55)));
	float current_foam = smoothstep(0.84, 0.96, streak_n) * smoothstep(0.25, 0.75, v_depth) * 0.24;
	float foam = clamp(shore_foam + current_foam, 0.0, 0.85);

	float freeze = max(winter,surface_state(v_world_pos.xz).g);
	float frozen = smoothstep(0.20,0.26,freeze);
	ALBEDO = mix(water_col,foam_color,foam);
	if (frozen > 0.0) {
		ALBEDO = mix(ALBEDO, ice_color(v_world_pos.xz,(INV_VIEW_MATRIX * vec4(VIEW,0.0)).xyz), frozen);
	}
	EMISSION = sky_reflect_col * fresnel * 0.27;
	ALPHA = max(frozen * 0.97, clamp(mix(0.38, 0.92, smoothstep(0.02, 1.15, v_depth)) + fresnel * 0.24 + foam * 0.32, 0.34, 0.96));
	ROUGHNESS = mix(0.06, 0.28, foam);
	SPECULAR = 0.24;
}
