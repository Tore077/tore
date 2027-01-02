shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
#include "res://world/common.gdshaderinc"
#include "res://world/ground.gdshaderinc"
// Шөп: орындары тұрақты, камераның айналасында қайталанып отырады, сондықтан кодқа салмағы жоқ.
uniform sampler2D color_map : source_color, filter_linear, repeat_disable;
uniform sampler2D m1_map : filter_linear, repeat_disable;
uniform sampler2D m2_map : filter_linear, repeat_disable; uniform float woods = 0.; uniform sampler2D plant : source_color, filter_linear_mipmap_anisotropic, repeat_disable;          // woods: 0 шалғын, 1 тек орман ішінде, 2 шалғынның жалпақ жапырағы, 3 құрғақ жердің масағы; 0-ден басқасының суреті бар (plants.webp)
uniform sampler2D light_map : filter_linear, repeat_disable;
uniform sampler2D normal_map : filter_linear, repeat_disable;
uniform vec2 ahead = vec2(0.);          // камера қараған жақ: артқы жаққа шөп салынбайды
uniform float tile_m = 64.; uniform vec2 range_m = vec2(0., 30.); uniform float tall = .5; uniform float thin = 1.;
uniform vec3 bloom_a : source_color = vec3(.9, .85, .6); uniform vec3 bloom_b : source_color = vec3(.75, .5, .8); uniform float bloom = .03; uniform float glow = 0.; uniform vec4 press = vec4(0., 0., 0., 1.); uniform vec4 bare = vec4(0., 0., 1., 0.);
varying float head_; varying float bl; varying float wood_; varying vec3 col; varying float t_; varying float gl_; varying float sh; varying float ao_; varying flat float fl;
uniform vec4 room = vec4(0., 0., 1., 0.); uniform vec2 room_h = vec2(0.);          // үйдің еденінен шөп өспесін: ортасы, бұрылысы, жарты ені
void vertex() {
	vec2 b = MODEL_MATRIX[3].xz; vec2 cp = CAMERA_POSITION_WORLD.xz; vec2 w = b + round((cp + ahead * tile_m * .30 - b) / tile_m) * tile_m; float d = distance(cp, w); float r = hash12(w * 1.7), r2 = hash12(w * 3.1 + 5.); vec2 uv = world_uv(w); float dens = 0., y = 0.; vec3 n = vec3(0., 1., 0.); bool can = d < range_m.y && d > range_m.x - 3. && (COLOR.b < .5 || r2 < bloom * 2.4) && (bare.w < .5 || distance(w, bare.xy) > bare.z * .86);
	vec3 pk = patches(w); wood_ = 0.; bl = COLOR.g; if (can) { dens = textureLod(m1_map, uv, 0.).g; wood_ = textureLod(m2_map, uv, 0.).r; dens = woods == 1. ? smoothstep(.25, .7, wood_) * smoothstep(.30, .62, vnoise(w / 8.5)) : dens * (1. - wood_ * .62) * (1. - pk.z * .9); if (woods == 2.) dens *= smoothstep(.46, .66, vnoise(w / 6.1 + 13.)) * .7; if (woods == 3.) dens *= smoothstep(.25, .8, pk.x) * smoothstep(.40, .62, vnoise(w / 11. + 31.)); if (r < dens * 1.15) { vec2 q = textureLod(normal_map, uv, 0.).rg * 2. - 1.; n = vec3(q.x, sqrt(max(.05, 1. - dot(q, q))), q.y); dens *= smoothstep(.55, .78, n.y); y = h_at(w); } } float edge = smoothstep(range_m.y, range_m.y * .72, d) * smoothstep(range_m.x - 3., range_m.x + 1., d + .01); bool on = can && r < dens * 1.15 && edge > .02 && abs(CAMERA_POSITION_WORLD.y - y) < range_m.y * 1.6; fl = step(r2, bloom * smoothstep(.45, .6, vnoise(w / 9.)) * 2.4);
	vec2 rq = w - room.xy; if (abs(rq.x * room.z - rq.y * room.w) < room_h.x && abs(rq.x * room.w + rq.y * room.z) < room_h.y) on = false;
	if (!on || (COLOR.b > .5 && fl < .5)) VERTEX = vec3(0., -1e4, 0.);
	else {
		float a = r * 6.283, ca = cos(a), sa = sin(a); float hh = tall * mix(.55, 1.35, vnoise(w / 7.)) * mix(.75, 1.2, r2) * edge * mix(1., 1.25, fl * COLOR.b); vec3 v = VERTEX; v.xz = vec2(v.x * ca - v.z * sa, v.x * sa + v.z * ca) * thin; v.y *= hh; v.xz *= mix(.8, 1.2, hh); float t = wind.w; float g = sin(t * 1.7 + w.x * .22 + w.y * .17) * .5 + sin(t * 3.9 + w.x * .7) * .22 + .35; v.xz += wind.xy * g * COLOR.r * COLOR.r * hh * (.35 + wind.z * 1.6);
		vec2 pd = w - press.xz; float pl = length(pd); float ps = smoothstep(press.w, press.w * .3, pl) * step(abs(press.y - y), 3.); v.xz = v.xz * (1. - ps * .45) + normalize(pd + .001) * ps * COLOR.r * .14; v.y *= 1. - ps * .78; vec3 p = vec3(w.x, y - .03, w.y) + v; VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.)).xyz; vec3 bn = vec3(NORMAL.x * ca - NORMAL.z * sa, NORMAL.y, NORMAL.x * sa + NORMAL.z * ca); NORMAL = normalize(n * 1.4 + bn * .55);
	}
	gl_ = glow > 0. ? glow * (.18 + .82 * smoothstep(.40, .72, vnoise(w / 6.5 + wind.w * .05))) * mix(1., .30, smoothstep(8., 45., d)) : 0.;          // Тылсым шөбі түнде шоқ-шоқ болып, баяу жарқырайды
	vec3 c = textureLod(color_map, uv, 0.).rgb; float v2 = vnoise(w / 3.3); col = mead(vivid(lush(c, .80), 1.20), pk, .85) * mix(vec3(.74, .84, .70), vec3(1.30, 1.18, .84), r2 * .55 + v2 * .45); if (woods > .5) col = vec3(1.04, 1., .92) * mix(.62, 1.28, r2) * mix(.82, 1.15, v2); else col = mix(col, col * vec3(.62, .72, .60), wood_ * .6); if (COLOR.b > .5 && COLOR.r > .985) col = COLOR.g > .9 ? vec3(.80, .52, .06) : mix(bloom_a, bloom_b, step(.55, vnoise(w / 14. + 9.))); t_ = COLOR.r; sh = sun_open(textureLod(light_map, uv, 0.).rg) * cloud_shade(w); head_ = step(.5, COLOR.b) * step(.985, COLOR.r); ao_ = COLOR.b > .5 ? 1. : mix(.32, 1., COLOR.r);
}
void fragment() {
	vec3 a;
	if (woods > .5) { vec2 px = fwidth(UV) * 1024.; vec4 p = texture(plant, UV); if (p.a * (1. + clamp(log2(max(px.x * 1., px.y)), 0., 4.) * .09) < .42) discard; a = p.rgb * (woods > 2.5 ? .50 : 1.) * col * mix(.86, 1.14, bl) * mix(.55, 1.12, smoothstep(0., .8, t_)); }
	else {
		float dry = smoothstep(.86, .97, bl); a = mix(col, dot(col, vec3(.35, .55, .10)) * vec3(1.75, 1.32, .66), dry * .75) * mix(.80, 1.18, fract(bl * 7.3));          // арасында құрғақ сабақ, әр сабақтың реңкі бөлек
		a *= mix(.40, 1.16, smoothstep(0., .85, t_)); a = mix(a, a * vec3(1.12, 1.06, .74), t_ * t_ * .5); a = mix(a, col, head_);
	}
	float dim = 1. - clamp(sun_dir.y * 6. + .5, 0., 1.); a = mix(a, vec3(dot(a, vec3(.30, .55, .15))) * vec3(.92, 1., .84), dim * .62);          // түнде көз түсті нашар ажыратады: шөп жасыл шамдай жанбасын
	ALBEDO = a; if (!FRONT_FACING) NORMAL = -NORMAL; NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0., 1., 0., 0.)).xyz, .46)); ROUGHNESS = woods > .5 ? .9 : .62; SPECULAR = (woods > .5 ? .06 : .3) * (1. - wood_ * .8); AO = ao_; AO_LIGHT_AFFECT = .55; EMISSION = mix(vec3(.10, .58, .52), vec3(.34, .60, .24), bl) * gl_ * pow(max(t_, 0.), 2.4) * .30;          // t_ сабақтың түбінде сәл теріс болып кетеді (MSAA): онсыз қара нүкте мен ақ дақ шығады
}
void light() {
	float nl = dot(NORMAL, LIGHT), s = LIGHT_IS_DIRECTIONAL ? sh : 1.; float back = pow(clamp(dot(-VIEW, LIGHT), 0., 1.), 4.); vec3 l = LIGHT_COLOR * ATTENUATION * s;
	DIFFUSE_LIGHT += l * (clamp(nl * .84 + .16, 0., 1.) + vec3(.75, .85, .28) * back * .8 * t_) / PI; vec3 h = normalize(VIEW + LIGHT); SPECULAR_LIGHT += l * pow(clamp(dot(NORMAL, h), 0., 1.), 26.) * .035 * t_;
}
