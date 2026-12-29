shader_type canvas_item;
// Кино түсі: көлеңке сәл салқын, жарық жылы, шеті күңгірт, өте ұсақ дән. Қанықтықты азайтпайды.
uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
uniform float warm = 0.; uniform float night = 0.;
float h12(vec2 p) { vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb; float l = dot(c, vec3(.30, .59, .11));
	c = mix(c, c * vec3(.90, .98, 1.13), (1. - smoothstep(.0, .42, l)) * .55); c = mix(c, c * vec3(1.075, 1.01, .90), smoothstep(.45, .95, l) * (.45 + warm * .55));          // көлеңке мен жарықтың реңкі бөлек
	c = mix(c, c * c * (3. - 2. * c), .16);                                             // контраст: ортасы ғана
	vec2 q = SCREEN_UV - .5; float v = dot(q, q); c *= 1. - smoothstep(.16, .62, v) * mix(.42, .58, night);
	c += (h12(FRAGCOORD.xy + fract(TIME) * 61.) - .5) * .020 * (1. - l * .6);
	COLOR = vec4(max(c, vec3(0.)), 1.);
}
