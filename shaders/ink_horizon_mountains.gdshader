shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, fog_disabled;

// 360° Layered Eastern Ink-Wash Horizon Mountain Ranges (Viễn Sơn Thủy Mặc Trùng Điệp)
// Renders 3 receding Guilin / Zhangjiajie misty peak silhouettes encircling terrestrial maps!
uniform vec3 far_peak_col : source_color = vec3(0.46, 0.60, 0.68);
uniform vec3 mid_peak_col : source_color = vec3(0.28, 0.44, 0.52);
uniform vec3 near_peak_col : source_color = vec3(0.16, 0.28, 0.34);
uniform vec3 mist_base_col : source_color = vec3(0.84, 0.86, 0.82);

float ridge_wave(float a, float seed) {
	float w = 0.0;
	w += abs(sin(a * 3.0 + seed)) * 0.42;
	w += abs(sin(a * 7.0 - seed * 1.7)) * 0.28;
	w += pow(abs(sin(a * 13.0 + seed * 2.3)), 1.6) * 0.22;
	w += abs(cos(a * 23.0 - seed * 0.8)) * 0.08;
	return w;
}

void fragment() {
	float ang = UV.x * TAU;
	float y = 1.0 - UV.y; // 0 at bottom -> 1 at top of sky ring

	float h_far = 0.24 + ridge_wave(ang, 1.2) * 0.52;
	float h_mid = 0.16 + ridge_wave(ang + 0.9, 3.7) * 0.40;
	float h_near = 0.08 + ridge_wave(ang - 1.4, 6.1) * 0.28;

	float m_far = 1.0 - smoothstep(h_far - 0.018, h_far + 0.012, y);
	float m_mid = 1.0 - smoothstep(h_mid - 0.016, h_mid + 0.010, y);
	float m_near = 1.0 - smoothstep(h_near - 0.014, h_near + 0.008, y);

	// Soft ink-wash mountain base mist fading smoothly upward on each layer
	vec3 c_far = mix(mist_base_col, far_peak_col, smoothstep(0.04, h_far, y) * 0.82);
	vec3 c_mid = mix(mist_base_col, mid_peak_col, smoothstep(0.02, h_mid, y) * 0.88);
	vec3 c_near = mix(mist_base_col * 0.85, near_peak_col, smoothstep(0.0, h_near, y) * 0.92);

	vec3 col = c_far;
	float alpha = m_far * 0.78;
	if (m_mid > 0.01) {
		col = mix(col, c_mid, m_mid);
		alpha = max(alpha, m_mid * 0.90);
	}
	if (m_near > 0.01) {
		col = mix(col, c_near, m_near);
		alpha = max(alpha, m_near * 0.96);
	}

	// Seamless fade out at bottom edge into ground fog
	alpha *= smoothstep(0.0, 0.06, y);
	ALBEDO = col;
	ALPHA = alpha;
}
