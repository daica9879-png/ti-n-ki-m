shader_type sky;
uniform vec3 zenith : source_color = vec3(0.118,0.353,0.659);
uniform vec3 horizon : source_color = vec3(0.737,0.902,0.949);
uniform float u_cloud_blow = 0.0;
uniform float daylight = 1.0;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.101,0.119,0.137));
	q += dot(q,q.yzx + 34.7);
	return fract((q.x + q.y) * q.z);
}
float cloud_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0),vec2(1.0),fract(p));
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);
}
float cumulus(vec2 p) {
	float n = 0.0;
	float amp = 0.52;
	for (int i=0;i<5;i++) {
		n += cloud_noise(p) * amp;
		p = mat2(vec2(1.75,1.13),vec2(-1.13,1.75)) * p + 13.1;
		amp *= 0.5;
	}
	return n;
}
void sky() {
	float y = clamp(EYEDIR.y,0.0,1.0);
	vec2 p = EYEDIR.xz / (y + 0.18);
	vec2 uv = p * (1.4 - 0.53 * u_cloud_blow) + vec2(TIME * 0.009,0.0);
	float n = cumulus(uv) - 0.32 * u_cloud_blow * y;
	float rim = smoothstep(0.01,0.086,n - cumulus(uv + vec2(0.08,0.04)));
	vec3 sky_tint = mix(horizon,zenith,pow(y,0.62));
	vec3 clouds = mix(horizon * 0.77,vec3(1.0,0.98,0.93),smoothstep(0.42,0.72,n) * daylight);
	clouds += vec3(0.29,0.22,0.13) * rim * daylight;
	COLOR = mix(sky_tint,clouds,smoothstep(0.45,0.53,n) * smoothstep(0.0,0.16,y));
}
