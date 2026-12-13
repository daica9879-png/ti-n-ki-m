shader_type spatial;
render_mode blend_add, depth_draw_never, cull_back, unshaded, shadows_disabled;

// Thuấn Bộ after-image: a hollow body of light that thins out from the
// rim inward and dissolves bottom-up as it fades.
uniform vec4 tint : source_color = vec4(0.55, 0.85, 1.0, 1.0);
uniform float energy = 2.4;
uniform float life = 1.0;

uniform bool snapshot = false;
uniform float body_origin = 0.0;
varying float v_h;

void vertex() {
	v_h = snapshot ? (MODEL_MATRIX * vec4(VERTEX, 1.0)).y - body_origin - 0.9 : VERTEX.y;
}

void fragment() {
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	rim = pow(rim, 2.2);
	float h = clamp(v_h * 0.55 + 0.5, 0.0, 1.0);
	float dissolve = smoothstep(1.0 - life, 1.0 - life + 0.25, h);
	float streak = 0.55 + 0.45 * sin(v_h * 34.0 - TIME * 22.0);
	ALBEDO = tint.rgb * energy * (0.25 + rim * 1.4) * mix(0.7, 1.0, streak);
	ALPHA = clamp((0.12 + rim) * life * dissolve, 0.0, 1.0);
}
