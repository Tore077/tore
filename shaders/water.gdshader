shader_type spatial;
// Су: тереңдігін жердің картасынан біледі, сондықтан мөлдір емес және аспанды көрсете алады.
uniform sampler2D ground : filter_linear, repeat_disable;
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform sampler2D waves : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec2 origin;
uniform vec2 extent;
uniform float level = 0.0;
uniform float chop = 0.35;
uniform float swell = 0.0;
uniform float foam = 0.6;
uniform vec3 shallow : source_color = vec3(0.22, 0.30, 0.26);
uniform vec3 deep : source_color = vec3(0.02, 0.055, 0.075);
varying vec3 wp;

float hump(vec2 p) {
	return sin(p.x * 0.09 + p.y * 0.05 + TIME * 0.9) * 0.55 + sin(p.y * 0.13 - p.x * 0.04 + TIME * 1.15) * 0.45 + sin((p.x + p.y) * 0.21 + TIME * 1.7) * 0.2;
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = hump(wp.xz);
	VERTEX.y += h * swell;
	wp.y += h * swell;
	vec2 e = vec2(0.8, 0.0);
	NORMAL = normalize(vec3((h - hump(wp.xz + e)) * swell / 0.8, 1.0, (h - hump(wp.xz + e.yx)) * swell / 0.8));
}

void fragment() {
	vec2 uv = (wp.xz - origin) / extent;
	float bed = texture(ground, uv).r;
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) { bed = -20.0; }
	float d = max(wp.y - bed, 0.0);
	vec2 a = texture(waves, wp.xz * 0.06 + TIME * vec2(0.012, 0.007)).xy + texture(waves, wp.xz * 0.17 - TIME * vec2(0.016, 0.022)).xy - 1.0;
	a += (texture(waves, wp.xz * 0.015 + TIME * 0.004).xy - 0.5) * 1.4;
	float dist = -VERTEX.z;
	vec3 n = normalize(vec3(a.x, 0.0, a.y) * chop * mix(1.0, 0.35, smoothstep(20.0, 140.0, dist)) + inverse(mat3(VIEW_MATRIX)) * NORMAL);
	vec3 c = mix(shallow, deep, 1.0 - exp(-d * 0.75));
	float lap = sin(d * 7.0 - TIME * 1.3 + texture(clouds, wp.xz * 0.05).g * 7.0) * 0.5 + 0.5;
	float fo = smoothstep(0.7, 0.0, d) * smoothstep(0.35, 0.75, texture(clouds, wp.xz * 0.35 + TIME * 0.02).g + lap * 0.25) * foam;
	if (swell > 0.5) {
		vec2 dr = vec2(wp.x * 0.7 + wp.z * 0.3, wp.z * 0.7 - wp.x * 0.3);
		float br = texture(clouds, dr * vec2(0.004, 0.011) + TIME * 0.006).g * 0.55 + texture(clouds, dr * vec2(0.021, 0.05) - TIME * 0.01).g * 0.45;
		fo += smoothstep(0.60, 0.78, br + (wp.y - level) * 0.022) * 0.75;
	}
	ALBEDO = mix(c, vec3(0.78, 0.82, 0.82), clamp(fo, 0.0, 1.0));
	ROUGHNESS = mix(0.06, 0.8, clamp(fo, 0.0, 1.0));
	SPECULAR = 0.5;
	METALLIC = 0.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
