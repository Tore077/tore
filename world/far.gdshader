shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
#include "res://world/common.gdshaderinc"
#include "res://world/tint.gdshaderinc"
// Алыстағы ағаш: камераға қараған бір төртбұрыш, суреті қай бұрыштан көрінсе, сол бұрыштан түсірілген.
uniform sampler2DArray far_map : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2DArray far_nrm : filter_linear_mipmap, repeat_disable;
uniform sampler2D light_map : filter_linear, repeat_disable;
uniform vec4 size[6]; uniform float near = 200.; uniform float far = 2700.;
const float RES = 2048.;
varying flat vec4 cu; varying flat vec2 fr; varying vec3 kp; varying float sh_; varying float dd; varying flat float rnd; varying flat float yaw;
// flora.gd ішіндегі shape() сияқты: ені, биіктігі, қисайғаны
vec4 shape(vec2 o, int k) { float a = fract(o.x * .137 + o.y * .291), b = fract(o.x * .411 + o.y * .173), c = fract(o.x * .059 + o.y * .523), big = k == 4 ? 1. : mix(.60, 1.22, pow(a, .75)); return vec4(big * mix(.80, 1.22, b), big * mix(1.20, .84, b) * mix(.9, 1.14, c), (c - .5) * .16, (b - .5) * .16); }
void vertex() {
	cu = INSTANCE_CUSTOM; vec3 o = MODEL_MATRIX[3].xyz; float s = MODEL_MATRIX[0][0]; int k = int(cu.x + .5); vec4 z = size[k]; vec4 sh = shape(o.xz, k); vec3 c = o + vec3(sh.z, 1., sh.w) * z.y * s * sh.y; vec3 v = CAMERA_POSITION_WORLD - c; dd = distance(CAMERA_POSITION_WORLD, o); float n = k == 4 ? near * 2.6 : near;
	if (dd < n - 8. || dd > far * (k == 4 ? 1.7 : 1.)) { VERTEX = vec3(0., -1e4, 0.) ; fr = vec2(0.); }
	else {
		v = normalize(v); vec3 up = abs(v.y) < .98 ? vec3(0., 1., 0.) : vec3(0., 0., -1.); vec3 x = normalize(cross(up, v)), y = cross(v, x); vec3 w = (x * VERTEX.x + y * VERTEX.y) * z.x * s; w = c + vec3(w.x * sh.x + sh.z * w.y * sh.y, w.y * sh.y, w.z * sh.x + sh.w * w.y * sh.y); float t = wind.w; w.xz += wind.xy * (sin(t * .9 + o.x * .06 + o.z * .05) * .5 + .3) * (.3 + wind.z) * max(0., VERTEX.y) * .25;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.)).xyz; yaw = cu.y; float ca = cos(cu.y), sa = sin(cu.y); vec3 l = vec3(v.x * ca - v.z * sa, max(v.y, .001), v.x * sa + v.z * ca); l /= abs(l.x) + abs(l.y) + abs(l.z); vec2 e = vec2(l.x + l.z, l.x - l.z) * .5 + .5; fr = clamp(floor(e * 8.), 0., 7.);
	}
	rnd = fract(o.x * .37 + o.z * .73); kp.xy = world_uv(o.xz); NORMAL = normalize(VERTEX);
}
void fragment() {
	int k = int(cu.x + .5); float kf = float(k); vec2 q = (fr + vec2(UV.x, UV.y) * .984 + .008) / 8.; vec4 c = texture(far_map, vec3(q, kf), -.7); vec2 px = fwidth(q) * RES; float lod = max(0., log2(max(px.x, px.y))), cell = exp2(floor(lod + .5)), sd = floor(rnd * 997.);
	float hv = hash12(floor(q * RES / cell) + sd), hw = hash12(floor(q * RES / (cell * 2.3)) + sd + 41.), hz = hash12(floor(q * RES / (cell * 1.4)) + sd + 7.); float n = k == 4 ? near * 2.6 : near; float h = hash12(FRAGCOORD.xy); if (dd < n && h > (dd - n + 8.) / 8.) discard; float f = far * (k == 4 ? 1.7 : 1.); if (h < (dd - f * .86) / (f * .14)) discard;
	float mx = max(c.r, max(c.g, c.b)), sat = (mx - min(c.r, min(c.g, c.b))) / max(mx, .001), lf = k == 5 ? 0. : smoothstep(.42, .62, sat);          // діңі жасылданбайды
	float body = textureLod(far_map, vec3(q, kf), lod + 2.2).a;          // шеті тегіс дақ емес: жапырақтың өзіндей кертіліп тұрады
	if (c.a < mix(.30, .16, smoothstep(300., 1500., dd)) + .36 * hv || body < lf * (.16 + .56 * hw)) discard;
	vec3 m = texture(far_nrm, vec3(q, kf)).rgb * 2. - 1.; float ca = cos(yaw), sa = sin(yaw); m = normalize(vec3(m.x * ca + m.z * sa, m.y, -m.x * sa + m.z * ca) + vec3(0., .12, 0.));
	float l = dot(c.rgb, vec3(.35, .55, .1)); vec3 g = c.rgb * pow(clamp(l / .12, .06, 4.), -.27);          // суреттің көлеңкесі тым қара: бұтақ арасы қара дақ болып тұрмасын
	vec3 a = mix(c.rgb * vec3(1.05, .95, .84), leaf_tint(g, cu.z, rnd) * mix(.52, 1.46, hz) * mix(.80, 1.20, hw), lf) * mix(.52, 1.04, clamp(m.y * .5 + .62, 0., 1.));
	int t = int(cu.z + .5); if (t == 7) a = mix(a, vec3(.84, .88, .93), smoothstep(.05, .75, m.y + c.g * .5) * .86); if (k == 5) a = c.rgb * (t == 8 ? .16 : .8);
	ALBEDO = a; NORMAL = normalize((VIEW_MATRIX * vec4(m, 0.)).xyz); ROUGHNESS = .85; SPECULAR = .1; vec4 lm = texture(light_map, kp.xy); AO = mix(.6, 1., clamp(m.y + .4, 0., 1.)); AO_LIGHT_AFFECT = .3; sh_ = sun_open(lm.rg) * cloud_shade((kp.xy - .5) * WORLD);
}
void light() { float nl = dot(NORMAL, LIGHT), s = LIGHT_IS_DIRECTIONAL ? sh_ : 1.; float back = pow(clamp(dot(-VIEW, LIGHT), 0., 1.), 5.); DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * s * (clamp(nl * .75 + .25, 0., 1.) + vec3(.65, .85, .25) * back * .3) / PI; }
