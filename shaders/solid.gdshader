shader_type spatial;
render_mode cull_disabled;
uniform vec4 tint : source_color = vec4(1.0);
uniform float glow = 0.0;
uniform float facet = 1.0;
uniform float snow = 0.0;
uniform float rim = 0.35;
uniform float flash = 0.0;
uniform float metal = 0.0;
uniform vec3 rim_tint : source_color = vec3(0.55, 0.68, 1.0);

void fragment() {
	vec3 f = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (dot(f, VIEW) < 0.0) { f = -f; }
	NORMAL = normalize(mix(NORMAL, f, facet));
	vec3 w = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec3 c = tint.rgb * COLOR.rgb;
	c = mix(c, vec3(0.72, 0.8, 0.95), smoothstep(0.35, 0.7, w.y) * snow);
	ALBEDO = mix(c, vec3(1.0), flash);
	ROUGHNESS = mix(0.85, 0.38, metal);
	METALLIC = metal * 0.75;
	float r = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = c * glow + rim_tint * r * rim * 0.4 + vec3(flash * 0.7);
}
