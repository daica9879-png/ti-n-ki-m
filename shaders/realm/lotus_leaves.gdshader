shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
uniform sampler2D pigment : source_color, filter_linear_mipmap;
uniform sampler2D relief : hint_normal, filter_linear_mipmap;
uniform sampler2D grain : filter_linear_mipmap;
uniform sampler2D light_map : source_color, filter_linear_mipmap;
void vertex(){
	vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float gust=sin(dot(w.xz,vec2(.6,.25))+TIME*1.6)+.25*sin(TIME*4.+w.z*3.);
	VERTEX.x+=gust*max(0.,VERTEX.y)*.08;
	NORMAL=normalize(NORMAL+vec3(0.,1.26,0.));
}
void fragment(){
	vec3 leaf=texture(pigment,UV).rgb*COLOR.rgb*vec3(.76,.82,.81);
	ALBEDO=leaf;
	ROUGHNESS=texture(grain,UV).r;
	NORMAL_MAP=texture(relief,UV).rgb;
	NORMAL_MAP_DEPTH=.23;
	BACKLIGHT=leaf*vec3(.78,.92,.39);
	EMISSION=leaf*.14+texture(light_map,UV).rgb;
}
