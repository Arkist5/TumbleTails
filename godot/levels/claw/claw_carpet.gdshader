shader_type spatial;
render_mode diffuse_burley, shadows_disabled;

// That arcade carpet: planets, zigzags and dots that glow a little in the dark.
varying vec3 world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 q = world.xz / 4.2;
	vec2 cell = floor(q);
	vec2 p = fract(q) - 0.5;
	float h = hash(cell);
	float px = max(length(dFdx(q)), length(dFdy(q)));
	float a = h * TAU;
	p = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * p;
	float shape;
	if (h < 0.4) {
		shape = smoothstep(px, -px, abs(p.y + 0.12 * abs(fract(p.x * 4.0) - 0.5) * 2.0 - 0.06) - 0.03) * step(abs(p.x), 0.36);
	} else if (h < 0.72) {
		shape = max(smoothstep(px, -px, length(p) - 0.13), smoothstep(px, -px, abs(length(p * vec2(0.45, 1.6)) - 0.15) - 0.02));
	} else {
		shape = smoothstep(px, -px, length(p) - 0.07);
	}
	vec3 ink = 0.5 + 0.5 * cos(TAU * (vec3(hash(cell + 3.0)) + vec3(0.92, 0.62, 0.30)));
	shape *= smoothstep(0.30, 0.05, px);
	ALBEDO = mix(vec3(0.014, 0.006, 0.034), ink * 0.11, shape);
	EMISSION = ink * shape * 0.018 + vec3(0.012, 0.003, 0.022) * smoothstep(36.0, 10.0, length(world.xz));
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
}
