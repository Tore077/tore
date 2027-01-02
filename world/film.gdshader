shader_type canvas_item;
// Кино түсі: көлеңке сәл салқын, жарық жылы, шеті күңгірт, өте ұсақ дән. Қанықтықты азайтпайды.
uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
uniform float grim = 0.; uniform float warm = 0.; uniform float night = 0.;
float h12(vec2 p) { vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb; float l = dot(c, vec3(.30, .59, .11));
	c = mix(c, c * vec3(.90, .98, 1.13), (1. - smoothstep(.0, .42, l)) * .55); c = mix(c, c * vec3(1.075, 1.01, .90), smoothstep(.45, .95, l) * (.45 + warm * .55));          // көлеңке мен жарықтың реңкі бөлек
	// салқын күн: бәрі болат көк пен сұрға тартады, тек қызыл өз күшінде қалады
	float red = smoothstep(.10, .42, c.r - max(c.g, c.b) * 1.02) , skin = smoothstep(.02, .14, c.r - c.b) * (1. - smoothstep(.5, .8, abs(c.g - (c.r + c.b) * .5) / max(c.r - c.b, .02))); float l2 = dot(c, vec3(.30, .59, .11)); vec3 cold = mix(vec3(l2), c, mix(.60, .86, skin)) * mix(vec3(.91, .99, 1.10), vec3(.99, 1., 1.02), skin); c = mix(c, mix(cold, c * vec3(1.10, .92, .92), red), grim);
	c = mix(c, c * c * (3. - 2. * c), .16 + .10 * grim);                                             // контраст: ортасы ғана
	vec2 q = SCREEN_UV - .5; float v = dot(q, q); c *= 1. - smoothstep(.16, .62, v) * mix(.42, .58, night);
	c += (h12(FRAGCOORD.xy + fract(TIME) * 61.) - .5) * .020 * (1. - l * .6);
	COLOR = vec4(max(c, vec3(0.)), 1.);
}
