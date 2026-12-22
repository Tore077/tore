shader_type sky;
uniform vec3 moon_dir = vec3(0.35, 0.32, -0.88);
uniform vec3 sun_dir = vec3(0.8, 0.2, 0.2);
uniform float day = 0.0;
uniform float dusk = 0.0;

float hash(vec3 p) { return fract(sin(dot(p, vec3(12.9, 78.2, 37.7))) * 43758.5); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	float a = hash(vec3(i, 1.0)); float b = hash(vec3(i + vec2(1, 0), 1.0));
	float c = hash(vec3(i + vec2(0, 1), 1.0)); float d = hash(vec3(i + vec2(1, 1), 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void sky() {
	vec3 d = EYEDIR;
	float h = clamp(d.y, 0.0, 1.0);
	float s = max(dot(d, normalize(sun_dir)), 0.0);
	vec3 night = mix(vec3(0.10, 0.16, 0.33), vec3(0.012, 0.02, 0.075), pow(h, 0.45));
	vec3 noon = mix(vec3(0.62, 0.74, 0.88), vec3(0.16, 0.34, 0.66), pow(h, 0.5));
	vec3 glow = mix(vec3(0.98, 0.52, 0.28), vec3(0.24, 0.22, 0.46), pow(h, 0.42));
	vec3 c = mix(night, noon, day);
	c = mix(c, glow, dusk * (0.35 + 0.65 * pow(s, 1.5)));
	float dark = (1.0 - day) * (1.0 - dusk * 0.7);
	vec3 g = floor(d * 170.0);
	float st = step(0.9972, hash(g)) * smoothstep(0.05, 0.3, h);
	c += vec3(0.8, 0.88, 1.0) * st * (0.6 + 0.4 * sin(TIME * 2.0 + hash(g + 3.0) * 40.0)) * dark;
	float a = d.x / (d.y + 0.35);
	float band = sin(a * 2.2 + sin(d.z * 3.0 + TIME * 0.12) * 1.3 + TIME * 0.08);
	float veil = pow(max(band, 0.0), 4.0) * smoothstep(0.1, 0.4, h) * smoothstep(0.98, 0.4, h);
	veil *= 0.6 + 0.4 * sin(a * 40.0 + TIME);
	c += mix(vec3(0.05, 0.6, 0.42), vec3(0.42, 0.2, 0.62), h) * veil * 0.6 * dark;
	if (h > 0.02) {
		vec2 q = d.xz / (h + 0.18) * 1.6 + TIME * 0.006;
		float n = noise(q) * 0.55 + noise(q * 2.3) * 0.28 + noise(q * 5.1) * 0.17;
		float cl = smoothstep(0.52, 0.82, n) * smoothstep(0.02, 0.22, h);
		vec3 cc = mix(mix(vec3(0.10, 0.14, 0.26), vec3(0.94, 0.96, 1.0), day), vec3(1.0, 0.56, 0.38), dusk * 0.8);
		c = mix(c, cc, cl * 0.62);
	}
	float m = dot(d, normalize(moon_dir));
	c += vec3(0.95, 0.93, 0.82) * smoothstep(0.9972, 0.9978, m) * 1.2 * dark;
	c += vec3(0.35, 0.42, 0.6) * pow(max(m, 0.0), 60.0) * 0.5 * dark;
	c += vec3(1.0, 0.86, 0.6) * (smoothstep(0.9985, 0.9992, s) * 3.0 + pow(s, 90.0) * 0.5) * max(day, dusk);
	COLOR = c;
}
