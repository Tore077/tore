shader_type spatial;
render_mode cull_back, depth_draw_opaque;
#include "res://world/common.gdshaderinc"
#include "res://world/photo.gdshaderinc"
uniform sampler2D height_map : filter_nearest, repeat_disable;
uniform sampler2D normal_map : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D color_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D m1_map : filter_linear_mipmap, repeat_disable;
uniform sampler2D m2_map : filter_linear_mipmap, repeat_disable;
uniform sampler2D light_map : filter_linear, repeat_disable;
uniform sampler2D misc_map : filter_linear, repeat_disable;
uniform float forest_far = 2600.; uniform vec4 bare = vec4(0., 0., 1., 0.);          // bare: үңгір едені (x, z, радиус, күші): шөптің орнына топырақ
varying vec3 wp;
varying float near_;
varying vec4 keep;                  // x күн, y жылтырдың күші, z сәуле өткізу, w жылтыр
varying float dap_; varying float lawn_;                // шөп: жылтырамайды, күнге қарсы қарағанда жарық өткізеді

float texel(ivec2 p) { vec4 t = texelFetch(height_map, clamp(p, ivec2(0), ivec2(6599, 3199)), 0); return (t.r + t.a * 256.) * 255. / 32. - 256.; }
float height(vec2 w) { vec2 q = (w + WORLD * .5) / 5. - .5; vec2 f = fract(q); ivec2 i = ivec2(floor(q)); return mix(mix(texel(i), texel(i + ivec2(1, 0)), f.x), mix(texel(i + ivec2(0, 1)), texel(i + ivec2(1, 1)), f.x), f.y); }

void vertex() {
	vec2 g = VERTEX.xz * 64.; float s = MODEL_MATRIX[0][0];
	vec2 w = (MODEL_MATRIX * vec4(VERTEX, 1.)).xz; float d = distance(CAMERA_POSITION_WORLD, vec3(w.x, height(w), w.y));
	float m = clamp((d - INSTANCE_CUSTOM.x) / (INSTANCE_CUSTOM.y - INSTANCE_CUSTOM.x), 0., 1.);
	g -= fract(g * .5) * 2. * m; w = vec2(MODEL_MATRIX[3][0], MODEL_MATRIX[3][2]) + g / 64. * s;
	wp = vec3(w.x, height(w), w.y); near_ = d;
	VERTEX = vec3(g.x / 64., wp.y, g.y / 64.); NORMAL = vec3(0., 1., 0.);
}

float tuft(vec2 p) { return vnoise(p * 1.9) * .55 + vnoise(p * .62 + 4.) * .45; }          // шөптің түбі: алыстан да кедір-бұдыр
// Бір материал қосу. C: түсі (орташасына қатысты), M: нормаль xy, көлеңке, биіктік. Биік жері басым шығады: тас арасынан шөп, құм арасынан қиыршық көрінеді.
// Фото қайталанғаны білінбеуі үшін екінші рет бұрып, жылжытып алынады да, шуға қарай ауысады.
void lay(inout vec3 C, inout vec4 M, inout float s, int l, vec2 p, vec2 px, vec2 py, float size, float w) {
	float k = smoothstep(.42, .58, vnoise(p / (size * 1.9) + float(l) * 7.3)); vec4 c = vec4(0.), n = vec4(0.); mat2 R = mat2(vec2(.54, .84), vec2(-.84, .54)) * .87;
	if (k < .999) { c += prel(l, p / size, px / size, py / size) * (1. - k); n += pnrm(l, p / size, px / size, py / size) * (1. - k); }
	if (k > .001) { vec2 q = R * p / size + .37; c += prel(l, q, R * px / size, R * py / size) * k; vec4 z = pnrm(l, q, R * px / size, R * py / size); z.xy = z.xy * R / .87; n += z * k; }
	float e = w * (.06 + c.a * c.a * c.a * 1.6); C += c.rgb * e; M += vec4(n.xyz, c.a) * e; s += e;
}
// Тік қабырға: үш жақтан. Қайтарады: түсі мен биіктігі; d: нормальдің ауытқуы, ao: көлеңке
vec4 wall(int l, vec3 q, vec3 qx, vec3 qy, vec3 k, inout vec3 d, inout float ao, float bump) {
	vec4 c = vec4(0.); vec3 e = vec3(0.); float o = 0.;
	if (k.x > .03) { vec2 f = vec2(1., -1.); c += prel(l, q.zy * f, qx.zy * f, qy.zy * f) * k.x; vec4 n = pnrm(l, q.zy * f, qx.zy * f, qy.zy * f); e += vec3(0., -n.y, n.x) * k.x; o += n.z * k.x; }
	if (k.y > .03) { c += prel(l, q.xz, qx.xz, qy.xz) * k.y; vec4 n = pnrm(l, q.xz, qx.xz, qy.xz); e += vec3(n.x, 0., n.y) * k.y; o += n.z * k.y; }
	if (k.z > .03) { vec2 f = vec2(1., -1.); c += prel(l, q.xy * f, qx.xy * f, qy.xy * f) * k.z; vec4 n = pnrm(l, q.xy * f, qx.xy * f, qy.xy * f); e += vec3(n.x, -n.y, 0.) * k.z; o += n.z * k.z; }
	d += e * bump; ao *= o; return c;
}

void fragment() {
	vec2 uv = world_uv(wp.xz); vec4 a = texture(m1_map, uv), b = texture(m2_map, uv); vec3 col = texture(color_map, uv).rgb; vec4 lm = texture(light_map, uv); vec4 mi = texture(misc_map, uv);
	vec2 nn = texture(normal_map, uv).rg * 2. - 1.; vec3 n = vec3(nn.x, sqrt(max(.02, 1. - dot(nn, nn))), nn.y); n = normalize(n);
	float dist = near_; float dt = 1. - smoothstep(60., 420., dist), mid = 1. - smoothstep(500., 3600., dist);
	float rock = clamp(a.r * 1.15 + smoothstep(.80, .66, n.y) * .8, 0., 1.), snow = a.a, sand = a.b, grass = a.g, wood = b.r, lava = b.b, glass = b.a;
	float den = bare.w * smoothstep(bare.z, bare.z * .72, distance(wp.xz, bare.xy) + (vnoise(wp.xz / 2.7) - .5) * 5.); grass *= 1. - den; wood *= 1. - den; col = mix(col, vec3(.115, .085, .060) * (.75 + vnoise(wp.xz / 1.9) * .5), den);
	vec2 p = wp.xz, px = dFdx(p), py = dFdy(p); vec3 pk = patches(p); float pw = vnoise(p / 5.2 + 9.), pv = vnoise(p / 13.) * .5 + vnoise(p / 37. + 5.) * .5; bool ash = mi.a > .5 && col.r < .1;
	float stony = sand * (1. - smoothstep(2.1, 2.8, col.r / max(col.b, .01))) * smoothstep(4., 9., wp.y); sand -= stony;          // шөлдің құмы құм болып қалады, жасыл жердегі «құм» шын мәнінде қиыршық тас
	rock = max(rock, clamp(1. - grass - snow, 0., 1.) * smoothstep(.93, .81, n.y) * .90);          // жалаң еңіс: сурет үстінен созылып жағылмасын, тас болып үш жақтан салынсын
	float gm = grass * (1. - rock) * (1. - snow), soil = pk.z * gm * (1. - wood);
	// картадағы бояу: шөптің жасылы, құрғақ және қою алқаптары
	col = vivid(lush(col, .55 * gm), mix(1.10, 1.04, rock)) * 1.02; col = mead(col, pk, gm * mix(.35, 1., mid)); col = mix(col, vec3(.150, .102, .060), soil * .75 * dt); col = mix(col, vec3(.135, .090, .048), wood * gm * dt * .60);
	// жақын төсеніш: әр материал өз салмағымен, фотодан
	vec3 C = vec3(0.); vec4 M = vec4(0.); float s = 0.; float left = clamp(1. - grass - sand - snow, 0., 1.);
	if (dist < 700.) {
		float gr = grass * (1. - wood * .9); if (gr > .02) { lay(C, M, s, 0, p, px, py, 2.6, gr * (1. - pk.y * .8) * (1. - pk.x * .75) * (1. - pk.z) + .001); if (pk.y * gr > .05) lay(C, M, s, 1, p, px, py, 2.2, gr * pk.y); if (pk.x * gr > .05) lay(C, M, s, 2, p, px, py, 2.4, gr * pk.x * .9); if (pk.z * gr > .05) lay(C, M, s, 4, p, px, py, 2.1, gr * pk.z * 1.4); }
		if (wood * grass > .02) lay(C, M, s, 3, p, px, py, 3., wood * grass * 1.2);
		if (sand > .02) lay(C, M, s, 7, p, px, py, 4.2, sand * 1.3);
		if (snow > .02) lay(C, M, s, 8, p, px, py, 3.4, snow * 1.6);
		if (left > .02) { float sc = clamp(rock * 1.5 - .25 + (pw - .5) * .9, 0., 1.); if (ash) lay(C, M, s, 15, p, px, py, 2.6, left); else { if (sc < .98) lay(C, M, s, 5, p, px, py, 3.4, left * (1. - sc)); if (sc > .02) lay(C, M, s, 6, p, px, py, 2.6, left * sc); } }
	}
	if (s > 0.) { C /= s; M /= s; } else { C = vec3(1.); M = vec4(0., 0., 1., .5); }
	vec2 q2 = p / 31. + 3.7; vec3 big = prel(0, q2, px / 31., py / 31.).rgb; C *= mix(vec3(1.), big, .55 * mid * (1. - snow) * (1. - sand * .7)); C = mix(vec3(1.), C, mix(.9, .55, sand));          // ірі өрнек алыстан да көрінеді
	vec3 det = vec3(M.x, 0., M.y) * mix(.55, .95, dt); float cav = mix(1., M.z * mix(.72, 1.12, M.w), dt); float lum = mix(1., .80 + pv * .40, mid * .8);
	if (rock > .02) {                // жартас: үш жақтан, үш масштабпен: алақандай жарық, бөлмедей тақта, үйдей қабат
		vec3 k = pow(abs(n), vec3(5.)); k /= k.x + k.y + k.z; k = max(k - .04, 0.); k /= k.x + k.y + k.z; vec3 wx = dFdx(wp), wy = dFdy(wp), d1 = vec3(0.); float o1 = 1., o2 = 1., o3 = 1.;
		float red = smoothstep(1.35, 1.9, col.r / max(col.b, .01)), pale = smoothstep(.22, .42, dot(col, vec3(.3, .6, .1))) * (1. - red); vec4 r1 = vec4(1., 1., 1., .5), r2, r3;
		if (dist < 420.) { int l = red > .5 ? 10 : pale > .5 ? 11 : 9; vec3 e = vec3(0.); r1 = wall(l, wp / 4.6, wx / 4.6, wy / 4.6, k, e, o1, 1.1); d1 += e * dt; r1.rgb = mix(vec3(1.), r1.rgb, dt); o1 = mix(1., o1, dt); }
		r2 = wall(12, wp / 21. + .31, wx / 21., wy / 21., k, d1, o2, 1.05); r3 = wall(10, wp / 88. + .13, wx / 88., wy / 88., k, d1, o3, .95);
		float e = clamp(rock * 1.7 - .35 + (r1.a - .5) * .7 * dt + (r2.a - .5) * .5, 0., 1.); vec3 rc = mix(r1.rgb, vec3(dot(r1.rgb, vec3(.33))), .25) * mix(vec3(1.), mix(r2.rgb, vec3(dot(r2.rgb, vec3(.33))), .45), .80) * mix(vec3(1.), mix(r3.rgb, vec3(dot(r3.rgb, vec3(.33))), .30), .75);
		col = mix(col, mix(col, strata(col, wp, n.y), .55), e * mid * (1. - snow)); C = mix(C, rc, e); det = mix(det, d1, e); cav = mix(cav, o1 * mix(1., o2, .8) * mix(1., o3, .6) * mix(.72, 1.15, r2.a), e); lum = mix(lum, 1., e);
	}
	n = normalize(n + det); vec3 alb = mix(col * C, col * mix(vec3(1.), C, .6) * mix(1., dot(C, vec3(.3, .59, .11)), .4), .35) * lum; alb *= 1. - gm * dt * (1. - soil) * .22;          // шөптің түбі қоюырақ
	alb = mix(alb, C * vec3(.150, .122, .058) * (.55 + .6 * pv), gm * (1. - wood * .5) * smoothstep(46., 10., dist) * .62);          // шөптің арасынан топырақ пен қураған сабақ көрінеді
	float tg = gm * (1. - soil) * smoothstep(12., 48., dist) * (1. - smoothstep(280., 1000., dist)); if (tg > .01) { float h0 = tuft(p), hx = tuft(p + vec2(.35, 0.)), hz = tuft(p + vec2(0., .35)); n = normalize(n + vec3(h0 - hx, 0., h0 - hz) * 1.0 * tg); alb *= mix(1., .62 + .74 * h0, tg * .85) * mix(1., .80 + .42 * vnoise(p / 7.3 + 2.), tg); }
	float far_wood = wood * smoothstep(forest_far * .8, forest_far * 1.05, dist); alb = mix(alb, alb * vec3(.40, .47, .36), far_wood * .85); n = normalize(mix(n, normalize(n + (vec3(vnoise(p / 11.), .0, vnoise(p / 11. + 40.)) - vec3(.5, 0., .5)) * 1.4), far_wood * mid));
	float wet = b.g * .6 + smoothstep(2.2, .1, wp.y) * step(-2., wp.y) * .8; alb *= 1. - wet * .38; float under = smoothstep(.2, -6., wp.y); alb = mix(alb, alb * vec3(.55, .8, .78), under);
	// жаңбырдан кейін: топырақ қоюланып, жылтырайды, ойпаңында шалшық жиналады
	float flat_ = smoothstep(.93, .992, n.y), pud = damp * smoothstep(.56, .70, vnoise(p / 3.1 + 17.) * .55 + vnoise(p / 9.7 + 5.) * .45 - gm * (1. - soil) * .10 - sand * .2) * flat_ * (1. - snow) * (1. - rock * .6) * step(.5, wp.y) * (1. - smoothstep(60., 160., dist)); pud *= smoothstep(.62, .40, M.w + gm * .1) * .9 + .1; alb *= 1. - damp * (1. - snow) * mix(.30, .42, soil + den * .5); alb = mix(alb, alb * .45, pud); n = normalize(mix(n, vec3(0., 1., 0.), pud * .96)); wet = max(wet, damp * (1. - snow) * (.55 + .4 * soil));
	float rough = mix(.96, .82, rock); rough = mix(rough, .62, snow); rough = mix(rough, .42, clamp(wet, 0., 1.) * .8); rough = mix(rough, .10 + .3 * (1. - M.z), glass);
	ALBEDO = clamp(alb, 0., 1.); ROUGHNESS = rough; SPECULAR = mix(.28, .6, glass); ROUGHNESS = mix(ROUGHNESS, .05, pud); SPECULAR = mix(SPECULAR, .5, max(pud, wet * .5)); AO = lm.b * mix(cav, 1., pud); AO_LIGHT_AFFECT = .35; NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz);
	float heat = lava * (.55 + .6 * vnoise(p / 6. + wind.w * .03)) * (1.2 - M.w * dt); EMISSION = vec3(1., .22, .03) * pow(max(heat, 0.), 1.6) * 5.5 + vec3(1., .5, .1) * pow(max(heat - .55, 0.), 2.) * 14.;
	dap_ = dist < 160. ? dapple(wp) * smoothstep(.25, .7, wood) * (1. - smoothstep(90., 160., dist)) : 0.; lawn_ = gm; keep = vec4(sun_open(lm.rg) * cloud_shade(p), cav * (1. - max(gm, wood) * .92), snow * .25 + sand * .08, rough);
}

void light() {
	float nl = dot(NORMAL, LIGHT), sh = LIGHT_IS_DIRECTIONAL ? keep.x : 1.; float d = clamp(mix(nl, (nl + .4) / 1.96, keep.z), 0., 1.);
	vec3 h = normalize(VIEW + LIGHT); float nh = clamp(dot(NORMAL, h), 0., 1.), nv = max(dot(NORMAL, VIEW), .05), f = .04 + .96 * pow(1. - clamp(dot(VIEW, h), 0., 1.), 5.); vec3 l = LIGHT_COLOR * max(ATTENUATION * sh, LIGHT_IS_DIRECTIONAL ? dap_ * 1.9 : 0.);
	float back = pow(clamp(dot(-VIEW, LIGHT), 0., 1.), 4.); DIFFUSE_LIGHT += l * (d + vec3(.75, .85, .28) * back * lawn_ * .45) / PI; SPECULAR_LIGHT += l * clamp(nl, 0., 1.) * ggx(nh, max(keep.w, .08)) * f / (4. * nv * max(nl, .05) + .1) * .5 * keep.y;
}
