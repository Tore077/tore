shader_type spatial;
render_mode depth_draw_opaque;
#include "res://world/common.gdshaderinc"
#include "res://world/ground.gdshaderinc"
// Жерде жатқан ұсақ-ірі тастар, шөп сияқты камераны қоршап жүреді.
uniform sampler2D color_map : source_color, filter_linear, repeat_disable;
uniform sampler2D m1_map : filter_linear, repeat_disable;
uniform sampler2D light_map : filter_linear, repeat_disable;
uniform sampler2D normal_map : filter_linear, repeat_disable;
uniform sampler2DArray tiles : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D misc_map : filter_linear, repeat_disable; uniform float tile_m = 160.; uniform float range_m = 150.; uniform vec2 scale_m = vec2(.25, 1.6);
varying vec3 col; varying vec3 lp; varying vec3 ln; varying float sh; varying float dd; varying flat vec2 rot;
uniform vec4 room = vec4(0., 0., 1., 0.); uniform vec2 room_h = vec2(0.);
void vertex() {
	vec2 b = MODEL_MATRIX[3].xz, cp = CAMERA_POSITION_WORLD.xz, w = b + round((cp - b) / tile_m) * tile_m; float r = hash12(w * 1.3), r2 = hash12(w * 2.9 + 3.), r3 = hash12(w * 4.7 + 8.); vec2 uv = world_uv(w); vec4 m = textureLod(m1_map, uv, 0.); float y = h_at(w); vec2 nq = textureLod(normal_map, uv, 0.).rg * 2. - 1.; vec3 n = vec3(nq.x, sqrt(max(.05, 1. - dot(nq, nq))), nq.y); dd = distance(cp, w);
	float want = clamp(m.r * .9 + (1. - m.g - m.b - m.a) * .5 + .05, 0., 1.) * (1. - m.a * .8) * step(.4, n.y); bool on = r < want && dd < range_m && y > -4.; float s = mix(scale_m.x, scale_m.y, pow(r2, 5.)) * smoothstep(range_m, range_m * .8, dd); if (s > .20 && textureLod(misc_map, uv, 0.).b > .4) on = false;
	vec2 rq = w - room.xy; if (abs(rq.x * room.z - rq.y * room.w) < room_h.x && abs(rq.x * room.w + rq.y * room.z) < room_h.y) on = false;
	lp = VERTEX * s; ln = NORMAL; if (!on) VERTEX = vec3(0., -1e4, 0.); else { float a = r3 * 6.283; mat3 q = mat3(vec3(cos(a), 0., sin(a)), vec3(0., 1., 0.), vec3(-sin(a), 0., cos(a))); vec3 p = vec3(w.x, y - s * .22, w.y) + q * (VERTEX * vec3(1., .62 + r3 * .4, .8 + r * .4)) * s; VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.)).xyz; NORMAL = q * NORMAL; rot = vec2(cos(a), sin(a)); }
	col = textureLod(color_map, uv, 0.).rgb * mix(.8, 1.25, r3); col = vivid(col, .95); sh = sun_open(textureLod(light_map, uv, 0.).rg) * cloud_shade(w);
}
void fragment() { vec3 k = pow(abs(ln), vec3(4.)); k /= k.x + k.y + k.z; vec4 x = texture(tiles, vec3(lp.zy / 2.2, 0.)), y = texture(tiles, vec3(lp.xz / 2.2, 0.)), z = texture(tiles, vec3(lp.xy / 2.2, 0.)); vec4 t = x * k.x + y * k.y + z * k.z; vec3 d = vec3(0., -(x.y - .5), x.x - .5) * k.x + vec3(z.x - .5, -(z.y - .5), 0.) * k.z + vec3(y.x - .5, 0., y.y - .5) * k.y; d.xz = vec2(d.x * rot.x - d.z * rot.y, d.x * rot.y + d.z * rot.x); ALBEDO = col * (.45 + t.w * 1.1); NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(d * 1.8, 0.)).xyz); ROUGHNESS = .9; SPECULAR = .3; AO = .5 + t.z * .6; }
void light() { DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? sh : 1.) * clamp(dot(NORMAL, LIGHT), 0., 1.) / PI; }
