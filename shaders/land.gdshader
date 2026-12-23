shader_type spatial;
// Жазғы жер: шым, соқпақ, жартас, құм. COLOR: r соқпақ, g жартас, b құм.
uniform sampler2D turf_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D turf_n : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D soil_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D soil_n : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_n : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sand_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sand_n : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform vec3 turf_tint = vec3(1.0);
uniform vec3 dry_tint = vec3(1.25, 1.1, 0.75);
uniform float level = 0.0;
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
}

vec3 flat_n(sampler2D t, vec2 uv, out float h) {
	vec3 s = texture(t, uv).xyz;
	h = s.z;
	return vec3(s.x * 2.0 - 1.0, 0.0, -(s.y * 2.0 - 1.0));
}

void fragment() {
	vec3 n = normalize(wn);
	float macro = texture(clouds, wp.xz * 0.006).r;
	float mid = texture(clouds, wp.xz * 0.045).g;
	float far = smoothstep(25.0, 90.0, -VERTEX.z);
	float ht, hs, hd, hr;
	vec3 nt = flat_n(turf_n, wp.xz * 0.42, ht) * (1.0 - far * 0.7);
	vec3 ns = flat_n(soil_n, wp.xz * 0.3, hs);
	vec3 nd = flat_n(sand_n, wp.xz * 0.22, hd);
	vec3 turf = mix(texture(turf_c, wp.xz * 0.42).rgb, texture(turf_c, wp.xz * 0.071).rgb, 0.35 + far * 0.4);
	turf *= mix(turf_tint, dry_tint, smoothstep(0.35, 0.7, macro * 0.6 + mid * 0.4)) * (0.8 + 0.4 * mid);
	vec3 soil = texture(soil_c, wp.xz * 0.3).rgb;
	vec3 sand = texture(sand_c, wp.xz * 0.22).rgb;
	// Жартас үш жақтан түседі
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 q = wp * 0.13;
	vec3 rock = texture(rock_c, q.zy).rgb * w.x + texture(rock_c, q.xz).rgb * w.y + texture(rock_c, q.xy).rgb * w.z;
	vec3 r1 = texture(rock_n, q.zy).xyz, r2 = texture(rock_n, q.xz).xyz, r3 = texture(rock_n, q.xy).xyz;
	hr = r1.z * w.x + r2.z * w.y + r3.z * w.z;
	vec3 nr = vec3(0.0, r1.y * 2.0 - 1.0, r1.x * 2.0 - 1.0) * w.x + vec3(r2.x * 2.0 - 1.0, 0.0, 1.0 - r2.y * 2.0) * w.y + vec3(r3.x * 2.0 - 1.0, r3.y * 2.0 - 1.0, 0.0) * w.z;
	rock *= 0.75 + 0.5 * texture(clouds, vec2(wp.x + wp.z, wp.y * 2.0) * 0.02).g;
	float a = smoothstep(0.35, 0.65, COLOR.r + (hs - ht) * 0.45 + (mid - 0.5) * 0.5);
	float b = smoothstep(0.35, 0.65, COLOR.b + (mid - 0.5) * 0.5);
	float c = smoothstep(0.38, 0.62, COLOR.g + (hr - 0.5) * 0.5 + (mid - 0.5) * 0.4);
	vec3 col = mix(mix(mix(turf, soil, a), sand, b), rock, c);
	vec3 bend = mix(mix(mix(nt * 0.7, ns, a), nd, b), nr * 1.3, c);
	float wet = smoothstep(level + 0.55, level + 0.05, wp.y + (mid - 0.5) * 0.3);
	ALBEDO = col * mix(1.0, 0.42, wet);
	ROUGHNESS = mix(0.93, 0.32, wet);
	SPECULAR = 0.35;
	AO = mix(1.0, mix(ht, 1.0, max(a, max(b, c))), 0.5 * (1.0 - far));
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + bend), 0.0)).xyz);
}
