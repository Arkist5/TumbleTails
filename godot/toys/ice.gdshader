shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_always, shadows_disabled, specular_schlick_ggx;
// Clear ice: you can see who is in it. White at the edges, bubbles inside, cracks as it gives way.

instance uniform float cracks : hint_range(0.0, 1.0) = 0.0;

varying vec3 spot;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	spot = VERTEX;
}

void fragment() {
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.8);
	vec3 off = abs(spot - vec3(0.0, 0.5, 0.0)) * 2.0;
	// How near an edge of the block: the second furthest side out.
	float edge = max(min(max(off.x, off.y), off.z), min(off.x, off.y));
	float frost = smoothstep(0.62, 0.98, edge + (noise(spot * 9.0) - 0.5) * 0.22);
	float cloud = smoothstep(0.45, 0.8, noise(spot * 4.0 + 3.0)) * 0.22;
	float ridge = abs(noise(spot * 5.5 + 9.0) - 0.5);
	float crack = (1.0 - smoothstep(0.0, 0.03, ridge)) * smoothstep(0.15, 0.6, cracks * 1.3 - noise(spot * 2.0) * 0.5);
	vec3 half_way = normalize(reflect(-VIEW, NORMAL));
	vec3 world = (INV_VIEW_MATRIX * vec4(half_way, 0.0)).xyz;
	float shine = smoothstep(0.9, 0.97, dot(world, normalize(vec3(-0.4, 0.75, 0.5))));
	float white = clamp(frost + crack + cloud, 0.0, 1.0);
	ALBEDO = mix(vec3(0.42, 0.78, 0.98), vec3(0.93, 0.985, 1.0), white);
	EMISSION = vec3(0.35, 0.68, 0.9) * (0.12 + rim * 0.4) + vec3(shine * 0.8);
	ALPHA = clamp(0.24 + rim * 0.4 + frost * 0.55 + cloud + crack * 0.7 + shine * 0.6, 0.0, 0.94);
	ROUGHNESS = mix(0.06, 0.4, white);
	SPECULAR = 0.7;
}
