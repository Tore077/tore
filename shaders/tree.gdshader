shader_type spatial;
render_mode cull_disabled;
uniform float sway = 0.03;

void vertex() {
	float seed = MODEL_MATRIX[3].x + MODEL_MATRIX[3].z;
	float a = sin(TIME * 1.1 + seed) + 0.5 * sin(TIME * 2.7 + seed * 1.7);
	VERTEX.xz += vec2(a, a * 0.6) * sway * VERTEX.y * VERTEX.y * 0.12;
}

void fragment() {
	// Камераға тым жақын бұтақ көріністі жаппасын: біртіндеп мөлдірленеді
	float d = length(VERTEX);
	float grid = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
	if (grid > smoothstep(2.2, 6.0, d)) { discard; }
	ALBEDO = FRONT_FACING ? COLOR.rgb : COLOR.rgb * 0.4;
	ROUGHNESS = 0.9;
}
