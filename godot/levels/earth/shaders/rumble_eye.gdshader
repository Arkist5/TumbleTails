shader_type spatial;
render_mode unshaded, cull_back;

// The giant's eyes. UV runs -1..1 across the ball. The lid opens from the line where it is carved.
uniform float open = 0.0;
uniform vec2 look = vec2(0.0);
uniform vec3 amber : source_color = vec3(1.0, 0.66, 0.18);

void fragment() {
	vec2 p = vec2(UV.x, 1.0 - UV.y);
	float lid = mix(-0.75, 0.85, open) - p.x * p.x * 0.35;
	if (p.y > lid || open < 0.02) {
		discard;
	}
	float ring = length(p - look * 0.3);
	vec3 colour = mix(vec3(1.0, 0.92, 0.55), amber, smoothstep(0.1, 0.75, ring));
	colour *= mix(0.25, 1.0, smoothstep(1.05, 0.7, length(p)));
	colour = mix(vec3(0.07, 0.03, 0.02), colour * 2.0, smoothstep(0.30, 0.35, ring));
	colour += vec3(1.0) * smoothstep(0.13, 0.08, length(p - look * 0.3 - vec2(-0.16, 0.18)));
	ALBEDO = colour;
}
