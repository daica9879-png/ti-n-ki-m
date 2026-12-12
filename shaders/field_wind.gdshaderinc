global uniform vec4 u_push_0;
global uniform vec4 u_push_1;
global uniform vec4 u_push_2;
global uniform vec4 u_push_3;

vec2 gust_at(vec2 p, vec4 source) {
	vec2 d = p - source.xy;
	return d / max(0.08,length(d)) * (1.0 - smoothstep(0.0,max(0.01,source.z),length(d))) * source.w;
}

vec2 displacement(vec2 p) {
	return gust_at(p,u_push_0) + gust_at(p,u_push_1) + gust_at(p,u_push_2) + gust_at(p,u_push_3);
}
