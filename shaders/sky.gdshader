shader_type sky;
uniform vec3 moon_dir = vec3(0.35, 0.32, -0.88);

float hash(vec3 p) { return fract(sin(dot(p, vec3(12.9, 78.2, 37.7))) * 43758.5); }

void sky() {
	vec3 d = EYEDIR;
	float h = clamp(d.y, 0.0, 1.0);
	vec3 c = mix(vec3(0.17, 0.24, 0.42), vec3(0.025, 0.035, 0.12), pow(h, 0.45));
	vec3 g = floor(d * 150.0);
	float s = step(0.9975, hash(g)) * smoothstep(0.08, 0.35, h);
	c += vec3(0.8, 0.88, 1.0) * s * (0.5 + 0.5 * sin(TIME * 2.0 + hash(g + 3.0) * 40.0));
	float a = d.x / (d.y + 0.35);
	float band = sin(a * 2.2 + sin(d.z * 3.0 + TIME * 0.12) * 1.3 + TIME * 0.08);
	float veil = pow(max(band, 0.0), 5.0) * smoothstep(0.12, 0.4, h) * smoothstep(0.95, 0.4, h);
	c += mix(vec3(0.05, 0.55, 0.42), vec3(0.4, 0.2, 0.6), h) * veil * 0.45;
	float m = dot(d, normalize(moon_dir));
	c += vec3(0.95, 0.93, 0.82) * smoothstep(0.9972, 0.9978, m) * 1.1;
	c += vec3(0.35, 0.42, 0.6) * pow(max(m, 0.0), 60.0) * 0.5;
	COLOR = c;
}
