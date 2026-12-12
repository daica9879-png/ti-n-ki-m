shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
uniform vec3 pigment : source_color;
uniform float u_written = 0.0;
uniform float fade = 1.0;
varying vec2 local;

void vertex() {
	local = VERTEX.xz;
}
float stroke(float x, float w) {
	return 1.0 - smoothstep(w,w + max(fwidth(x),0.002),abs(x));
}

void fragment() {
	float a = atan(local.y,local.x) / TAU + 0.5;
	float r = length(local);
	float s = (fract(a * 8.0 + 0.5) - 0.5) * TAU / 8.0;
	vec2 q = r * vec2(cos(s),sin(s));
	float border = max(stroke(r-0.96,0.009),stroke(r-0.90,0.004));
	float gate = stroke(r-0.856,0.033) * step(0.77,fract(a * 64.0));
	float star = max(stroke(q.x - 0.58 + q.y * 0.65,0.006),stroke(q.x - 0.58 - q.y * 0.65,0.006));
	float seal = stroke(abs(q.y) + abs(q.x - 0.67)*0.48 - 0.083,0.009);
	float rune = stroke(q.y,0.010) * step(0.36,q.x) * step(q.x,0.81);
	float ink = max(max(border,gate),max(max(star,seal),max(rune,stroke(r-0.33,0.006))));
	float written = smoothstep(a-0.04,a,u_written);
	ALBEDO = mix(vec3(0.024,0.049,0.12),mix(pigment,vec3(1.0,0.88,0.38),border*0.72),ink);
	EMISSION = pigment * ink * 0.34;
	ALPHA = written * fade * max(ink,0.32 * step(r,0.97) * step(0.32,r));
}
