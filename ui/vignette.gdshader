shader_type canvas_item;
// Соққы тигенде экран шетіне жайылатын жұмсақ қызыл көлеңке.
uniform float amount = 0.0;
uniform vec3 tint : source_color = vec3(0.72, 0.05, 0.02);

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float d = length(p * vec2(0.82, 0.94));
	float edge = smoothstep(0.38, 1.22, d);
	COLOR = vec4(tint * (1.0 - edge * 0.45), edge * clamp(amount, 0.0, 1.0) * 0.9);
}
