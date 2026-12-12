shader_type spatial;
render_mode unshaded, fog_disabled;
uniform vec4 pigment : source_color;

void fragment() {
	vec3 n = normalize(NORMAL);
	float diffuse = dot(n, normalize(vec3(-0.5, 0.8, 0.4)));
	float band = 0.27 + 0.38 * smoothstep(-0.2, -0.12, diffuse) + 0.36 * smoothstep(0.55, 0.63, diffuse);
	float rim = pow(1.0 - abs(dot(n, VIEW)), 3.5);
	ALBEDO = pigment.rgb * band + mix(pigment.rgb, vec3(1.0), 0.45) * rim * 0.62;
}
