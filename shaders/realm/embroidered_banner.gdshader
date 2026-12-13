shader_type spatial;
render_mode cull_disabled;
uniform sampler2D cloth : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D thread : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D trim : source_color, repeat_enable, filter_linear_mipmap;
void vertex(){
	float x = max(0.0,VERTEX.x-0.06);
	VERTEX.z += x * (0.13*sin(4.5*x-3.1*TIME+MODEL_MATRIX[3].x)+0.05*sin(VERTEX.y*4.0+TIME*5.5));
	VERTEX.y -= 0.06*x*x;
}
void fragment(){
	ALBEDO = texture(cloth,UV).rgb * COLOR.rgb;
	NORMAL_MAP = texture(thread,UV).rgb;
	ROUGHNESS = texture(grain,UV).r;
	EMISSION = texture(trim,UV).rgb;
}
