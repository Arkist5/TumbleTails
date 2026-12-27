shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled, unshaded, fog_disabled;

// The net that keeps the ball in play. You only see it where the ball just hit it.
uniform vec4 hits[4];
uniform float mesh_size = 0.34;
varying vec3 at;

void vertex() {
	at = VERTEX;
	for (int i = 0; i < 4; i++) {
		float age = hits[i].w;
		float far = distance(VERTEX, hits[i].xyz);
		VERTEX += NORMAL * exp(-far * far * 0.55) * exp(-age * 4.0) * cos(age * 22.0) * 0.55;
	}
}

void fragment() {
	vec2 p = vec2(UV.x + UV.y, UV.x - UV.y) * 0.7071 / mesh_size;
	vec2 cell = abs(fract(p) - 0.5);
	vec2 w = fwidth(p);
	vec2 cord = smoothstep(vec2(0.42) - w, vec2(0.42) + w * 0.2, cell);
	float seen = 0.0;
	for (int i = 0; i < 4; i++) {
		float far = distance(at, hits[i].xyz);
		seen += exp(-far * far * 0.42) * clamp(1.0 - hits[i].w * 1.5, 0.0, 1.0);
	}
	float always = at.z < -2.0 ? 0.07 * (1.0 - smoothstep(0.4, 3.2, at.y)) : 0.0;
	ALBEDO = vec3(1.0, 0.95, 0.80);
	ALPHA = max(cord.x, cord.y) * clamp(seen * 0.85 + always, 0.0, 0.85);
}
