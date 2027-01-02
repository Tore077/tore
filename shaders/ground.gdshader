shader_type spatial;
// Қар. COLOR.r: тапталған жол, COLOR.g: жартас.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 wp;
varying vec3 wn;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
}

void fragment() {
	float big = texture(grain, wp.xz * 0.03).r;
	float mid = texture(grain, wp.xz * 0.13 + 0.4).r;
	float fine = texture(grain, wp.xz * 0.7).r;
	float path = smoothstep(0.3, 0.75, COLOR.r + (mid - 0.5) * 0.8);
	float rock = smoothstep(0.35, 0.6, COLOR.g + (mid - 0.5) * 0.7);
	vec2 b = (texture(relief, wp.xz * 0.05).xy * 2.0 - 1.0) * 0.22;
	b += (texture(relief, wp.xz * 0.21 + 0.4).xy * 2.0 - 1.0) * mix(0.10, 0.28, max(path, rock));
	b += (texture(relief, wp.xz * 0.9).xy * 2.0 - 1.0) * mix(0.05, 0.3, max(path * 0.7, rock));
	vec3 n = normalize(normalize(wn) + vec3(b.x, 0.0, b.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 snow = mix(vec3(0.50, 0.59, 0.76), vec3(0.70, 0.77, 0.89), smoothstep(0.3, 0.7, big * 0.6 + mid * 0.4));
	vec3 trod = mix(vec3(0.24, 0.24, 0.29), vec3(0.44, 0.48, 0.58), smoothstep(0.35, 0.62, fine * 0.6 + mid * 0.4));
	vec3 stone = mix(vec3(0.09, 0.10, 0.15), vec3(0.24, 0.26, 0.34), fine);
	ALBEDO = mix(mix(snow, trod, path * 0.85), stone, rock);
	ROUGHNESS = mix(0.78, 0.92, max(rock, path * 0.5));
	// Айға шағылысқан қар түйірлері
	vec2 cell = floor(wp.xz * 34.0);
	float r = hash(cell);
	float dotted = smoothstep(0.4, 0.05, length(fract(wp.xz * 34.0) - 0.5));
	float spark = step(0.972, r) * dotted * pow(max(0.0, sin(r * 900.0 + dot(VIEW, vec3(31.0, 17.0, 23.0)))), 14.0);
	EMISSION = vec3(0.75, 0.88, 1.0) * spark * smoothstep(14.0, 2.0, -VERTEX.z) * (1.0 - rock) * (1.0 - path * 0.7);
}
