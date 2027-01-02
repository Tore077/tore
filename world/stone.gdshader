shader_type spatial;
render_mode depth_draw_opaque;
#include "res://world/common.gdshaderinc"
#include "res://world/ground.gdshaderinc"
#include "res://world/photo.gdshaderinc"
// Жерде жатқан ұсақ-ірі тастар, шөп сияқты камераны қоршап жүреді.
uniform sampler2D color_map : source_color, filter_linear, repeat_disable;
uniform sampler2D m1_map : filter_linear, repeat_disable;
uniform sampler2D light_map : filter_linear, repeat_disable;
uniform sampler2D normal_map : filter_linear, repeat_disable;
uniform sampler2D misc_map : filter_linear, repeat_disable; uniform float tile_m = 160.; uniform float range_m = 150.; uniform vec2 scale_m = vec2(.25, 1.6);
varying float up_; varying vec3 col; varying vec3 lp; varying vec3 ln; varying float sh; varying float dd; varying flat vec2 rot;
uniform vec4 room = vec4(0., 0., 1., 0.); uniform vec2 room_h = vec2(0.); uniform vec4 bare = vec4(0., 0., 1., 0.);
void vertex() {
	vec2 b = MODEL_MATRIX[3].xz, cp = CAMERA_POSITION_WORLD.xz, w = b + round((cp - b) / tile_m) * tile_m; float r = hash12(w * 1.3), r2 = hash12(w * 2.9 + 3.), r3 = hash12(w * 4.7 + 8.); vec2 uv = world_uv(w); vec4 m = textureLod(m1_map, uv, 0.); float y = h_at(w); vec2 nq = textureLod(normal_map, uv, 0.).rg * 2. - 1.; vec3 n = vec3(nq.x, sqrt(max(.05, 1. - dot(nq, nq))), nq.y); dd = distance(cp, w);
	float want = clamp(m.r * .9 + (1. - m.g - m.b - m.a) * .5 + .05, 0., 1.) * (1. - m.a * .8) * smoothstep(.70, .80, n.y); bool on = r < want && dd < range_m && y > -4.; float s = mix(scale_m.x, scale_m.y, pow(r2, 5.)) * smoothstep(range_m, range_m * .8, dd); if (s > .20 && textureLod(misc_map, uv, 0.).b > .4) on = false;
	if (bare.w > .5 && distance(w, bare.xy) < bare.z) on = false;          // үңгірдің ішіне тек өз тасы
	vec2 rq = w - room.xy; if (abs(rq.x * room.z - rq.y * room.w) < room_h.x && abs(rq.x * room.w + rq.y * room.z) < room_h.y) on = false;
	lp = VERTEX * s; up_ = VERTEX.y; ln = NORMAL; if (!on) VERTEX = vec3(0., -1e4, 0.); else { float a = r3 * 6.283; mat3 q = mat3(vec3(cos(a), 0., sin(a)), vec3(0., 1., 0.), vec3(-sin(a), 0., cos(a))); vec3 p = vec3(w.x, y - s * .22, w.y) + q * (VERTEX * vec3(1., .62 + r3 * .4, .8 + r * .4)) * s; VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.)).xyz; NORMAL = q * NORMAL; rot = vec2(cos(a), sin(a)); }
	col = textureLod(color_map, uv, 0.).rgb * mix(.8, 1.25, r3); col = vivid(col, .95); col = mix(col, vec3(1.10, 1., .88) * clamp(dot(col, vec3(.3, .6, .1)), .09, .30), smoothstep(.02, .22, (col.g - col.r) / max(col.g, .01)) * .88);          // шөптің жасылы тасқа жұқпасын
	 sh = sun_open(textureLod(light_map, uv, 0.).rg) * cloud_shade(w);
}
void fragment() {
	vec3 k = pow(abs(ln), vec3(4.)); k /= k.x + k.y + k.z; vec3 q = lp / 1.1 + rot.x * 3.7, px = dFdx(lp / 1.1), py = dFdy(lp / 1.1); vec4 x = prel(9, q.zy, px.zy, py.zy), y = prel(9, q.xz, px.xz, py.xz), z = prel(9, q.xy, px.xy, py.xy), t = x * k.x + y * k.y + z * k.z; vec4 a = pnrm(9, q.zy, px.zy, py.zy), b = pnrm(9, q.xz, px.xz, py.xz), c = pnrm(9, q.xy, px.xy, py.xy);
	vec3 d = vec3(0., a.y, a.x) * k.x + vec3(b.x, 0., b.y) * k.y + vec3(c.x, c.y, 0.) * k.z; d.xz = vec2(d.x * rot.x - d.z * rot.y, d.x * rot.y + d.z * rot.x); float w = damp * .8; ALBEDO = col * mix(vec3(dot(t.rgb, vec3(.33))), t.rgb, .5) * mix(.45, 1., smoothstep(-.1, .35, up_)) * (1. - w * .4); NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(d * .9, 0.)).xyz); ROUGHNESS = mix(.9, .4, w); SPECULAR = .3; AO = mix(.5, 1., smoothstep(0., .5, up_));
}
void light() { DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? sh : 1.) * clamp(dot(NORMAL, LIGHT), 0., 1.) / PI; }
