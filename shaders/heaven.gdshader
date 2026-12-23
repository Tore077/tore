shader_type sky;
// Шынайы аспан: бұлт, күн және көкжиекті қоршаған дауыл қабырғасы.
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform vec3 sun_dir = vec3(0.6, 0.2, 0.5);
uniform vec3 zenith : source_color = vec3(0.16, 0.27, 0.42);
uniform vec3 low : source_color = vec3(0.72, 0.70, 0.68);
uniform vec3 warm : source_color = vec3(1.0, 0.70, 0.45);
uniform float cover = 0.5;       // бұлттың қалыңдығы
uniform float storm = 1.0;       // қабырғаның биіктігі
uniform vec3 storm_from = vec3(0.0, 0.0, 1.0);
uniform float ring = 0.35;       // басқа жақтағы биіктігі
uniform float stars = 0.0;
uniform float flash = 0.0;

float hash(float n) { return fract(sin(n) * 43758.5453); }

float heap(vec2 p) {
	return texture(clouds, p).r * 0.62 + texture(clouds, p * 2.0 + 0.3).g * 0.28 + texture(clouds, p * 5.0 + 0.7).g * 0.10;
}

void sky() {
	vec3 d = EYEDIR;
	float h = max(d.y, 0.0);
	vec3 s = normalize(sun_dir);
	float m = max(dot(d, s), 0.0);
	vec3 c = mix(low, zenith, pow(h, 0.45));
	c = mix(c, warm, pow(m, 5.0) * 0.55 * smoothstep(0.75, 0.0, h) + pow(m, 40.0) * 0.4);
	vec3 g = floor(d * 260.0);
	c += vec3(0.8, 0.86, 1.0) * step(0.9984, hash(dot(g, vec3(12.9, 78.2, 37.7)))) * stars * smoothstep(0.05, 0.4, h);
	if (d.y > 0.01) {
		vec2 q = d.xz / (d.y + 0.16) * 0.11;
		float a = texture(clouds, q + TIME * 0.0012).r * 0.62 + texture(clouds, q * 2.7 - TIME * 0.0016).g * 0.38;
		float lit = texture(clouds, q + s.xz * 0.02 + TIME * 0.0012).r * 0.62 + texture(clouds, q * 2.7 + s.xz * 0.04 - TIME * 0.0016).g * 0.38;
		float body = smoothstep(1.0 - cover, 1.25 - cover * 0.7, a + 0.14);
		vec3 shade = mix(low * 0.62, warm * 0.35 + low * 0.95, clamp(0.5 + (a - lit) * 7.0, 0.0, 1.0));
		c = mix(c, shade + warm * pow(m, 6.0) * 0.5, body * smoothstep(0.01, 0.14, h) * 0.92);
	}
	c += warm * (smoothstep(0.99925, 0.9997, m) * 9.0 + pow(m, 220.0) * 0.6) * (1.0 - stars);
	// Дауыл қабырғасы
	float an = atan(d.x, d.z);
	float to = dot(normalize(d.xz + 0.0001), normalize(storm_from.xz)) * 0.5 + 0.5;
	float top = storm * mix(ring, 1.0, smoothstep(0.35, 0.95, to)) * 0.34;
	vec2 w = vec2(an / PI, d.y * 0.62 - 0.02);
	vec2 flow = vec2(TIME * 0.0011, -TIME * 0.0005);
	float b1 = texture(clouds, w + flow).r;
	float edge = top * (0.35 + 1.25 * b1 + 0.22 * texture(clouds, w * 4.0 + flow * 2.0).g);
	float in_wall = smoothstep(edge, edge - 0.02 - top * 0.10, d.y);
	float puffy = heap(w + flow);
	float side = heap(w + flow + vec2(sign(sin(atan(s.x, s.z) - an)) * 0.010, 0.016));
	float lit = clamp(0.5 + (puffy - side) * 4.6, 0.0, 1.0);
	float high = smoothstep(edge - top * 0.8, edge, d.y);
	vec3 dark = mix(vec3(0.07, 0.085, 0.105), low * 0.42, 0.25 + 0.45 * high);
	vec3 bright = mix(low * 0.42 + vec3(0.02, 0.025, 0.03), low * 0.85 + warm * 0.12 + warm * pow(m, 3.0) * 0.4, high);
	dark = mix(dark, bright, lit * lit * (0.35 + 0.65 * smoothstep(0.35, 0.7, puffy)));
	dark = mix(dark, low * 0.55, smoothstep(0.05, 0.0, d.y) * 0.6);
	// Найзағай қабырғаның ішін жарқ еткізеді
	float beat = floor(TIME * 0.45);
	float at = (hash(beat) - 0.5) * 6.28;
	float pulse = step(0.45, hash(beat + 7.0)) * exp(-fract(TIME * 0.45) * 9.0) * (0.6 + 0.4 * sin(TIME * 60.0));
	float gap = abs(atan(sin(an - at), cos(an - at)));
	dark += vec3(0.62, 0.72, 1.0) * (pulse * exp(-gap * 5.0) * 0.9 * step(0.01, storm) + flash) * smoothstep(0.25, 0.8, puffy);
	c = mix(c, dark, in_wall * step(0.001, storm));
	if (d.y < 0.0) { c = mix(c, low * 0.35, smoothstep(0.0, -0.12, d.y)); }
	COLOR = c;
}
