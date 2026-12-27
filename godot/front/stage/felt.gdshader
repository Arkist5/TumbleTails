shader_type spatial;
render_mode diffuse_burley, specular_disabled;

// Pressed wool felt: a mottled colour, a little nap that catches the light at the edges.
uniform vec3 colour : source_color = vec3(1.0);
uniform float grain = 38.0;

varying vec3 local;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	local = VERTEX;
}

void fragment() {
	float near = 1.0 - smoothstep(6.0, 22.0, -VERTEX.z);
	float cloudy = noise(local * 2.3) - 0.5;
	float fibre = noise(local * grain) - 0.5;
	vec3 base = colour * (1.0 + cloudy * 0.14 + fibre * 0.26 * near);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	ALBEDO = base;
	ROUGHNESS = 1.0;
	NORMAL = normalize(NORMAL + (vec3(noise(local * grain + 7.0), noise(local * grain + 19.0), 0.5) - 0.5) * 0.32 * near);
	EMISSION = base * rim * 0.14;
}
