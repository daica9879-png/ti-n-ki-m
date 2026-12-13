shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley;

// Red-crowned cranes circling Thiên Giới and the carrion crows over Ma Giới.
// The wing beat bends vertices by their distance from the body axis; each
// MultiMesh instance carries its own phase in INSTANCE_CUSTOM.x.

uniform float beat = 5.0;
uniform float sweep = 0.75;
uniform vec3 tint : source_color = vec3(1.0);
// Self-glow for the phoenix and the ember-eyed bats; 0 for plain birds.
uniform float glow = 0.0;

void vertex() {
	float span = max(abs(VERTEX.x) - 0.22, 0.0);
	float flap = sin(TIME * beat + INSTANCE_CUSTOM.x * 6.2831);
	VERTEX.y += flap * span * sweep;
	VERTEX.x *= 1.0 - abs(flap) * 0.08;
}

void fragment() {
	ALBEDO = COLOR.rgb * tint;
	ROUGHNESS = 0.8;
	EMISSION = COLOR.rgb * tint * glow;
}
