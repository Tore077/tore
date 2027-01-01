shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
#include "res://world/common.gdshaderinc"
#include "res://world/ground.gdshaderinc"
// Нағыз шөптің фотосканы (tools/world/turf.py). Жақында жеңіл моделі, алыста айқасқан суреті. Орны grass.gdshader сияқты: камераның айналасында қайталанып отырады.
uniform sampler2D color_map : source_color, filter_linear, repeat_disable;
uniform sampler2D m1_map : filter_linear, repeat_disable;
uniform sampler2D m2_map : filter_linear, repeat_disable;
uniform sampler2D light_map : filter_linear, repeat_disable;
uniform sampler2D normal_map : filter_linear, repeat_disable;
uniform sampler2DArray turf : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2DArray turf_n : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 mean_[16];
uniform int kind = 0;          // 0 шалғын, 1 орман қырыққұлағы, 2 гүл, 3 биік құрғақ шөп, 4 арамшөп, 5 бұта
uniform float own = .2;          // өсімдіктің өз түсі қаншалық сақталады
uniform float natural = .32;          // модельдің өз биіктігі
uniform vec2 ahead = vec2(0.); uniform float tile_m = 64.; uniform vec2 range_m = vec2(0., 30.); uniform float tall = .5; uniform float size = 1.; uniform float many = 1.;
uniform vec3 bloom_a : source_color = vec3(.9, .85, .6); uniform vec3 bloom_b : source_color = vec3(.75, .5, .8); uniform float bloom = .03; uniform float glow = 0.; uniform vec4 press = vec4(0., 0., 0., 1.); uniform vec4 bare = vec4(0., 0., 1., 0.);
uniform vec4 room = vec4(0., 0., 1., 0.); uniform vec2 room_h = vec2(0.);
varying flat vec3 col; varying flat float layer; varying float t_; varying flat float gl_; varying flat float sh; varying flat float tone; varying flat vec3 gn; varying float dist_; varying flat float dry_; varying flat vec4 petal; varying float dap_;
void vertex() {
	vec2 b = MODEL_MATRIX[3].xz, cp = CAMERA_POSITION_WORLD.xz; vec2 w = b + round((cp + ahead * tile_m * .30 - b) / tile_m) * tile_m; float d = distance(cp, w), r = hash12(w * 1.7), r2 = hash12(w * 3.1 + 5.); vec2 uv = world_uv(w); float dens = 0., y = 0.; vec3 n = vec3(0., 1., 0.);
	bool can = d < range_m.y && d > range_m.x - 2.5 && (bare.w < .5 || distance(w, bare.xy) > bare.z * .86); vec3 pk = patches(w); float wood = 0., lump = vnoise(w / 7.) * .6 + vnoise(w / 2.3 + 11.) * .4, big = vnoise(w / 46. + 4.);
	if (can) {
		dens = textureLod(m1_map, uv, 0.).g; wood = textureLod(m2_map, uv, 0.).r; float open = dens * (1. - pk.z * .72);
		if (kind == 0) dens = open * (1. - wood * .45) * smoothstep(.10, .42, lump + big * .25);
		else if (kind == 1) dens = smoothstep(.25, .7, wood) * smoothstep(.34, .62, vnoise(w / 8.5));
		else if (kind == 2) dens = open * (1. - wood * .7) * smoothstep(.46, .66, vnoise(w / 9.) * .7 + vnoise(w / 31. + 6.) * .3) * clamp(bloom * 9., .30, 1.);
		else if (kind == 3) dens = open * (1. - wood * .8) * smoothstep(.20, .75, pk.x + big * .4 - .1) * smoothstep(.42, .62, vnoise(w / 11. + 31.));
		else if (kind == 4) dens = open * smoothstep(.56, .74, vnoise(w / 6.1 + 13.) * .7 + wood * .25 + big * .15);
		else dens = max(open, .15) * smoothstep(.56, .70, vnoise(w / 17. + 3.) * .75 + vnoise(w / 3.1) * .25) * (1. - wood * .6);
		if (r < dens * many) { vec2 q = textureLod(normal_map, uv, 0.).rg * 2. - 1.; n = vec3(q.x, sqrt(max(.05, 1. - dot(q, q))), q.y); dens *= smoothstep(.68, .86, n.y); y = h_at(w); }
	}
	float edge = smoothstep(range_m.y, range_m.y * .74, d) * smoothstep(range_m.x - 2.5, range_m.x + .5, d + .01); bool on = can && r < dens * many && edge > .03 && abs(CAMERA_POSITION_WORLD.y - y) < range_m.y * 1.6;
	vec2 rq = w - room.xy; if (abs(rq.x * room.z - rq.y * room.w) < room_h.x && abs(rq.x * room.w + rq.y * room.z) < room_h.y) on = false;
	t_ = COLOR.r; layer = floor(COLOR.b * 16.); gn = n; dist_ = d; tone = r2;
	if (!on) { VERTEX = vec3(0., -1e4, 0.); col = vec3(0.); gl_ = 0.; sh = 1.; dry_ = 0.; petal = vec4(0.); dap_ = 0.; }
	else {
		float a = hash12(w * 2.3 + 1.) * 6.283, ca = cos(a), sa = sin(a); float s = kind == 0 ? tall * mix(.45, 1.55, lump * .75 + big * .35) * mix(.8, 1.25, r2) / natural : kind == 3 ? tall * mix(.9, 1.7, lump) / natural : size * mix(.65, 1.35, r2); s *= edge; float drift = smoothstep(.46, .62, vnoise(w / 9.) * .7 + vnoise(w / 31. + 6.) * .3) * clamp(bloom * 8., .20, 1.);
		vec3 v = VERTEX * s; v.xz = vec2(v.x * ca - v.z * sa, v.x * sa + v.z * ca); vec3 m = vec3(NORMAL.x * ca - NORMAL.z * sa, NORMAL.y, NORMAL.x * sa + NORMAL.z * ca);
		float t = wind.w, g = sin(t * 1.7 + w.x * .22 + w.y * .17) * .5 + sin(t * 3.9 + w.x * .7) * .22 + .35; v.xz += wind.xy * g * COLOR.r * COLOR.r * min(natural * s, .9) * (.28 + wind.z * 1.3) * (kind == 5 ? .3 : 1.);
		vec2 pd = w - press.xz; float pl = length(pd), ps = smoothstep(press.w, press.w * .3, pl) * step(abs(press.y - y), 3.); v.xz = v.xz * (1. - ps * .45) + normalize(pd + .001) * ps * COLOR.r * .14; v.y *= 1. - ps * .78;
		v.y -= dot(n.xz, v.xz) / max(n.y, .3);          // еңісте түбі жерден ажырап қалмасын
		vec3 p = vec3(w.x, y - .02, w.y) + v; VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.)).xyz; NORMAL = m; dap_ = wood > .2 ? dapple(p) * smoothstep(.25, .7, wood) : 0.;
		vec3 c = textureLod(color_map, uv, 0.).rgb; float v2 = vnoise(w / 3.3); col = mead(vivid(lush(c, .70), 1.12), pk, .95) * mix(vec3(.70, .80, .68), vec3(1.28, 1.16, .84), r2 * .5 + v2 * .5); col = mix(col, col * vec3(.60, .70, .58), wood * .55); dry_ = smoothstep(.80, .98, hash12(w * 5.3)) * .7;
		petal = vec4(mix(bloom_a, bloom_b, smoothstep(.42, .58, vnoise(w / 14. + 20.) + (r2 - .5) * .25)), kind == 0 ? drift * step(hash12(w * 7.7), .26) * smoothstep(7., 22., d) : 0.);          // алыстан гүл алаңы түсімен білінеді
		gl_ = glow > 0. ? glow * (.18 + .82 * smoothstep(.40, .72, vnoise(w / 6.5 + wind.w * .05))) * mix(1., .30, smoothstep(8., 45., d)) : 0.; sh = sun_open(textureLod(light_map, uv, 0.).rg) * cloud_shade(w);
	}
}
void fragment() {
	vec4 p = texture(turf, vec3(UV, layer)); vec2 px = fwidth(UV) * 1024.; float al = p.a * (1. + clamp(log2(max(px.x, px.y)), 0., 5.) * (kind == 5 ? .06 : .22)); if (al < .30 + .28 * hash12(FRAGCOORD.xy)) discard; vec4 nm = texture(turf_n, vec3(UV, layer)); int l = int(layer + .5);
	vec3 rel = clamp(p.rgb / mean_[l], vec3(0.), vec3(3.2)); float lum = dot(rel, vec3(.30, .59, .11)); rel = mix(vec3(lum), rel, .65);
	vec3 c = mix(col * rel, p.rgb * 1.25, own); c = mix(c, dot(col, vec3(.35, .55, .10)) * vec3(1.75, 1.32, .66) * lum, dry_ * (kind == 0 ? 1. : .4)); if (kind == 5) c *= vec3(.62, .74, .70); if (kind == 3) c = mix(c, dot(col, vec3(.35, .55, .10)) * vec3(1.9, 1.5, .80) * lum, .6);
	if (kind == 2) { float red = smoothstep(.05, .20, p.r - p.g) * smoothstep(.25, .5, t_), pink = smoothstep(.02, .20, p.b - p.g); if (red + pink > .01) c = mix(c, mix(bloom_a, bloom_b, max(pink, step(.5, tone))) * (.45 + .55 * clamp(lum, 0., 1.6)), max(red, pink)); }          // гүлдің түсі әр жерде өзінше
	if (kind == 0) { float g = dot(c, vec3(.30, .59, .11)); c = mix(vec3(g), c, 1.24) * vec3(.86, .97, .80); }          // шалғын қанық жасыл болсын
	if (petal.a > .01) c = mix(c, petal.rgb * (.55 + .55 * lum), petal.a * smoothstep(.52, .80, t_) * step(.42, hash12(floor(UV * 46.) + tone * 91.)) * .9);
	c *= mix(.34, 1.10, smoothstep(0., .62, t_));          // түбі көлеңкеде
	float dim = 1. - clamp(sun_dir.y * 6. + .5, 0., 1.); c = mix(c, vec3(dot(c, vec3(.30, .55, .15))) * vec3(.92, 1., .84), dim * .62);
	vec3 up = normalize((VIEW_MATRIX * vec4(gn, 0.)).xyz), N = normalize(NORMAL) * (FRONT_FACING ? 1. : -1.); vec2 e = nm.xy * 2. - 1.; vec3 right = normalize(cross(up, N) + 1e-4); N = normalize(N * .55 + up * .85 + right * e.x * .7 - up * e.y * .35);
	c *= 1. - damp * .16; ALBEDO = clamp(c, 0., 1.); NORMAL = N; ROUGHNESS = mix(.78, .48, damp); SPECULAR = .22 + .2 * damp; AO = mix(.35, 1., smoothstep(0., .6, t_)); AO_LIGHT_AFFECT = .45; EMISSION = mix(vec3(.10, .58, .52), vec3(.34, .60, .24), tone) * gl_ * pow(max(t_, 0.), 2.4) * .30;
}
void light() {
	float nl = dot(NORMAL, LIGHT), s = LIGHT_IS_DIRECTIONAL ? sh : 1., back = pow(clamp(dot(-VIEW, LIGHT), 0., 1.), 3.); vec3 l = LIGHT_COLOR * max(ATTENUATION * s, LIGHT_IS_DIRECTIONAL ? dap_ * 1.9 : 0.);
	DIFFUSE_LIGHT += l * (clamp(nl * .80 + .20, 0., 1.) + vec3(.70, .85, .30) * back * .9 * t_) / PI; vec3 h = normalize(VIEW + LIGHT); SPECULAR_LIGHT += l * pow(clamp(dot(NORMAL, h), 0., 1.), 22.) * .03 * t_;
}
