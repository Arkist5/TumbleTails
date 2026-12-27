shader_type sky;

// Deep space seen from above: violet and teal cloud, and stars down there as well as up here.
uniform sampler2D cloud_map : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec3 deep : source_color = vec3(0.075, 0.055, 0.19);
uniform vec3 violet : source_color = vec3(0.36, 0.20, 0.60);
uniform vec3 teal : source_color = vec3(0.10, 0.42, 0.52);
uniform vec3 rose : source_color = vec3(0.78, 0.36, 0.55);

uniform vec4 cast_ = vec4(1.0);

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

vec3 stars(vec2 p, float size, float most) {
	vec2 cell = floor(p);
	vec2 f = fract(p) - 0.5;
	float h = hash(cell);
	vec2 off = (vec2(hash(cell + 3.1), hash(cell + 8.7)) - 0.5) * 0.7;
	vec2 q = f - off;
	float big = size * mix(0.35, 1.0, fract(h * 57.0));
	float strength = 0.60 + 0.35 * fract(h * 31.0);
	float glow = smoothstep(big, 0.0, length(q));
	// The big ones have four soft points.
	float cross_ = smoothstep(big * 3.0, 0.0, abs(q.x) + abs(q.y) * 9.0) + smoothstep(big * 3.0, 0.0, abs(q.y) + abs(q.x) * 9.0);
	vec3 tint = mix(vec3(1.0, 0.82, 0.62), vec3(0.72, 0.88, 1.0), fract(h * 91.0));
	return tint * (glow * glow + cross_ * 0.35 * step(0.8, fract(h * 57.0))) * step(1.0 - most, h) * strength;
}

void sky() {
	vec3 d = EYEDIR;
	// Stereographic projection from above: the cloud river continues across
	// the horizon instead of folding back onto itself at eye level.
	vec2 p = d.xz * (1.92 / max(1.0 - d.y, 0.08));
	float a = texture(cloud_map, p * 0.16).z;
	float b = texture(cloud_map, p * 0.33 + 0.37).z;
	float c = texture(cloud_map, p * 0.75 + a * 0.12).z;
	float river = smoothstep(0.36, 0.80, a * 0.6 + b * 0.3 + c * 0.22);
	vec3 colour = mix(deep, violet * 0.75, smoothstep(0.28, 0.75, b));
	colour = mix(colour, teal, smoothstep(0.42, 0.85, a) * 0.75);
	colour = mix(colour, rose, river * smoothstep(0.45, 0.8, b) * 0.5);
	colour *= 0.55 + 0.75 * c;
	// Twinkling stars live on the night-side mesh. The nebula changes only with gravity.
	if (!AT_CUBEMAP_PASS) {
		colour += stars(p * 15.0, 0.10, 0.35) * 0.8 + stars(p * 34.0 + 5.0, 0.13, 0.35) * 0.4;
	}
	COLOR = colour * cast_.rgb * (AT_CUBEMAP_PASS ? 1.6 : 1.0);
}
