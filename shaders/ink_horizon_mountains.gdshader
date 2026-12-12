shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform vec3 pigment : source_color;
uniform float layer_index;
uniform vec3 mist : source_color = vec3(0.76,0.89,0.91);
varying float height;

void vertex() {
	// Measure elevation, independent of CylinderMesh's cap UV packing.
	float radius = max(1.0,length(VERTEX.xz));
	height = ((MODEL_MATRIX*vec4(VERTEX,1.0)).y / radius + 0.092) / (0.24+0.115*layer_index);
}

float ridge(float a) {
	float foot = 0.26 + 0.11*sin(5.0*a) + 0.075*sin(11.0*a);
	float cluster = sin(13.0*a + 0.86*sin(7.0*a)) + 0.58*sin(23.0*a);
	float towers = smoothstep(-0.16,0.69,cluster) * (0.22+0.13*abs(cos(6.0*a)));
	float shelf = smoothstep(0.1,0.92,sin(29.0*a+sin(17.0*a))) * 0.12;
	float crags = sin(83.0*a)*0.019 + sin(171.0*a)*0.013 + sin(463.0*a)*0.006;
	return 0.14 + foot + towers + shelf + crags;
}

void fragment() {
	float a = UV.x * TAU + layer_index * 1.41;
	float top = ridge(a);
	if (height > top) { discard; }
	float ink = sin(78.0*a+height*2.5) + sin(152.0*a-height*3.0) + 0.6*sin(320.0*a);
	float facet = smoothstep(-0.04,0.05,ridge(a+0.023)-top);
	float haze = 1.0-smoothstep(-0.24,top,height + 0.025*ink);
	vec3 rock = pigment*(0.80+0.20*facet+0.024*ink);
	vec3 fog = mist*(0.68+0.07*layer_index);
	ALBEDO = mix(rock,fog,haze*0.85);
}
