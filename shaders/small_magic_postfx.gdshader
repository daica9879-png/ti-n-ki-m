shader_type canvas_item;
render_mode unshaded;
#ifdef GL_WORLD_FRAME
uniform sampler2D screen_texture : repeat_disable, filter_linear;
#else
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
#endif
uniform vec2 center;
uniform vec3 ink;
uniform vec3 paper;
uniform float impact;
uniform float phase;
uniform float cleave;
uniform float u_lens;
uniform float domain;
void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 aspect = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x,1.0);
	vec2 p = (uv-center)*aspect;
	float r = length(p);
	vec2 d = p / max(0.0001,r);
	float wave = exp(-94.0 * abs(r-0.06-phase*0.92)) * (1.0-phase);
	float line = dot(p,vec2(0.53,0.848));
	float cut = cleave * pow(1.0-phase,4.0);
	uv += (d * (0.021 * wave - u_lens * r * exp(-6.0*r) * (1.0-phase)) +
		sign(line)*cut*vec2(0.027,-0.017)) / aspect;
	vec3 src = texture(screen_texture,uv).rgb;
	float l = dot(src,vec3(0.26,0.62,0.12));
	float warm = smoothstep(0.05,0.27,src.r-max(src.b,src.g*0.54));
	vec3 col = mix(src,vec3(0.60,0.77,1.0)*l,(1.0-warm)*domain);
	float edge = smoothstep(0.052,0.21,fwidth(l));
	float shape = smoothstep(0.49,0.525,l + (0.28-r)*0.13);
	vec3 print_col = mix(ink,paper,shape*(1.0-edge));
	col = mix(col,print_col,impact);
	col = mix(col,paper,max(wave*0.38,cut*(1.0-smoothstep(0.001,0.006,abs(line)))));
	COLOR = vec4(col,1.0);
}
