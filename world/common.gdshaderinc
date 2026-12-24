// Барлық шейдерге ортақ: биіктік, күн көлеңкесі, бұлт көлеңкесі.
global uniform vec4 sun_dir;        // xyz күнге қарай, w: күн бұрышы 0..pi (түнде теріс)
global uniform vec4 wind;           // xy бағыт, z күш, w уақыт
const vec2 WORLD = vec2(33000., 16000.);
vec2 world_uv(vec2 w) { return w / WORLD + .5; }
float hash12(vec2 p) { vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vnoise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(hash12(i), hash12(i + vec2(1, 0)), f.x), mix(hash12(i + vec2(0, 1)), hash12(i + vec2(1, 1)), f.x), f.y); }
float sun_open(vec2 lm) {           // таудың көлеңкесі: күн осы жерді көріп тұр ма
	float t = sun_dir.w; if (t < 0.) return 1.;
	return t < 1.5708 ? smoothstep(-.03, .035, t - lm.x * 1.5708) : smoothstep(-.03, .035, (3.14159 - t) - lm.y * 1.5708);
}
float cloud_shade(vec2 w) { vec2 p = w / 1900. + wind.xy * wind.w * .012; float n = vnoise(p) * .55 + vnoise(p * 2.3 + 7.) * .3 + vnoise(p * 5.1 + 3.) * .15; return 1. - smoothstep(.50, .68, n) * .62; }
// Қанық стиль. vivid: реңкін сақтап, қанықтығын көтереді. lush: зәйтүн түсті шөпті таза жасылға бұрады, алтын дала мен құмға тимейді.
vec3 vivid(vec3 c, float k) { float l = dot(c, vec3(.30, .59, .11)); return max(mix(vec3(l), c, k), vec3(0.)); }
vec3 lush(vec3 c, float k) { float l = dot(c, vec3(.30, .59, .11)); return mix(c, l * vec3(.70, 1.42, .38), smoothstep(-.30, .08, (c.g - c.r) / max(c.g, .001)) * k); }
float ggx(float nh, float r) { float a = r * r; float d = nh * nh * (a * a - 1.) + 1.; return a * a / (3.14159 * d * d); }
