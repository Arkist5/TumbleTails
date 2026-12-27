shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_disabled, depth_draw_never, shadows_disabled;
// Wet stone: a paw print or a splat that dries from its edge inwards.

varying flat vec4 look;

void vertex() {
	look = INSTANCE_CUSTOM;
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Stones bulge a little over the flat floor that is walked on: come a hand's width nearer to the eye.
	VERTEX -= normalize(VERTEX) * 0.09;
	NORMAL = (MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

float blob(vec2 p, vec2 at, vec2 size) {
	return (length((p - at) / size) - 1.0) * min(size.x, size.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float off;
	if (look.y < 0.5) {
		off = blob(p, vec2(0.0, -0.18), vec2(0.46, 0.38));
		off = min(off, blob(p, vec2(-0.50, 0.28), vec2(0.17, 0.21)));
		off = min(off, blob(p, vec2(-0.18, 0.52), vec2(0.18, 0.23)));
		off = min(off, blob(p, vec2(0.18, 0.52), vec2(0.18, 0.23)));
		off = min(off, blob(p, vec2(0.50, 0.28), vec2(0.17, 0.21)));
	} else {
		float a = atan(p.y, p.x);
		off = length(p) - 0.62 - 0.13 * sin(a * 3.0 + look.y * 5.0) - 0.08 * sin(a * 7.0 + look.y * 11.0);
	}
	float dry = look.z * look.z;
	float edge = max(fwidth(off), 0.04);
	float inside = 1.0 - smoothstep(-edge, edge, off + dry * 0.3);
	ALBEDO = vec3(0.035, 0.05, 0.07);
	ALPHA = inside * look.x * 0.72 * (1.0 - dry) * smoothstep(0.0, 0.03, look.z);
}
