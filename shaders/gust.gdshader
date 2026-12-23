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
	// Сызық әрқашан камераға бетін беріп тұрады
	vec3 c = (MODEL_MATRIX * vec4(0.0, 0.0, VERTEX.z, 1.0)).xyz;
	vec3 axis = normalize(MODEL_MATRIX[2].xyz);
	vec3 side = normalize(cross(axis, CAMERA_POSITION_WORLD - c) + vec3(0.0001));
	dist = distance(CAMERA_POSITION_WORLD, c);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(c + side * VERTEX.x, 1.0);
}

void fragment() {
	float p = fract(seed + TIME * 0.55);
	float w = smoothstep(0.35, 0.0, abs(along - p * 1.7 + 0.35));
	float side = smoothstep(0.5, 0.0, abs(UV.x - 0.5));
	ALBEDO = mix(vec3(0.55, 0.78, 0.92), vec3(0.95, 0.98, 1.0), seed);
	ALPHA = (0.10 + w) * side * (0.28 + 0.36 * seed) * strong * smoothstep(3.0, 12.0, dist) * smoothstep(260.0, 110.0, dist);
}
