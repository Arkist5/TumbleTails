shader_type spatial;
render_mode diffuse_burley, specular_disabled;

// The ground is a patchwork quilt: padded squares in soft greens with stitched seams.
uniform float patch_size = 1.7;
uniform vec3 green_a : source_color = vec3(0.56, 0.78, 0.36);
uniform vec3 green_b : source_color = vec3(0.44, 0.7, 0.38);
uniform vec3 green_c : source_color = vec3(0.68, 0.83, 0.42);
uniform vec3 accent : source_color = vec3(0.4, 0.72, 0.62);

varying vec3 world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float ground(vec2 p) {
	// Flat where the sets stand (z near 0), rolling hills behind.
	float back = smoothstep(4.0, 16.0, -p.y);
	return back * (1.6 * noise(p * 0.13) + 2.4 * noise(p * 0.07 + 4.0)) - smoothstep(7.0, 12.0, p.y) * 2.0;
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float e = 0.25;
	float h = ground(world.xz);
	VERTEX.y += h;
	NORMAL = normalize(vec3(h - ground(world.xz + vec2(e, 0.0)), e, h - ground(world.xz + vec2(0.0, e))));
	world.y += h;
}

void fragment() {
	vec2 p = world.xz / patch_size;
	vec2 cell = floor(p);
	vec2 q = fract(p) - 0.5;
	float pick = hash(cell);
	vec3 base = pick < 0.36 ? green_a : (pick < 0.68 ? green_b : (pick < 0.93 ? green_c : accent));
	float near = 1.0 - smoothstep(14.0, 40.0, -VERTEX.z);
	// Every fourth patch has dots, every fifth has stripes.
	float print_pick = hash(cell + 9.0);
	vec2 d = fract(p * 5.0) - 0.5;
	if (print_pick < 0.2) {
		base = mix(base, base * 1.28, (1.0 - smoothstep(0.17, 0.21, length(d))) * near);
	} else if (print_pick < 0.34) {
		base = mix(base, base * 1.16, step(0.5, fract((p.x + p.y) * 4.0)) * near);
	}
	base *= 0.93 + 0.14 * noise(world.xz * 21.0) * near + 0.05 * noise(world.xz * 2.0);
	vec2 edge = 0.5 - abs(q);
	float seam = min(edge.x, edge.y);
	// Stitches run beside each seam.
	float along = edge.x < edge.y ? p.y : p.x;
	float dash = step(0.38, fract(along * 11.0));
	float line = smoothstep(0.014, 0.008, abs(seam - 0.052)) * dash;
	base = mix(base, vec3(0.96, 0.97, 0.86), line * near);
	base *= mix(1.0, 0.74, smoothstep(0.03, 0.0, seam));
	// Padding: each square swells up between its seams.
	vec2 puff = -sign(q) * smoothstep(0.17, 0.0, edge) * 0.55;
	vec3 lean = normalize((VIEW_MATRIX * vec4(-puff.x, 1.35, -puff.y, 0.0)).xyz);
	NORMAL = normalize(mix(NORMAL, lean + NORMAL * 0.8, 0.8 * near));
	ALBEDO = base;
	ROUGHNESS = 1.0;
}
