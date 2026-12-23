shader_type spatial;
render_mode cull_disabled;
// Кейіпкерлердің беті: қабыршақ, мата, жүн бедері сүйекпен бірге қозғалады (CUSTOM0: тыныш қалпындағы орын).
uniform vec4 tint : source_color = vec4(1.0);
uniform float glow = 0.0;
uniform float facet = 0.0;
uniform float snow = 0.0;
uniform float rim = 0.1;
uniform float flash = 0.0;
uniform float metal = 0.0;
uniform vec3 rim_tint : source_color = vec3(0.7, 0.78, 0.9);
uniform sampler2D pic : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float size = 1.0;
uniform float depth = 0.0;
uniform float soft = 0.0;
varying vec3 p;
varying vec3 pn;

void vertex() {
	p = CUSTOM0.xyz;
	pn = CUSTOM1.xyz;
}

void fragment() {
	vec3 w = pow(abs(normalize(pn + 0.0001)), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 q = p * size;
	vec3 t = texture(pic, q.zy).rgb * w.x + texture(pic, q.xz).rgb * w.y + texture(pic, q.xy).rgb * w.z;
	vec3 a = texture(relief, q.zy).xyz * w.x + texture(relief, q.xz).xyz * w.y + texture(relief, q.xy).xyz * w.z;
	vec3 u = normalize(cross(NORMAL, vec3(0.03, 1.0, 0.02)));
	vec3 v = cross(u, NORMAL);
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	NORMAL = normalize(NORMAL + (u * (a.x * 2.0 - 1.0) + v * (a.y * 2.0 - 1.0)) * depth);
	float k = min(depth * 1.6, 1.0);
	vec3 c = tint.rgb * COLOR.rgb * mix(vec3(1.0), t * 1.75, k);
	AO = mix(1.0, 0.45 + a.z * 0.75, k);
	ALBEDO = mix(c, vec3(1.0), flash);
	ROUGHNESS = mix(mix(0.82, 0.6 + 0.35 * (1.0 - a.z), k * 0.6), 0.34, metal);
	METALLIC = metal * 0.85;
	SPECULAR = 0.4;
	SSS_STRENGTH = soft;
	float r = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = c * glow + rim_tint * r * rim * 0.35 + vec3(flash * 0.6);
}
