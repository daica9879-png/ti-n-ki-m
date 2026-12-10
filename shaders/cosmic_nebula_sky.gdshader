shader_type sky;
// 360° Cosmic Nebula Skybox Shader for 2.5D-on-3D Outer-Space Battlefield!
// Maps Nano Banana 3 sky_cosmic_nebula.png smoothly across BOTH upper sky AND
// the lower-horizon/nadir void visible from an angled 2.5D top-down camera,
// plus layered crisp twinkling starfields so deep space feels vast & breathtaking!

uniform sampler2D nebula_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float energy = 1.45;
uniform float rot_speed = 0.004;

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

void sky() {
	vec3 d = normalize(EYEDIR);
	// Equirectangular U (wrapping 360 with slow cosmic drift)
	float u = fract(atan(d.z, d.x) / (2.0 * PI) + 0.5 + TIME * rot_speed);
	// Remap vertical V so the sweeping Milky Way & nebulae center right around the 2.5D camera look band (d.y in -0.65..+0.35)!
	float v_shifted = clamp(0.5 - (d.y + 0.24) * 0.62, 0.02, 0.98);
	vec3 neb = texture(nebula_tex, vec2(u, v_shifted)).rgb;

	// Second faint counter-drifting deep parallax nebula layer for vast depth
	float u2 = fract(u * 1.0 + 0.37 - TIME * rot_speed * 0.4);
	float v2 = clamp(0.5 - (d.y + 0.10) * 0.55, 0.02, 0.98);
	vec3 neb2 = texture(nebula_tex, vec2(u2, v2)).rgb * vec3(0.45, 0.52, 0.85);

	// Crisp procedural pinpoint starfield layered cleanly over the nebula!
	vec3 cell = floor(d * 210.0);
	float s = hash31(cell);
	float star = smoothstep(0.992, 0.9995, s) * (0.65 + 0.35 * sin(TIME * 2.4 + s * 60.0));
	vec3 star_col = mix(vec3(0.75, 0.88, 1.0), vec3(1.0, 0.92, 0.72), fract(s * 17.3));

	vec3 final_col = (neb * 0.88 + neb2 * 0.30) * energy + star_col * star * 1.9;
	COLOR = final_col;
}
