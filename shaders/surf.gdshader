shader_type spatial;
render_mode cull_disabled;
// Тас пен ағаш заттар: сурет үш жақтан түседі. own = 1 болса, суреті затпен бірге қозғалады.
uniform sampler2D pic : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 tint = vec3(1.0);
uniform float size = 0.3;
uniform float depth = 1.0;
uniform float own = 0.0;
uniform float rough = 0.9;
uniform float moss = 0.0;
varying vec3 p;
varying vec3 n;
varying vec3 gn;

void vertex() {
	gn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	p = own > 0.5 ? VERTEX : (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	n = own > 0.5 ? NORMAL : gn;
}

void fragment() {
	vec3 m = normalize(n);
	if (!FRONT_FACING) { m = -m; }
	vec3 w = pow(abs(m), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 q = p * size;
	vec3 c = texture(pic, q.zy).rgb * w.x + texture(pic, q.xz).rgb * w.y + texture(pic, q.xy).rgb * w.z;
	vec3 a = texture(relief, q.zy).xyz * w.x + texture(relief, q.xz).xyz * w.y + texture(relief, q.xy).xyz * w.z;
	vec3 t = normalize(cross(NORMAL, vec3(0.0, 1.0, 0.01)));
	vec3 b = cross(t, NORMAL);
	NORMAL = normalize(NORMAL + (t * (a.x * 2.0 - 1.0) + b * (a.y * 2.0 - 1.0)) * depth);
	c *= tint * COLOR.rgb * (0.7 + 0.6 * a.z);
	float up = smoothstep(0.35, 0.8, normalize(gn).y + (a.z - 0.5) * 0.6) * moss;
	ALBEDO = mix(c, vec3(0.12, 0.14, 0.055) * (0.6 + a.z), up);
	ROUGHNESS = rough;
	SPECULAR = 0.35;
}
