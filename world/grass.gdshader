shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
#include "res://world/common.gdshaderinc"
#include "res://world/ground.gdshaderinc"
// Шөп: орындары тұрақты, камераның айналасында қайталанып отырады, сондықтан кодқа салмағы жоқ.
uniform sampler2D color_map : source_color, filter_linear, repeat_disable;
uniform sampler2D m1_map : filter_linear, repeat_disable;
uniform sampler2D light_map : filter_linear, repeat_disable;
uniform sampler2D normal_map : filter_linear, repeat_disable;
uniform vec2 ahead = vec2(0.);          // камера қараған жақ: артқы жаққа шөп салынбайды
uniform float tile_m = 64.; uniform vec2 range_m = vec2(0., 30.); uniform float tall = .5; uniform float thin = 1.;
uniform vec3 bloom_a : source_color = vec3(.9, .85, .6); uniform vec3 bloom_b : source_color = vec3(.75, .5, .8); uniform float bloom = .03; uniform float glow = 0.; uniform vec4 press = vec4(0., 0., 0., 1.); uniform vec4 bare = vec4(0., 0., 1., 0.);
varying vec3 col; varying float t_; varying float sh; varying float ao_; varying flat float fl;
void vertex() {
	vec2 b = MODEL_MATRIX[3].xz; vec2 cp = CAMERA_POSITION_WORLD.xz; vec2 w = b + round((cp + ahead * tile_m * .30 - b) / tile_m) * tile_m; float d = distance(cp, w); float r = hash12(w * 1.7), r2 = hash12(w * 3.1 + 5.); vec2 uv = world_uv(w); float dens = 0., y = 0.; vec3 n = vec3(0., 1., 0.); bool can = d < range_m.y && d > range_m.x - 3. && (COLOR.b < .5 || r2 < bloom * 2.4) && (bare.w < .5 || distance(w, bare.xy) > bare.z * .86);
	if (can) { dens = textureLod(m1_map, uv, 0.).g; if (r < dens * 1.15) { vec2 q = textureLod(normal_map, uv, 0.).rg * 2. - 1.; n = vec3(q.x, sqrt(max(.05, 1. - dot(q, q))), q.y); dens *= smoothstep(.55, .78, n.y); y = h_at(w); } } float edge = smoothstep(range_m.y, range_m.y * .72, d) * smoothstep(range_m.x - 3., range_m.x + 1., d + .01); bool on = can && r < dens * 1.15 && edge > .02 && abs(CAMERA_POSITION_WORLD.y - y) < range_m.y * 1.6; fl = step(r2, bloom * smoothstep(.45, .6, vnoise(w / 9.)) * 2.4);
	if (!on || (COLOR.b > .5 && fl < .5)) VERTEX = vec3(0., -1e4, 0.);
	else {
		float a = r * 6.283, ca = cos(a), sa = sin(a); float hh = tall * mix(.55, 1.35, vnoise(w / 7.)) * mix(.75, 1.2, r2) * edge * mix(1., 1.25, fl * COLOR.b); vec3 v = VERTEX; v.xz = vec2(v.x * ca - v.z * sa, v.x * sa + v.z * ca) * thin; v.y *= hh; v.xz *= mix(.8, 1.2, hh); float t = wind.w; float g = sin(t * 1.7 + w.x * .22 + w.y * .17) * .5 + sin(t * 3.9 + w.x * .7) * .22 + .35; v.xz += wind.xy * g * COLOR.r * COLOR.r * hh * (.35 + wind.z * 1.6);
		vec2 pd = w - press.xz; float pl = length(pd); float ps = smoothstep(press.w, press.w * .3, pl) * step(abs(press.y - y), 3.); v.xz += normalize(pd + .001) * ps * COLOR.r * .5; v.y *= 1. - ps * .75; vec3 p = vec3(w.x, y - .03, w.y) + v; VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.)).xyz; vec3 bn = vec3(NORMAL.x * ca - NORMAL.z * sa, NORMAL.y, NORMAL.x * sa + NORMAL.z * ca); NORMAL = normalize(n * 1.4 + bn * .55);
	}
	vec3 c = textureLod(color_map, uv, 0.).rgb; float v2 = vnoise(w / 3.3); col = vivid(lush(c, .80), 1.16) * mix(vec3(.72, .84, .66), vec3(1.42, 1.24, .82), r2 * .6 + v2 * .4); if (COLOR.b > .5) col = mix(bloom_a, bloom_b, step(.55, vnoise(w / 14. + 9.))); t_ = COLOR.r; sh = sun_open(textureLod(light_map, uv, 0.).rg) * cloud_shade(w); ao_ = COLOR.b > .5 ? 1. : mix(.32, 1., COLOR.r);
}
void fragment() { ALBEDO = col * mix(.62, 1.18, t_); if (!FRONT_FACING) NORMAL = -NORMAL; NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0., 1., 0., 0.)).xyz, .55)); ROUGHNESS = .78; SPECULAR = .25; AO = ao_; AO_LIGHT_AFFECT = .5; EMISSION = vec3(.15, 1., .62) * glow * pow(t_, 3.) * .5; }
void light() { float nl = dot(NORMAL, LIGHT), s = LIGHT_IS_DIRECTIONAL ? sh : 1.; float back = pow(clamp(dot(-VIEW, LIGHT), 0., 1.), 4.); DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * s * (clamp(nl * .8 + .2, 0., 1.) + vec3(.7, .85, .3) * back * .7 * t_) / PI; }
