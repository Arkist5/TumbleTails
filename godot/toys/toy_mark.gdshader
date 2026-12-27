shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
// Where a toy is coming down: a stitched ring that closes in, and four arrows pointing at the spot.

instance uniform vec4 tint : source_color = vec4(1.0, 0.8, 0.2, 1.0);
/// 0 just let go up there, 1 down.
instance uniform float close : hint_range(0.0, 1.0) = 0.0;
instance uniform float show : hint_range(0.0, 1.0) = 1.0;

const vec3 INK = vec3(0.0097, 0.0262, 0.0953);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float w = fwidth(r) * 1.2 + 0.004;
	float size = mix(0.88, 0.52, close);
	// Candy stripes: white and the colour of the toy, turning.
	float stripe = smoothstep(-0.1, 0.1, sin(a * 8.0 + TIME * 2.2));
	float ring = 1.0 - smoothstep(0.06 - w, 0.06 + w, abs(r - size));
	float edge = 1.0 - smoothstep(0.105 - w, 0.105 + w, abs(r - size));
	vec2 q = abs(p);
	if (q.y > q.x) {
		q = q.yx;
	}
	// Four arrows hopping in toward the spot.
	float along = q.x - 0.14 - 0.06 * abs(sin(TIME * 4.0));
	float arrow = max(q.y - along * 0.8, along - 0.2);
	float head = 1.0 - smoothstep(-w, w, arrow);
	float head_edge = 1.0 - smoothstep(-w, w, arrow - 0.05);
	float bright = max(ring, head);
	vec3 paint = mix(tint.rgb * 1.25, vec3(1.25), max(stripe * ring, head));
	float fill = (1.0 - smoothstep(size - w, size, r)) * 0.3;
	ALBEDO = mix(mix(tint.rgb, INK, max(edge, head_edge)), paint, bright);
	ALPHA = max(max(bright, max(edge, head_edge) * 0.8), fill) * show;
}
