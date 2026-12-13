shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform vec3 foliage : source_color;
varying vec3 p;
varying float level;
void vertex() {
	// Break the repeated silhouette without increasing the triangle budget.
	if (UV.x < .5) {
		float seed = dot(MODEL_MATRIX[3].xz,vec2(.83,.51));
		VERTEX.xz *= 1.0+.19*sin(dot(VERTEX.xz,vec2(3.1,2.3))+seed);
		VERTEX.y += .34*cos(seed+VERTEX.x*2.7+VERTEX.z);
	}
	p = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	level = VERTEX.y;
	VERTEX.xz += vec2(0.12,0.057)*sin(TIME*1.6+p.x*0.42+p.z*0.54)*smoothstep(2.0,7.0,level);
}
void fragment() {
	vec3 cell = floor(p*vec3(3.8,6.5,3.8));
	float dab = fract(sin(dot(cell,vec3(1.35,4.2,6.3)))*412.4);
	float sun = smoothstep(2.3,8.8,level+dab*1.23);
	vec3 leaves = mix(foliage*0.48+vec3(0.01,0.03,0.065),foliage*1.14,sun);
	leaves *= 0.78+0.24*dab;
	ALBEDO = mix(leaves,vec3(0.13,0.076,0.042),UV.x);
	EMISSION = ALBEDO*0.18;
	NORMAL = normalize(NORMAL*(FRONT_FACING ? 1.0 : -1.0)+(VIEW_MATRIX*vec4(0.0,1.2,0.0,0.0)).xyz);
}
