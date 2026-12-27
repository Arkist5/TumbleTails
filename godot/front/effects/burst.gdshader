shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;

// One quad per particle. Its whole flight is worked out here from the moment it was born, so the
// script only touches a particle once. The instance matrix carries numbers, not a transform:
// [0] velocity, [1] gravity / drag / size, [2] spin / growth / stretch, [3] birthplace.
uniform float clock = 0.0;

varying flat vec3 tint;
varying flat float opacity;
varying flat float kind;
varying flat float age;
varying flat float seed;

const vec3 INK = vec3(0.0097, 0.0262, 0.0953);

void vertex() {
	float birth = INSTANCE_CUSTOM.x;
	float life = INSTANCE_CUSTOM.y;
	kind = INSTANCE_CUSTOM.z;
	seed = INSTANCE_CUSTOM.w;
	tint = COLOR.rgb;
	float t = clock - birth;
	age = clamp(t / max(life, 0.001), 0.0, 1.0);
	vec3 velocity = MODEL_MATRIX[0].xyz;
	vec3 body = MODEL_MATRIX[1].xyz;
	vec3 shape = MODEL_MATRIX[2].xyz;
	float slowed = body.y > 0.01 ? (1.0 - exp(-body.y * t)) / body.y : t;
	vec3 at = MODEL_MATRIX[3].xyz + velocity * slowed - vec3(0.0, 0.5 * body.x * t * t, 0.0);
	float size = body.z * mix(1.0, shape.y, 1.0 - pow(1.0 - age, 3.0));
	// Pop in fast, shrink away at the end.
	size *= smoothstep(0.0, 0.06, age);
	if (kind < 0.5 || kind > 4.5) {
		size *= 1.0 - smoothstep(0.65, 1.0, age);
	}
	vec3 centre = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	// A puff crossing the lens shouldn't cover an entire split view.
	opacity = COLOR.a * smoothstep(0.50, 1.65, -centre.z);
	vec2 corner = VERTEX.xy;
	if (kind > 3.5 && kind < 4.5) {
		vec3 way = (VIEW_MATRIX * vec4(velocity, 0.0)).xyz;
		vec2 along = normalize(way.xy + vec2(0.0001));
		corner = along * corner.y * shape.z + vec2(along.y, -along.x) * corner.x;
	} else {
		float turn = seed * 6.283 + shape.x * t;
		corner = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * corner;
		if (kind > 4.5 && kind < 5.5) {
			corner.y *= cos(t * (5.0 + 6.0 * seed) + seed * 20.0);
		}
	}
	// Sparks sit in front of the two bodies they came from: same place on the screen, a little nearer.
	// A stretched flash stays where it is, so it lights up behind them.
	float nearer = kind < 0.5 ? 0.45 : (kind > 1.5 && kind < 4.5 && !(kind > 2.5 && kind < 3.5 && shape.z > 1.5) ? 0.8 : 0.0);
	float closer = 1.0 - nearer / max(-centre.z, nearer * 2.0);
	VERTEX = (centre + vec3(corner * size, 0.0)) * closer;
	if (t < 0.0 || t > life) {
		VERTEX = vec3(0.0, 0.0, 1000.0);
	}
	NORMAL = vec3(0.0, 0.0, 1.0);
}

float star(vec2 p, float r) {
	// Distance to a rounded five-pointed star.
	const vec2 k1 = vec2(0.809016994, -0.587785252);
	const vec2 k2 = vec2(-k1.x, k1.y);
	p.x = abs(p.x);
	p -= 2.0 * max(dot(k1, p), 0.0) * k1;
	p -= 2.0 * max(dot(k2, p), 0.0) * k2;
	p.x = abs(p.x);
	p.y -= r;
	vec2 ba = 0.5 * vec2(-k1.y, k1.x) - vec2(0.0, 1.0);
	float h = clamp(dot(p, ba) / dot(ba, ba), 0.0, r);
	return length(p - ba * h) * sign(p.y * ba.x - p.x * ba.y);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	p.y = -p.y;
	float r = length(p);
	float edge = fwidth(r) + 0.005;
	vec3 colour = tint;
	float alpha = 1.0;
	if (kind < 0.5) {
		float d = star(p, 0.62) - 0.12;
		float w = fwidth(d) + 0.004;
		alpha = 1.0 - smoothstep(0.0, w, d - 0.1);
		float shine = smoothstep(0.35, -0.25, length(p - vec2(-0.12, 0.2)));
		colour = mix(tint * 1.7 + shine * 0.6, INK, smoothstep(-w, w, d));
	} else if (kind < 1.5) {
		// Dust: a soft ball lit from above that breaks up as it fades.
		float lump = noise(p * 2.4 + seed * 40.0) * 0.34;
		float ball = 1.0 - smoothstep(0.5, 0.98, r + lump * (0.5 + age));
		float light = 0.72 + 0.34 * smoothstep(-0.9, 0.9, p.y - p.x * 0.3 + lump);
		colour = tint * light * 1.3;
		alpha = ball * (1.0 - smoothstep(0.25, 1.0, age)) * 0.82;
	} else if (kind < 2.5) {
		colour = tint * 1.7;
		float width = 0.11 * (1.0 - age) * (1.0 - age);
		float ring = abs(r - 0.82) - width;
		alpha = (1.0 - smoothstep(-0.02, edge + 0.02, ring)) * (1.0 - age);
	} else if (kind < 3.5) {
		// A pointed pop with a clean edge that shrinks from the inside out.
		float rays = 0.5 + 0.5 * cos(atan(p.y, p.x) * 9.0 + seed * 6.0);
		float far = mix(0.45, 0.96, rays * rays) * (0.86 + 0.14 * cos(atan(p.y, p.x) * 4.0 + seed * 20.0));
		alpha = (1.0 - smoothstep(-0.05, 0.02, r - far)) * smoothstep(-0.12, 0.05, r - far * (age * 1.5 - 0.5)) * (1.0 - age * age);
		colour = mix(tint * 2.0, vec3(2.0), smoothstep(0.6, 0.0, r));
	} else if (kind < 4.5) {
		alpha = (1.0 - smoothstep(0.2, 0.95, abs(p.x))) * smoothstep(1.0, 0.2, abs(p.y)) * (1.0 - age);
		colour = tint * 1.7;
	} else if (kind < 5.5) {
		vec2 q = abs(p) - vec2(0.62, 0.4);
		alpha = 1.0 - smoothstep(0.0, 0.08, max(q.x, q.y));
		colour = tint * (FRONT_FACING ? 1.4 : 0.95);
	}
	ALBEDO = colour;
	ALPHA = alpha * opacity;
}
