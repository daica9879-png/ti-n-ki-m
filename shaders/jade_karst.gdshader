shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D lichen : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 crown : source_color;
varying vec3 world;
varying vec3 axis;
void vertex() {
	world = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	axis = MODEL_NORMAL_MATRIX*NORMAL;
}
void fragment() {
	vec3 n = normalize(axis);
	vec3 w = pow(abs(n),vec3(5.0));
	w /= max(dot(w,vec3(1.0)),0.001);
	vec3 p = world*vec3(0.084,0.124,0.084);
	vec3 face = texture(stone,p.zy).rgb*w.x + texture(stone,p.xz).rgb*w.y + texture(stone,p.xy).rgb*w.z;
	float grain = texture(lichen,world.xz*0.23+world.y*0.056).g;
	float layer = sin(world.y*2.7+world.x*0.56+sin(world.z*0.54)+grain*1.2);
	float moss = smoothstep(0.31,0.79,n.y+grain*0.37);
	vec3 shale = mix(face*vec3(0.87,1.02,1.21),vec3(0.09,0.16,0.24),0.28);
	ALBEDO = mix(shale*(0.87+layer*0.13),crown*(0.53+grain),moss);
	float vein = (1.0-smoothstep(0.01,0.07,abs(layer)))*smoothstep(0.49,0.76,grain);
	EMISSION = vec3(0.04,0.52,0.38)*vein;
	ROUGHNESS = 0.93;
}
