shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform float wind_speed = 1.65;
uniform float wind_strength = 0.09;
uniform vec3 root_tint : source_color = vec3(0.12, 0.28, 0.16);
uniform vec3 tip_tint : source_color = vec3(0.26, 0.46, 0.26);
uniform vec3 soil_border_tint : source_color = vec3(0.32, 0.34, 0.24);
uniform vec3 flower_white : source_color = vec3(0.95, 0.98, 0.96);
uniform vec3 flower_gold : source_color = vec3(0.98, 0.86, 0.42);

varying float v_height_f;
varying vec4 v_custom;
varying vec3 v_col;

void vertex() {
	vec3 wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_height_f = clamp(1.0 - UV.y, 0.0, 1.0);
	v_custom = INSTANCE_CUSTOM;
	v_col = COLOR.rgb;

	float gust = sin(TIME * wind_speed + wpos.x * 0.42 + wpos.z * 0.34);
	float sway = gust * wind_strength * (v_height_f * v_height_f);
	VERTEX.x += sway;
	VERTEX.z += sway * 0.50;
}

void fragment() {
	vec3 base_grass = mix(root_tint, tip_tint, smoothstep(0.12, 0.90, v_height_f));
	vec3 border_root = mix(root_tint, soil_border_tint, v_custom.g * 0.72);
	base_grass = mix(border_root, base_grass, smoothstep(0.0, 0.65, v_height_f));
	vec3 col = base_grass * mix(vec3(0.75), vec3(1.12), v_col);

	if (v_custom.r > 0.5 && v_height_f > 0.74) {
		col = v_custom.r > 0.8 ? flower_gold : flower_white;
	}

	ALBEDO = col;
	ROUGHNESS = 0.82;
	SPECULAR = 0.14;
	BACKLIGHT = col * 0.28;
	NORMAL = normalize(NORMAL + vec3(0.0, 0.38, 0.0));
}
