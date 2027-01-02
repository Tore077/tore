shader_type sky;
render_mode use_half_res_pass;
#include "res://world/common.gdshaderinc"
uniform sampler3D shape_map : repeat_enable, filter_linear;
uniform sampler3D fine_map : repeat_enable, filter_linear;
uniform vec3 sun = vec3(0., 1., 0.);
uniform vec3 moon = vec3(0., -1., 0.);
uniform float cover = .5;           // бұлттың көптігі
uniform float gloom = 0.;           // дауыл не тұман: аспан сұрланады
uniform vec3 gloom_col : source_color = vec3(.45, .48, .5);
uniform float grim = 0.;            // салқын бұлтты күн
uniform int steps = 30;
uniform float murk = 0.;            // қою тұман: аспан түгел осы түске боялады
uniform vec3 murk_col = vec3(.3);
uniform float dream = 0.;           // Жоқ қаланың аспаны
const float R0 = 6371e3, R1 = 6471e3; const vec3 BR = vec3(5.8e-6, 13.5e-6, 33.1e-6); const float BM = 9e-6; const vec3 BO = vec3(.65e-6, 1.88e-6, .085e-6);
const float CB = 1550., CT = 2850.;
vec2 ray_sphere(vec3 o, vec3 d, float r) { float b = dot(o, d), c = dot(o, o) - r * r, q = b * b - c; if (q < 0.) return vec2(1e9, -1e9); q = sqrt(q); return vec2(-b - q, -b + q); }
vec3 air(vec3 d, vec3 s, out vec3 tr) {
	vec3 o = vec3(0., R0 + 400., 0.); d.y = max(d.y, -.02); d = normalize(d); float t = ray_sphere(o, d, R1).y; vec2 g = ray_sphere(o, d, R0); if (g.x > 0.) t = min(t, g.x); float dt = t / 14.; float tp = 0.; vec2 od = vec2(0.); vec3 r = vec3(0.), m = vec3(0.); float mu = dot(d, s), pr = .0597 * (1. + mu * mu), gg = .76, pm = .1194 * (1. - gg * gg) * (1. + mu * mu) / ((2. + gg * gg) * pow(1. + gg * gg - 2. * gg * mu, 1.5));
	for (int i = 0; i < 14; i++) {
		float u = (float(i) + 1.) / 14.; float te = t * u * u * u; dt = te - tp; vec3 p = o + d * (tp + dt * .5); tp = te; float h = length(p) - R0; vec2 e = exp(-h / vec2(8e3, 1.2e3)) * dt; od += e; float ts = ray_sphere(p, s, R1).y, ds = ts / 4.; vec2 os = vec2(0.); bool lit = true;
		for (int j = 0; j < 4; j++) { vec3 q = p + s * (float(j) + .5) * ds; float k = length(q) - R0; if (k < -2e3) { lit = false; break; } os += exp(-max(k, 0.) / vec2(8e3, 1.2e3)) * ds; }
		if (lit) { vec3 a = exp(-(BR * (od.x + os.x) + BO * (od.x + os.x) + BM * 1.1 * (od.y + os.y))); r += a * e.x; m += a * e.y; }
	}
	tr = exp(-(BR + BO) * od.x - BM * 1.1 * od.y); return 20. * (r * BR * pr + m * BM * pm);
}
float weather(vec2 w) { vec2 p = w / 1900. + wind.xy * wind.w * .012; return vnoise(p) * .55 + vnoise(p * 2.3 + 7.) * .3 + vnoise(p * 5.1 + 3.) * .15; }
float dens(vec3 p, bool fine) {
	float h = (p.y - CB) / (CT - CB); if (h < 0. || h > 1.) return 0.; float n = weather(p.xz) + (cover - .5) * .55; float c = smoothstep(.40, .74, n); if (c <= 0.) return 0.;
	vec3 q = vec3(p.x, p.y * 1.2, p.z) / 5200. + vec3(wind.x, 0., wind.y) * wind.w * .004; float s = texture(shape_map, q.xzy).r; float top = mix(.28, 1., c); s = s * smoothstep(0., .10, h) * smoothstep(top, top * .45, h) - (1. - c) * .62 - .16;
	if (fine && s > 0.) s -= texture(fine_map, q.xzy * 7.3).r * .20 * (1. - s);
	return clamp(s * 2.2, 0., 1.);
}
// Түстің аспаны: көкжиегі ақшыл көгілдір, төбесі түнгі көк, баяу ағып жатқан жарық пен ірі жұлдыздар
vec3 dreamy(vec3 d) {
	float h = abs(d.y); vec2 p = d.xz / (h + .30); float t = wind.w; float n = vnoise(p * 1.3 + vec2(t * .015, 0.)), m = vnoise(p * 2.6 + n * 2.2 - vec2(0., t * .02)), k = vnoise(p * 6.5 + m * 2.4 + t * .015);
	vec3 c = mix(vec3(.085, .185, .245), vec3(.010, .017, .058), smoothstep(0., .50, h)); c += vec3(.030, .125, .150) * smoothstep(.42, .86, m * .68 + k * .32) * smoothstep(.02, .25, h) + vec3(.120, .050, .170) * smoothstep(.50, .92, n) * smoothstep(.0, .3, h) * .8;
	for (int i = 0; i < 3; i++) { float f = 26. * pow(2.1, float(i)); vec2 u = vec2(atan(d.z, d.x), asin(d.y)) * f; vec2 id = floor(u); float a = hash12(id + float(i) * 31.); vec2 o = fract(u) - .5 - (vec2(hash12(id + 3.), hash12(id + 9.)) - .5) * .55; float r = length(o * vec2(cos(asin(d.y)), 1.)); float tw = .6 + .4 * sin(t * (1. + a * 2.) + a * 40.); float s = step(.86 + .03 * float(i), a); c += vec3(.75, .88, 1.) * s * tw * (smoothstep(.10 / (1. + float(i) * .3), 0., r) * 1.5 + smoothstep(.42, 0., r) * .055); }
	return c;
}
void sky() {
	if (murk > .985 && dream <= 0. || dream >= 1. && AT_HALF_RES_PASS) { COLOR = dream >= 1. ? vec3(0.) : AT_HALF_RES_PASS ? vec3(0.) : murk_col * (1. + smoothstep(.0, 1., EYEDIR.y) * .25); ALPHA = 1.; }          // қою тұман: бұлт пен жұлдыз көрінбейді, есептемейміз
	else {
	vec3 d = EYEDIR, tr, trs; vec3 sc = air(d, sun, tr); vec3 night = vec3(.0035, .0055, .011) * (1. + .8 * (1. - clamp(d.y, 0., 1.)));
	float dn = clamp(sun.y * 6. + .5, 0., 1.), ml = clamp(moon.y * 4., 0., 1.) * (1. - dn);
	sc = mix(sc, vivid(sc, 1.42) * vec3(.94, 1.02, 1.06), clamp(sun.y * 4., 0., 1.));
	vec3 col = sc + night + vec3(.010, .014, .024) * ml;
	if (AT_HALF_RES_PASS) {
		vec4 c = vec4(0., 0., 0., 1.);
		if (d.y > .012 && POSITION.y < CB) {
			float t0 = (CB - POSITION.y) / d.y, t1 = (CT - POSITION.y) / d.y; float far = 34000.; if (t0 < far) {
				t1 = min(t1, t0 + 9000.); float n = float(steps), dt = (t1 - t0) / n, t = t0 + dt * hash12(FRAGCOORD.xy + fract(wind.w) * 61.); vec3 L = sun.y > -.06 ? sun : moon; vec3 lc, lh = normalize(vec3(L.x, max(L.y, .002), L.z)); air(lh, lh, lc); vec3 light = (sun.y > -.06 ? lc * 17. * smoothstep(-.06, .09, sun.y) : vec3(0.)) + vec3(.05, .07, .11) * ml; float mu = dot(d, L); float ph = mix(.0796 * (1. - .64) / pow(1.64 - 1.6 * mu, 1.5), .0796 * (1. - .06) / pow(1.06 + .5 * mu, 1.5), .55); vec3 amb = mix(sc, vec3(dot(sc, vec3(.33))), .4) * .9 + night * 2. + vec3(.10, .13, .17) * dn;
				for (int i = 0; i < steps && c.a > .02; i++) {
					vec3 p = POSITION + d * t; float q = dens(p, true);
					if (q > .001) {
						float od = 0.; float ls = 70.; vec3 pl = p; for (int j = 0; j < 4; j++) { pl += L * ls; od += dens(pl, false) * ls; ls *= 1.7; }
						float be = exp(-od * .011) * .8 + exp(-od * .0028) * .2; float hh = (p.y - CB) / (CT - CB); vec3 e = light * be * (ph * 5.2 + .06) * (1. - exp(-q * 9.)) + amb * (.35 + .65 * hh); float a = exp(-q * dt * .013); c.rgb += c.a * (1. - a) * e; c.a *= a;
					}
					t += dt;
				}
				float fade = smoothstep(far, 9000., t0) * smoothstep(.012, .07, d.y); c.rgb *= fade; c.a = mix(1., c.a, fade);
			}
		}
		COLOR = c.rgb; ALPHA = c.a;
	} else {
		if (!AT_CUBEMAP_PASS) {
			float m = dot(d, sun); col += vec3(1., .93, .82) * tr * smoothstep(.99994, .99998, m) * 220. * step(-.02, d.y);
			vec2 u = vec2(atan(d.z, d.x), asin(d.y)) * 160.; vec2 id = floor(u); float h = hash12(id); float st = smoothstep(.985, 1., h) * smoothstep(.35, .0, length(fract(u) - .5 + (vec2(hash12(id + 3.), hash12(id + 9.)) - .5) * .5)); float mw = smoothstep(.45, .0, abs(dot(d, normalize(vec3(.5, .35, -.79))))) * (vnoise(u * .06) * .6 + vnoise(u * .2) * .4); col += (vec3(st * (.4 + 2. * hash12(id + 5.))) + vec3(.012, .014, .022) * mw * mw * 3.) * (1. - dn) * smoothstep(-.02, .2, d.y);
			float mm = dot(d, moon); float disc = smoothstep(.99965, .99972, mm); col = mix(col, vec3(.75, .78, .85) * (.55 + .45 * vnoise(d.xy * 260.)) * 1.6, disc * (1. - dn)); col += vec3(.10, .13, .2) * pow(max(mm, 0.), 900.) * (1. - dn);
			vec4 c = HALF_RES_COLOR; col = col * c.a + c.rgb;
		} else { col = mix(col, vec3(dot(col, vec3(.33))) * 1.15, min(cover, 1.) * .35); col = mix(col, vec3(.52, .60, .70) * (.02 + .78 * dn) * mix(.55, 1.15, smoothstep(-.1, .9, d.y)), grim * .85); }
		col = mix(col, vec3(.58, .645, .72) * (.02 + .72 * dn), grim * (1. - smoothstep(.0, .22, d.y)) * .92);
		if (AT_CUBEMAP_PASS) { float low = smoothstep(.04, -.30, EYEDIR.y); col *= mix(vec3(1.), mix(vec3(.46, .42, .31), vec3(.27, .27, .24), grim), low); }          // астынан аспан емес, жер көрінеді: зат пен беттің астыңғы жағы күңгірт, сауытқа жер түседі
 COLOR = mix(mix(col, gloom_col * (.04 + .55 * dn), gloom * (1. - smoothstep(.0, .9, d.y) * .35)), murk_col * (1. + smoothstep(.0, 1., d.y) * .25), murk); if (dream > 0.) COLOR = mix(COLOR, dreamy(d), dream);
	}
	}
}
