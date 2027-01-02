// Барлық шейдерге ортақ: биіктік, күн көлеңкесі, бұлт көлеңкесі.
global uniform vec4 sun_dir;        // xyz күнге қарай, w: күн бұрышы 0..pi (түнде теріс)
global uniform vec4 wind;           // xy бағыт, z күш, w уақыт
global uniform float damp;          // жаңбырдан кейінгі ылғал: 0 құрғақ, 1 су-су
const vec2 WORLD = vec2(33000., 16000.);
vec2 world_uv(vec2 w) { return w / WORLD + .5; }
float hash12(vec2 p) { vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vnoise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(hash12(i), hash12(i + vec2(1, 0)), f.x), mix(hash12(i + vec2(0, 1)), hash12(i + vec2(1, 1)), f.x), f.y); }
float sun_open(vec2 lm) {           // таудың көлеңкесі: күн осы жерді көріп тұр ма
	float t = sun_dir.w; if (t < 0.) return 1.;
	return t < 1.5708 ? smoothstep(-.03, .035, t - lm.x * 1.5708) : smoothstep(-.03, .035, (3.14159 - t) - lm.y * 1.5708);
}
// Жапырақ арасынан түскен күннің дағы: жел соққанда ақырын жылжиды. Көлеңке картасы орманда тұтас қара болып кетеді, сондықтан дақты өзіміз саламыз
float dapple(vec3 w) { vec3 s = sun_dir.xyz; vec2 p = w.xz - s.xz / max(s.y, .25) * w.y * .9 + sin(wind.w * vec2(.7, .53) + w.zx * .05) * .16; float n = vnoise(p / 2.9) * .5 + vnoise(p / 1.15 + 5.) * .32 + vnoise(p / .46 + 9.) * .18; return smoothstep(.56, .68, n) * smoothstep(.10, .35, s.y); }
float cloud_shade(vec2 w) { vec2 p = w / 1900. + wind.xy * wind.w * .012; float n = vnoise(p) * .55 + vnoise(p * 2.3 + 7.) * .3 + vnoise(p * 5.1 + 3.) * .15; return 1. - smoothstep(.50, .68, n) * .62; }
// Қанық стиль. vivid: реңкін сақтап, қанықтығын көтереді. lush: зәйтүн түсті шөпті таза жасылға бұрады, алтын дала мен құмға тимейді.
// Тау қабаттары: ашық пен қою жолақ, арасында сұр қабат, тік қабырғада су аққан дақ. y дүние биіктігі, up нормальдің y-і.
// Бір пиксельге бірнеше жұқа қабат сыйып кеткенде (алыстан) тау гофрленген картонға ұқсайды: сол кезде жұқасы өшіп, 30 бен 90 метрлік қалыңы ғана қалады.
vec3 strata(vec3 c, vec3 w, float up) {
	float b = w.y + (vnoise(w.xz / 34.) - .5) * 11. + (vnoise(w.xz / 9.) - .5) * 2.4, px = fwidth(b), ka = smoothstep(1.0, .22, px), kd = smoothstep(.40, .08, px), a = mix(.5, vnoise(vec2(b * .21, 3.3)), ka), d = mix(.5, vnoise(vec2(b * .95, 9.1)), kd); float l = dot(c, vec3(.30, .59, .11));
	float t = w.y + dot(w.xz, vec2(.11, -.07)) + (vnoise(w.xz / 210.) - .5) * 70. + (vnoise(w.xz / 47.) - .5) * 14., g = smoothstep(.25, .75, vnoise(vec2(t * .034, 6.1)) * .62 + vnoise(vec2(t * .011, 2.4)) * .38), fz = 1. - ka;          // қалың қабат сәл еңкіш, ирек
	c = mix(c, l * vec3(1.36, .98, .70), smoothstep(.46, .82, mix(a, g, fz)) * .55); c *= mix(.72, 1.20, a) * mix(.76, 1.16, d) * mix(1., mix(.80, 1.18, g), fz);
	float st = vnoise(vec2(dot(w.xz, vec2(.83, .56)) * .75, w.y * .045)) * .65 + vnoise(vec2(dot(w.xz, vec2(-.56, .83)) * 2.1, w.y * .10 + 7.)) * .35; return c * mix(1., .62, smoothstep(.54, .78, st) * smoothstep(.75, .35, abs(up)));
}
vec3 vivid(vec3 c, float k) { float l = dot(c, vec3(.30, .59, .11)); return max(mix(vec3(l), c, k), vec3(0.)); }
vec3 lush(vec3 c, float k) { float l = dot(c, vec3(.30, .59, .11)); return mix(c, l * vec3(.74, 1.38, .30), smoothstep(-.30, .08, (c.g - c.r) / max(c.g, .001)) * k); }
float ggx(float nh, float r) { float a = r * r; float d = nh * nh * (a * a - 1.) + 1.; return a * a / (3.14159 * d * d); }
// Шалғын бір түсті кілем болмасын: x құрғаған, y қою жас шөп, z топырақ көрінген жер. Жер мен шөп бір есеппен алады.
vec3 patches(vec2 p) { float a = vnoise(p / 53.) * .55 + vnoise(p / 14. + 3.) * .45, b = vnoise(p / 120. + 8.) * .5 + vnoise(p / 31. + 1.) * .5, c = vnoise(p / 19. + 20.) * .5 + vnoise(p / 5.7 + 6.) * .32 + vnoise(p / 1.9) * .18; return vec3(smoothstep(.46, .76, a), smoothstep(.44, .72, b), smoothstep(.63, .75, c)); }
vec3 mead(vec3 c, vec3 k, float w) { float l = dot(c, vec3(.30, .59, .11)); c = mix(c, l * vec3(1.44, 1.22, .42), k.x * .42 * w); return mix(c, c * vec3(.52, .76, .50), k.y * .66 * w); }
// Шапан мен бұрымның желде қозғалуы: t 0 мойын, 1 шеті; gust 0 тыныш, 1 айдаһар үстінде; top мойынның биіктігі
vec3 drape(vec3 v, float t, float gust, float top) {
	float tm = wind.w, a = gust * 1.32 * smoothstep(.02, .35, t) + (sin(tm * 1.3) * .03 + .02) * t; vec2 q = vec2(v.y - top, v.z - .10); float c = cos(a), s = sin(a); q = vec2(q.x * c + max(q.y, 0.) * s * .3, q.y - q.x * s);
	float wv = sin(tm * mix(3., 15., gust) - t * mix(5., 9., gust) + v.x * 6.) * (.012 + gust * .085) * t, w2 = sin(tm * mix(2.1, 9.7, gust) - t * 6. + v.x * 13.) * (.008 + gust * .05) * t; return vec3(v.x * (1. + gust * t * .12) + w2, top + q.x + wv, .10 + q.y + w2);
}

// Биіктіктен нормаль: кез келген есептелген бедерге (мүйіздің сақинасы, жарғақтың әжімі). p: VERTEX. Тек fragment ішінде.
vec3 dent(float dx, float dy, vec3 px, vec3 py) { float a = dot(px, px), b = dot(px, py), c = dot(py, py); return -((c * dx - b * dy) * px + (a * dy - b * dx) * py) / max(a * c - b * b, 1e-14); }
