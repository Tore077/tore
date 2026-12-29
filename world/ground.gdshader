shader_type spatial;
render_mode cull_back, depth_draw_opaque;
#include "res://world/common.gdshaderinc"
uniform sampler2D height_map : filter_nearest, repeat_disable;
uniform sampler2D normal_map : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D color_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D m1_map : filter_linear_mipmap, repeat_disable;
uniform sampler2D m2_map : filter_linear_mipmap, repeat_disable;
uniform sampler2D light_map : filter_linear, repeat_disable;
uniform sampler2D misc_map : filter_linear, repeat_disable;
uniform sampler2DArray tiles : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float forest_far = 2600.; uniform vec4 bare = vec4(0., 0., 1., 0.);          // bare: үңгір едені (x, z, радиус, күші): шөптің орнына топырақ
varying vec3 wp;
varying float near_;
varying vec4 keep;                  // x күн, y жылтырдың күші, z сәуле өткізу, w жылтыр
varying float lawn_;                // шөп: жылтырамайды, күнге қарсы қарағанда жарық өткізеді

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
vec4 tile(vec2 uv, float l) { return texture(tiles, vec3(uv, l)); }
void add(inout vec4 a, inout float s, vec4 t, float w) { a += t * w; s += w; }

void fragment() {
	vec2 uv = world_uv(wp.xz); vec4 a = texture(m1_map, uv), b = texture(m2_map, uv); vec3 col = texture(color_map, uv).rgb; vec4 lm = texture(light_map, uv); vec4 mi = texture(misc_map, uv);
	vec2 nn = texture(normal_map, uv).rg * 2. - 1.; vec3 n = vec3(nn.x, sqrt(max(.02, 1. - dot(nn, nn))), nn.y); n = normalize(n);
	float dist = near_; float dt = 1. - smoothstep(60., 420., dist), mid = 1. - smoothstep(500., 3600., dist);
	float rock = clamp(a.r * 1.15 + smoothstep(.80, .66, n.y) * .8, 0., 1.), snow = a.a, sand = a.b, grass = a.g, wood = b.r, lava = b.b, glass = b.a;
	float den = bare.w * smoothstep(bare.z, bare.z * .72, distance(wp.xz, bare.xy) + (vnoise(wp.xz / 2.7) - .5) * 5.); grass *= 1. - den; wood *= 1. - den; col = mix(col, vec3(.115, .085, .060) * (.75 + vnoise(wp.xz / 1.9) * .5), den);
	// жақын төсеніш: әр материал өз салмағымен
	vec2 p = wp.xz; vec4 t = vec4(0.); float s = .0001; vec2 q1 = p / 3.1, q2 = p / 23. + 3.7;
	if (dt > .01) {
		if (grass > .02) add(t, s, tile(q1, 4.), grass * (1. - wood * .8));
		if (wood > .02) add(t, s, tile(q1 * .9, 5.), wood);
		if (sand > .02) add(t, s, tile(p / 5.5, 2.), sand * 1.6);
		if (snow > .02) add(t, s, tile(p / 7., 3.), snow * 2.);
		float left = clamp(1. - grass - wood - sand - snow, .06, 1.); add(t, s, tile(p / 4., mi.a > .5 && col.r < .1 ? 7. : 6.), left);
	}
	t = t / s; vec4 t2 = tile(q2, 6.); vec4 soft = mix(vec4(.5, .5, .5, .5), t, dt); vec2 dn = (soft.xy - .5) * 1.5 + (t2.xy - .5) * .5 * mid; float lum = mix(1., .52 + soft.w * .96, .85) * mix(1., .78 + t2.w * .44, mid);
	float pv = vnoise(p / 13.) * .5 + vnoise(p / 37. + 5.) * .5, pw = vnoise(p / 5.2 + 9.); col *= mix(1., .74 + pv * .52, mid * .9) * mix(1., .88 + pw * .24, dt); col = mix(col, col * vec3(1.10, .98, .74), smoothstep(.48, .75, pv) * .55 * grass * mid);
	vec3 det = vec3(dn.x, 0., dn.y); float cav = mix(1., .55 + soft.z * .6, dt);
	if (rock > .02) {                // жартас: үш жақтан түсіріледі, екі масштабпен
		vec3 k = pow(abs(n), vec3(5.)); k /= k.x + k.y + k.z; vec4 x1 = tile(wp.zy / 9., 0.), y1 = tile(wp.xz / 9., 1.), z1 = tile(wp.xy / 9., 0.), x2 = tile(wp.zy / 61. + .3, 0.), z2 = tile(wp.xy / 61. + .6, 0.), y2 = tile(wp.xz / 61., 0.);
		vec3 d1 = vec3(0., -(x1.y - .5), x1.x - .5) * k.x + vec3(z1.x - .5, -(z1.y - .5), 0.) * k.z + vec3(y1.x - .5, 0., y1.y - .5) * k.y; vec3 d2 = vec3(0., -(x2.y - .5), x2.x - .5) * k.x + vec3(z2.x - .5, -(z2.y - .5), 0.) * k.z + vec3(y2.x - .5, 0., y2.y - .5) * k.y;
		vec2 h1 = x1.zw * k.x + y1.zw * k.y + z1.zw * k.z, h2 = x2.zw * k.x + y2.zw * k.y + z2.zw * k.z; float e = clamp(rock * 1.6 - .3 + (h1.x - .5) * .5, 0., 1.);
		det = mix(det, d1 * 2.2 * mix(.25, 1., dt) + d2 * 2.4 * mid, e); col = mix(col, strata(col, wp, n.y), e * mid * (1. - snow)); lum = mix(lum, (mix(1., .45 + h1.y * 1.1, mix(.35, 1., dt))) * mix(1., .55 + h2.y * .9, mid), e); cav = mix(cav, mix(1., .45 + h1.x * .7, dt) * mix(1., .55 + h2.x * .6, mid), e);
	}
	vec3 pk = patches(p); float gm = grass * (1. - rock) * (1. - snow); col = vivid(lush(col, .72 * gm), mix(1.16, 1.06, rock)) * 1.02; col = mead(col, pk, gm * mix(.35, 1., mid));
	float soil = pk.z * gm * (1. - wood) * dt * .8; col = mix(col, vec3(.155, .108, .064) * (.75 + vnoise(p / 1.3) * .5), soil); col = mix(col, vec3(.150, .098, .050) * (.62 + pw * .8), wood * gm * dt * .62);          // топырақ дағы; орман ішінде түскен жапырақ
	n = normalize(n + det); vec3 alb = col * lum; alb *= mix(1., (.60 + tile(p / 8.3, 4.).w * .80) * (.74 + vnoise(p / 3.4) * .52), gm * mid * (1. - dt * .45)); alb *= 1. - gm * dt * (1. - soil) * .30;          // алыстан да шөптің түйдегі білінсін; түбі қоюырақ
	float tg = gm * (1. - soil) * smoothstep(12., 48., dist) * (1. - smoothstep(280., 1000., dist)); if (tg > .01) { float h0 = tuft(p), hx = tuft(p + vec2(.35, 0.)), hz = tuft(p + vec2(0., .35)); n = normalize(n + vec3(h0 - hx, 0., h0 - hz) * 1.0 * tg); alb *= mix(1., .62 + .74 * h0, tg * .85) * mix(1., .80 + .42 * vnoise(p / 7.3 + 2.), tg); }
	alb = mix(alb, alb * vec3(.92, 1.04, .80), grass * dt * (soft.w - .5) * .8);
	float far_wood = wood * smoothstep(forest_far * .8, forest_far * 1.05, dist); alb = mix(alb, alb * vec3(.40, .47, .36), far_wood * .85); n = normalize(mix(n, normalize(n + (vec3(vnoise(p / 11.), .0, vnoise(p / 11. + 40.)) - vec3(.5, 0., .5)) * 1.4), far_wood * mid));
	float wet = b.g * .6 + smoothstep(2.2, .1, wp.y) * step(-2., wp.y) * .8; alb *= 1. - wet * .38; float under = smoothstep(.2, -6., wp.y); alb = mix(alb, alb * vec3(.55, .8, .78), under);
	float rough = mix(.96, .82, rock); rough = mix(rough, .62, snow); rough = mix(rough, .42, clamp(wet, 0., 1.) * .8); rough = mix(rough, .10 + .3 * (1. - soft.z), glass);
	ALBEDO = clamp(alb, 0., 1.); ROUGHNESS = rough; SPECULAR = mix(.28, .6, glass); AO = lm.b * cav; AO_LIGHT_AFFECT = .35; NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz);
	float heat = lava * (.55 + .6 * vnoise(p / 6. + wind.w * .03)) * (1.2 - soft.z * dt); EMISSION = vec3(1., .22, .03) * pow(max(heat, 0.), 1.6) * 5.5 + vec3(1., .5, .1) * pow(max(heat - .55, 0.), 2.) * 14.;
	lawn_ = gm; keep = vec4(sun_open(lm.rg) * cloud_shade(p), cav * (1. - max(gm, wood) * .92), snow * .25 + sand * .08, rough);
}

void light() {
	float nl = dot(NORMAL, LIGHT), sh = LIGHT_IS_DIRECTIONAL ? keep.x : 1.; float d = clamp(mix(nl, (nl + .4) / 1.96, keep.z), 0., 1.);
	vec3 h = normalize(VIEW + LIGHT); float nh = clamp(dot(NORMAL, h), 0., 1.), nv = max(dot(NORMAL, VIEW), .05), f = .04 + .96 * pow(1. - clamp(dot(VIEW, h), 0., 1.), 5.); vec3 l = LIGHT_COLOR * ATTENUATION * sh;
	float back = pow(clamp(dot(-VIEW, LIGHT), 0., 1.), 4.); DIFFUSE_LIGHT += l * (d + vec3(.75, .85, .28) * back * lawn_ * .45) / PI; SPECULAR_LIGHT += l * clamp(nl, 0., 1.) * ggx(nh, max(keep.w, .08)) * f / (4. * nv * max(nl, .05) + .1) * .5 * keep.y;
}
