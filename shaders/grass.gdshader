shader_type spatial;
render_mode cull_disabled, world_vertex_coords;
// Камерамен бірге жүретін шөп: әр түп биіктігін жердің картасынан алады.
uniform sampler2D ground : filter_linear, repeat_disable;   // r биіктік, g қалыңдық
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform vec2 origin;
uniform vec2 extent;
uniform float tile = 84.0;
uniform vec3 eye;
uniform vec3 feet;
uniform float tall = 1.0;
uniform float wind = 1.0;
uniform vec3 root : source_color = vec3(0.10, 0.12, 0.05);
uniform vec3 tip : source_color = vec3(0.45, 0.48, 0.22);
uniform vec3 dry : source_color = vec3(0.62, 0.54, 0.30);
varying float up;
varying float tone;
varying float seed;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 off = VERTEX - o;
	vec2 at = eye.xz + mod(o.xz - eye.xz + tile * 0.5, tile) - tile * 0.5;
	vec2 g = textureLod(ground, (at - origin) / extent, 0.0).rg;
	seed = fract(sin(dot(o.xz, vec2(12.98, 78.23))) * 43758.5);
	float d = distance(at, eye.xz);
	float macro = textureLod(clouds, at * 0.006, 0.0).r;
	float mid = textureLod(clouds, at * 0.045, 0.0).g;
	float k = step(seed, g.g) * smoothstep(tile * 0.5, tile * 0.34, d) * (0.45 + 0.9 * mid) * tall * mix(0.55, 1.0, g.g);
	up = COLOR.r;
	tone = smoothstep(0.35, 0.7, macro * 0.6 + mid * 0.4);
	float gust = textureLod(clouds, at * 0.012 + vec2(TIME * 0.035, TIME * 0.02), 0.0).g - 0.42;
	vec2 sway = (vec2(0.95, 0.4) * gust * 1.7 + vec2(sin(TIME * 2.1 + seed * 40.0), cos(TIME * 1.7 + seed * 30.0)) * 0.07) * wind;
	vec2 away = at - feet.xz;
	float near = smoothstep(0.75, 0.15, length(away));
	sway = mix(sway, normalize(away + 0.001) * 0.9, near);
	off *= k;
	off.xz += sway * up * up * k * 0.55;
	off.y *= 1.0 - near * 0.55 - dot(sway, sway) * 0.12;
	VERTEX = k < 0.02 ? vec3(at.x, -500.0, at.y) : vec3(at.x, g.r - 0.03, at.y) + off;
	NORMAL = normalize(vec3(sway.x * 0.4, 1.0, sway.y * 0.4) + normalize(vec3(off.x, 0.001, off.z)) * 0.35);
}

void fragment() {
	vec3 t = mix(tip, dry, clamp(tone * 0.75 + (seed - 0.5) * 0.5, 0.0, 1.0));
	ALBEDO = mix(root, t, up) * (0.75 + 0.5 * seed);
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.6));
	BACKLIGHT = t * 0.5 * up;
	ROUGHNESS = 0.8;
	SPECULAR = 0.2;
	AO = mix(0.35, 1.0, up);
}
