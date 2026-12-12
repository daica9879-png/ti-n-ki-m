shader_type spatial;
render_mode unshaded, fog_disabled;
uniform vec4 pigment : source_color;

void fragment() {
	vec3 n = normalize(NORMAL);
	float diffuse = dot(n, normalize(vec3(-0.5, 0.8, 0.4)));
	float band = 0.27 + 0.38 * smoothstep(-0.2, -0.12, diffuse) + 0.36 * smoothstep(0.55, 0.63, diffuse);
	float rim = pow(1.0 - abs(dot(n, VIEW)), 3.5);
	vec3 face = pigment.rgb * band + mix(pigment.rgb,vec3(1.0),0.26) * rim * 0.46;
	ALBEDO = mix(face,vec3(0.012,0.026,0.088),smoothstep(0.52,0.82,rim));
	EMISSION = pigment.rgb * smoothstep(0.26,0.45,rim) * (1.0-smoothstep(0.45,0.63,rim)) * 0.30;
}
