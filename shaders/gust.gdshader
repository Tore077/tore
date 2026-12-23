shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
// Жел ағыны: ұзын жарық сызықтар алға қарай ағады.
uniform float strong = 1.0;
varying float seed;
varying float along;
varying float dist;

void vertex() {
	seed = fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.98, 78.23))) * 43758.5);
	along = UV.y;
	dist = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

void fragment() {
	float p = fract(seed + TIME * 0.55);
	float w = smoothstep(0.35, 0.0, abs(along - p * 1.7 + 0.35));
	float side = smoothstep(0.5, 0.0, abs(UV.x - 0.5));
	ALBEDO = mix(vec3(0.55, 0.78, 0.92), vec3(0.95, 0.98, 1.0), seed);
	ALPHA = (0.10 + w) * side * (0.45 + 0.55 * seed) * strong * smoothstep(3.0, 12.0, dist) * smoothstep(260.0, 110.0, dist);
}
