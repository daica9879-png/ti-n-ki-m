shader_type spatial;
render_mode cull_disabled;

// Coarse far terrain. Inside the streamed square around the player it drops
// below the detailed tiles so the two never fight. From altitude it reads as
// woods and meadows: dark clumps of forest over the province tint, speckled
// with single crowns so the join with the detailed tiles is not a clean edge.
uniform vec2 hole_center;
uniform float hole_half = 250.0;
uniform float sink = 26.0;

varying vec3 v_world;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

float noise2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 d = abs(w.xz - hole_center);
	if (max(d.x, d.y) < hole_half) {
		VERTEX.y -= sink;
	}
	v_world = w;
}

void fragment() {
	vec2 p = v_world.xz;
	float woods = noise2d(p * 0.006) * 0.6 + noise2d(p * 0.018) * 0.4;
	float forest = smoothstep(0.42, 0.62, woods);
	float crowns = step(0.72, noise2d(p * 0.16)) * (0.5 + 0.5 * forest);
	float sunlit = noise2d(p * 0.0025);
	vec3 col = COLOR.rgb * mix(0.92, 1.1, sunlit);
	vec3 dark = COLOR.rgb * vec3(0.55, 0.68, 0.6);
	col = mix(col, dark, forest * 0.7 + crowns * 0.35);
	// Vertex alpha marks open land; water and snow keep their own tone.
	ALBEDO = mix(COLOR.rgb, col, COLOR.a);
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
