shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D reflection : filter_linear, repeat_disable;
uniform sampler2D ripples : repeat_enable, filter_linear_mipmap;
varying vec3 pos;
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float hash21(vec2 p){
	vec3 q=fract(p.xyx*.1031);
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float cloud(vec2 p){
	vec2 cell=floor(p), t=fract(p);
	t=t*t*(3.-2.*t);
	return mix(mix(hash21(cell),hash21(cell+vec2(1.,0.)),t.x),
		mix(hash21(cell+vec2(0.,1.)),hash21(cell+vec2(1.)),t.x),t.y);
}
void fragment(){
	vec2 p=pos.xz;
	vec3 eye=normalize(CAMERA_POSITION_WORLD-pos);
	vec2 a=texture(ripples,p*.085+TIME*vec2(.017,-.014)).rg-.5;
	vec2 b=texture(ripples,p.yx*vec2(.19,.32)+TIME*vec2(-.024,.023)).rg-.5;
	vec2 wave=a+.55*b;
	float r=length(p*vec2(.82,1.));
	wave.y+=.09*sin(6.*r-TIME*2.)*exp(-abs(r-12.)*.45);
	vec2 uv=vec2(SCREEN_UV.x,1.-SCREEN_UV.y)+wave*vec2(.008,.023);
	vec4 mirror=texture(reflection,clamp(uv,vec2(.001),vec2(.999)));
	float fres=pow(1.-max(eye.y,0.),3.);
	float haze=smoothstep(22.,100.,r);
	vec3 lake=mix(vec3(.024,.064,.128),vec3(.14,.28,.45),fres+.38*haze);
	lake+=vec3(.03,.12,.095)*(1.-smoothstep(11.,17.,r));
	vec2 sky=eye.xz/max(.08,eye.y)*3.+wave*.18+vec2(TIME*.012,0.);
	float clouds=cloud(sky)*.52+cloud(sky*2.4)*.26+cloud(sky*5.)*.14+cloud(sky*12.)*.08;
	lake+=vec3(.03,.06,.105)+vec3(.14,.17,.22)*smoothstep(.49,.89,clouds);
	lake+=wave.y*.032;
	// The LDR viewport stores display colors. Decode before mixing with linear lake colors.
	mirror.rgb=pow(clamp(mirror.rgb,vec3(0.),vec3(1.)),vec3(2.2));
	if(!OUTPUT_IS_SRGB) mirror.rgb*=vec3(.35,.44,.51);
	vec3 c=mix(lake,mirror.rgb,clamp((.78+fres*.17)*mirror.a,0.,.98));
	c+=vec3(.72,.81,.9)*smoothstep(.31,.47,wave.x)*.46;
	if(OUTPUT_IS_SRGB) c=pow(max(c,vec3(0.)),vec3(.47));
	vec3 horizon=OUTPUT_IS_SRGB ? vec3(.82,.906,.95) : vec3(.42,.63,.72);
	ALBEDO=mix(c,horizon,smoothstep(55.,175.,r));
	ALPHA=mix(.88,1.,smoothstep(15.,23.,r));
}
