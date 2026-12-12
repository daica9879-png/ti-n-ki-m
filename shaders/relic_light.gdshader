shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 tint : source_color = vec3(0.1,0.85,1.0);
uniform float surge : hint_range(0.0,1.0);
uniform float reach = 1.6;
uniform float width = 0.11;
uniform float twist = 1.0;

// One mesh for the two silk filaments, their falloff, and orbiting four-point stars.
// UV2.x identifies the filament or star. All vertices stay in the socket basis.
void vertex() {
	float id = UV2.x;
	float t = UV.y;
	float h = t;
	float angle = id * 3.141593 + TIME * (2.4 + 0.5*twist) - h*8.8*twist;
	float radius = width * (0.42 + 0.75*sin(h*3.141593)) * (1.0+surge*0.45);
	vec3 local;
	if (id < 2.0) {
		float feather = (UV.x-0.5) * width * 1.31;
		vec2 radial = vec2(cos(angle),sin(angle));
		local = vec3(radial.x*radius,reach*h,radial.y*radius);
		local += vec3(radial.x,0.25,radial.y)*feather;
	} else {
		h = fract(id*0.618034+TIME*(0.32+0.088*sin(id)));
		float phase = angle*0.5+id*4.1;
		float r = width*(1.2+0.65*sin(id)+surge);
		local = vec3(cos(phase)*r,reach*h,sin(phase)*r);
		float s = (0.04+surge*0.045)*sin(h*3.141593)*(1.0+0.36*cos(phase*5.0));
		// Camera-facing offsets with a 3D orbit, anchored to the animated socket.
		vec3 offset = INV_VIEW_MATRIX[0].xyz*VERTEX.x + INV_VIEW_MATRIX[1].xyz*VERTEX.y*1.5;
		local += transpose(mat3(MODEL_MATRIX))*offset*s;
	}
	VERTEX = local;
}

void fragment() {
	float d = abs(UV.x-0.5)*2.0;
	float core = 1.0-smoothstep(0.035,0.155,d);
	float halo = pow(max(0.0,1.0-d),2.5);
	float wave = pow(max(0.0,cos(UV.y*6.28-TIME*4.2+UV2.x)),6.0);
	float opacity = (0.87*core+0.45*halo)*smoothstep(0.0,0.12,UV.y)*(1.0-smoothstep(0.81,1.0,UV.y));
	if (UV2.x >= 2.0) {
		vec2 p = abs(UV*2.0-1.0);
		float star = sqrt(p.x)+sqrt(p.y);
		core = 1.0-smoothstep(0.46,0.9,star);
		opacity = core+0.45*max(0.0,1.0-star*0.66);
	}
	vec3 col = mix(tint,vec3(1.0,0.92,0.64),core*(0.25+wave*0.56));
	ALBEDO = col*(1.05+wave*0.38+surge*0.7);
	ALPHA = min(1.0,opacity*(0.81+surge*0.52));
}
