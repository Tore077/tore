shader_type spatial;
render_mode cull_disabled;
// Шырша бұтағы.
uniform sampler2D pic : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform vec3 tint = vec3(1.0);
varying float seed;

void vertex() {
	seed = fract(MODEL_MATRIX[3].x * 0.37 + MODEL_MATRIX[3].z * 0.71);
	float a = sin(TIME * 1.2 + seed * 30.0 + VERTEX.y * 0.6) + 0.4 * sin(TIME * 3.1 + VERTEX.x * 2.0);
	VERTEX.xz += vec2(a, a * 0.5) * 0.012 * VERTEX.y * smoothstep(0.0, 1.0, length(VERTEX.xz));
}

void fragment() {
	float d = length(VERTEX);
	float grid = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
	if (grid > smoothstep(0.9, 2.2, d)) { discard; }
	vec4 c = texture(pic, UV);
	vec2 px = dFdx(UV) * 512.0;
	vec2 py = dFdy(UV) * 512.0;
	float lod = max(0.0, 0.5 * log2(max(dot(px, px), dot(py, py)) + 0.0001));
	ALPHA = c.a * (1.0 + lod * 0.35);
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	ALBEDO = c.rgb * tint * COLOR.rgb * (0.8 + 0.5 * seed);
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	BACKLIGHT = vec3(0.05, 0.07, 0.02);
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
	AO = COLOR.a;
}
