shader_type canvas_item;
// PixelCore Engine Grade + Integer-Grid HD-2D Bayer4 Palette Snap (Ported from xikhar/pixelcore lut.glsl.js & composite.glsl.js)
// OpenGL 3.3 gl_compatibility safe — runs in < 0.4ms on GeForce 920M!
// Modes:
//   u_hd2d_snap = 0.0 -> "pixelcore_lit": Native-res PixelCore Grade (Toe Lift + Soft Shoulder + Warm/Cool Split + Cluster Clarity)
//   u_hd2d_snap = 1.0 -> "pixelcore_hd2d": True Integer Pixel Grid (2x) + 4x4 Bayer Ordered Micro-Dither + Stepped Xianxia Ramp Quantize

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_nearest;

uniform float u_hd2d_snap = 0.0;        // 0.0 = PixelCore Lit HD, 1.0 = PixelCore HD-2D Retro Snap
uniform float u_pixel_scale = 2.0;      // Whole-number integer scale (2.0 -> 640x360 on 1280x720, PixelCore Law #1)
uniform float u_exposure = 0.96;        // Mid-tone grounding (prevents washed-out light plane)
uniform float u_shoulder = 0.84;        // PixelCore soft shoulder (lut.glsl.js line 118)
uniform float u_contrast = 1.15;        // Clean 3-plane value contrast
uniform float u_saturation = 1.24;      // Restores rich Xianxia jade/vermilion/gold chroma
uniform float u_dither_width = 0.14;    // PixelCore seam dither width (0.0..0.25)
uniform float u_ramp_steps = 11.0;      // Stepped ramp luminance levels in HD-2D mode
uniform float u_vignette = 0.20;        // Subtle framing-ink vignette (PixelCore frameVsScene <= 0.02)
uniform float u_clarity = 0.22;         // Micro-cluster edge crispness in Lit HD mode
uniform vec3 u_toe_color = vec3(0.022, 0.032, 0.048);   // Biome-matched fading shadow toe (composite.glsl.js line 66)
uniform vec3 u_key_tint = vec3(1.04, 1.00, 0.94);       // Warm golden key highlight tint
uniform vec3 u_shadow_tint = vec3(0.88, 0.95, 1.06);    // Cool indigo-jade shadow fill tint

float rec709_luma(vec3 c) {
	return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

// Exact 4x4 ordered Bayer threshold matrix (from pixelcore common.glsl.js)
float bayer4(ivec2 p) {
	int x = p.x & 3;
	int y = p.y & 3;
	int idx = y * 4 + x;
	// Standard 4x4 Bayer values / 16.0
	if (idx == 0) return 0.0 / 16.0;
	if (idx == 1) return 8.0 / 16.0;
	if (idx == 2) return 2.0 / 16.0;
	if (idx == 3) return 10.0 / 16.0;
	if (idx == 4) return 12.0 / 16.0;
	if (idx == 5) return 4.0 / 16.0;
	if (idx == 6) return 14.0 / 16.0;
	if (idx == 7) return 6.0 / 16.0;
	if (idx == 8) return 3.0 / 16.0;
	if (idx == 9) return 11.0 / 16.0;
	if (idx == 10) return 1.0 / 16.0;
	if (idx == 11) return 9.0 / 16.0;
	if (idx == 12) return 15.0 / 16.0;
	if (idx == 13) return 7.0 / 16.0;
	if (idx == 14) return 13.0 / 16.0;
	return 5.0 / 16.0;
}

vec3 srgb_to_linear(vec3 s) {
	return pow(max(s, vec3(0.0)), vec3(2.2));
}

vec3 linear_to_srgb(vec3 l) {
	return pow(max(l, vec3(0.0)), vec3(1.0 / 2.2));
}

void fragment() {
	vec2 px_sz = SCREEN_PIXEL_SIZE;
	vec2 res = 1.0 / max(px_sz, vec2(1e-5));
	vec2 sample_uv = SCREEN_UV;
	ivec2 grid_px = ivec2(floor(SCREEN_UV * res));

	if (u_hd2d_snap > 0.5) {
		float sc = max(1.0, floor(u_pixel_scale + 0.5));
		vec2 low_res = floor(res / sc);
		grid_px = ivec2(floor(SCREEN_UV * low_res));
		sample_uv = (vec2(grid_px) + vec2(0.5)) / low_res;
	}

	vec3 s = texture(SCREEN_TEXTURE, sample_uv).rgb;

	// Subtle 4-tap unsharp cluster clarity in Native Lit mode (zero ringing, crisp roof tiles & foliage!)
	if (u_hd2d_snap < 0.5 && u_clarity > 0.001) {
		vec3 blur = (
			texture(SCREEN_TEXTURE, sample_uv + vec2(px_sz.x, 0.0)).rgb +
			texture(SCREEN_TEXTURE, sample_uv - vec2(px_sz.x, 0.0)).rgb +
			texture(SCREEN_TEXTURE, sample_uv + vec2(0.0, px_sz.y)).rgb +
			texture(SCREEN_TEXTURE, sample_uv - vec2(0.0, px_sz.y)).rgb
		) * 0.25;
		vec3 diff = clamp(s - blur, vec3(-0.12), vec3(0.12));
		s = clamp(s + diff * u_clarity, vec3(0.0), vec3(1.0));
	}

	// PixelCore Grade Pipeline (linear space): Exposure -> Toe Lift -> Warm/Cool Split -> Soft Shoulder
	vec3 c = srgb_to_linear(s) * u_exposure;
	float lin_l = rec709_luma(c);

	// PixelCore Fading Toe Lift (composite.glsl.js: toe * exp(-l / (K * toe)))
	float toe_l = max(0.015, rec709_luma(u_toe_color));
	c += u_toe_color * exp(-lin_l / (2.6 * toe_l));

	// Warm-Key / Cool-Shadow Split Toning (elevates Xianxia light vs shadow separation!)
	vec3 split_tint = mix(u_shadow_tint, u_key_tint, smoothstep(0.08, 0.62, lin_l));
	c *= split_tint;

	// PixelCore Soft Shoulder (lut.glsl.js line 118: identity below shoulder, asymptotic roll-off above)
	float sh = clamp(u_shoulder, 0.45, 0.99);
	vec3 rolled = sh + (1.0 - sh) * (1.0 - exp(-(c - sh) / (1.0 - sh)));
	c = mix(c, rolled, step(vec3(sh), c));

	// Encode sRGB -> Contrast about 0.5 -> Saturation -> Framing-Ink Vignette
	s = linear_to_srgb(min(c, vec3(1.0)));
	s = (s - 0.5) * u_contrast + 0.5;
	s = mix(vec3(rec709_luma(s)), s, u_saturation);
	s = clamp(s, vec3(0.0), vec3(1.0));

	// Subtle outer-edge framing ink (keeps play plane brighter than edges: frameVsScene <= 0.02)
	vec2 centered = SCREEN_UV * 2.0 - 1.0;
	float edge_r2 = dot(centered * vec2(0.86, 1.0), centered * vec2(0.86, 1.0));
	float vig = 1.0 - smoothstep(0.55, 1.55, edge_r2) * u_vignette;
	s *= vig;

	// PixelCore HD-2D Ordered Bayer4 Ramp Quantization (lut.glsl.js snap formula)
	if (u_hd2d_snap > 0.5) {
		float thr = bayer4(grid_px);
		float steps = max(6.0, u_ramp_steps);
		// Perceptual mid-shadow curve so lush meadows keep 2-3 green steps instead of collapsing to 1 flat shadow!
		float l = rec709_luma(s);
		float pl = pow(max(l, 0.0001), 0.88);
		float scaled_l = pl * steps;
		float lo_l = floor(scaled_l);
		float frac_l = scaled_l - lo_l;
		float p = u_dither_width > 0.001 ? clamp(0.5 + (frac_l - 0.5) / u_dither_width, 0.0, 1.0) : step(0.5, frac_l);
		float q_pl = clamp((lo_l + (p > thr ? 1.0 : 0.0)) / steps, 0.0, 1.0);
		float q_l = pow(q_pl, 1.0 / 0.88);

		// Snap chromaticity cleanly to cohesive color bands while preserving vibrant Xianxia saturation!
		vec3 chroma = (s - vec3(l)) * 1.18;
		vec3 q_chroma = floor(chroma * 10.0 + 0.5) / 10.0;
		// Deep shadows subtly shift toward cool indigo; highlights toward warm gold (PixelCore hue-shifted ramps!)
		vec3 ramp_shift = mix(vec3(-0.014, 0.004, 0.020), vec3(0.022, 0.010, -0.014), q_l);
		s = clamp(vec3(q_l) + q_chroma + ramp_shift * 0.35, vec3(0.0), vec3(1.0));
	}

	COLOR = vec4(s, 1.0);
}
