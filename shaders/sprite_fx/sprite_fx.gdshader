shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded, shadows_disabled, fog_disabled;

// One sprite of energy from the VFX library (white mask in alpha).
// mode 0: faces the camera; 1: lies as placed (sigils on the ground);
// 2: turns only about its own Y axis (pillars, bolts, streaks).
uniform sampler2D mask : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 tint : source_color = vec4(0.6, 0.85, 1.0, 1.0);
uniform float energy = 2.2;
uniform float fade = 1.0;
uniform float erode = 0.0;
uniform float uv_angle = 0.0;
uniform float core_white = 0.45;
uniform int mode = 0;

void vertex() {
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	if (mode == 0) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s.x, INV_VIEW_MATRIX[1] * s.y, INV_VIEW_MATRIX[2] * s.z, MODEL_MATRIX[3]);
	} else if (mode == 2) {
		vec3 up = normalize(MODEL_MATRIX[1].xyz);
		vec3 to_cam = normalize(INV_VIEW_MATRIX[3].xyz - MODEL_MATRIX[3].xyz);
		vec3 right = cross(up, to_cam);
		right = length(right) > 0.001 ? normalize(right) : normalize(INV_VIEW_MATRIX[0].xyz);
		vec3 fwd = cross(right, up);
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right * s.x, 0.0), vec4(up * s.y, 0.0), vec4(fwd * s.z, 0.0), MODEL_MATRIX[3]);
	}
}

void fragment() {
	vec2 uv = UV - 0.5;
	float c = cos(uv_angle);
	float sn = sin(uv_angle);
	uv = vec2(c * uv.x - sn * uv.y, sn * uv.x + c * uv.y) + 0.5;
	vec4 t = texture(mask, uv);
	float luma = dot(t.rgb, vec3(0.3, 0.59, 0.11));
	float m = t.a * (0.45 + 0.55 * luma);
	// Burn away the faint parts first as the sprite dies.
	m *= smoothstep(erode, erode + 0.18, m);
	vec3 col = mix(tint.rgb, vec3(1.0), smoothstep(0.55, 1.0, m) * core_white);
	ALBEDO = col * energy;
	ALPHA = clamp(m * fade, 0.0, 1.0);
}
