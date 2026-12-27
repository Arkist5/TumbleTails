shader_type spatial;
render_mode diffuse_burley;
// A glass eye with felt lids, drawn on one dome. x is across the face and mirrored per eye,
// so +x is always toward the outside.

uniform vec3 iris_tint : source_color;
uniform vec3 lid_tint : source_color;
uniform vec3 line_tint : source_color;
uniform sampler3D strands : repeat_enable, filter_linear_mipmap;
// upper edge, lower edge, slant (positive droops outward), bend (positive arches up)
instance uniform vec4 lids_l = vec4(1.2, -1.2, 0.0, 0.0);
instance uniform vec4 lids_r = vec4(1.2, -1.2, 0.0, 0.0);
// look x (toward the animal's left), look y, pupil size, dizziness
instance uniform vec4 gaze = vec4(0.0, 0.0, 1.0, 0.0);
instance uniform float wince = 0.0;

varying vec2 at;
varying float side;
varying flat vec4 lids;

float upper_edge(float x) {
	return lids.x - lids.z * x + lids.w * (1.0 - x * x);
}

float lower_edge(float x) {
	return lids.y - lids.z * x + lids.w * (1.0 - x * x);
}

float line_to(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	return length(p - a - ab * clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0));
}

void vertex() {
	side = UV2.x;
	at = vec2(UV.x * side, UV.y);
	lids = side > 0.0 ? lids_l : lids_r;
	float out_by = max(at.y - upper_edge(at.x), lower_edge(at.x) - at.y);
	VERTEX += NORMAL * 0.0045 * smoothstep(-0.04, 0.1, out_by);
}

void fragment() {
	vec2 p = at;
	float open_by = min(upper_edge(p.x) - p.y, p.y - lower_edge(p.x));
	float px = max(fwidth(open_by), 0.004);
	float lid = clamp(0.5 - open_by / px, 0.0, 1.0);

	vec2 q = p - vec2(gaze.x * side, gaze.y) * 0.30;
	float r = length(q * vec2(1.0, 0.94));
	float ring = 0.80;
	vec3 white = mix(vec3(0.97, 0.94, 0.90), vec3(0.62, 0.55, 0.60), smoothstep(0.2, 1.0, p.y) * 0.6 + smoothstep(0.75, 1.05, length(p)) * 0.5);
	vec3 iris = mix(iris_tint * 0.25, iris_tint * 1.5, smoothstep(0.35, -0.75, q.y));
	iris *= 0.85 + 0.15 * sin(atan(q.y, q.x) * 26.0) * smoothstep(0.35, 0.6, r);
	iris = mix(iris, vec3(0.02, 0.012, 0.018), smoothstep(ring - 0.17, ring - 0.02, r));
	float pupil = 0.50 * gaze.z;
	iris = mix(vec3(0.012, 0.008, 0.014), iris, smoothstep(pupil - 0.05, pupil + 0.05, r));
	vec3 c = mix(iris, white, smoothstep(ring - 0.025, ring + 0.025, r));

	float spin = atan(p.y, p.x) / TAU + TIME * 0.9;
	float coil = abs(fract(length(p) * 2.1 - spin) - 0.5) * 2.0;
	vec3 dazed = mix(vec3(0.10, 0.05, 0.12), vec3(0.98, 0.95, 0.90), smoothstep(0.42, 0.56, coil));
	c = mix(c, dazed, gaze.w);

	// Painted glints sit on the same side of both eyes.
	vec2 g = vec2(p.x * side, p.y);
	float glint = smoothstep(0.03, -0.03, length((g - vec2(-0.27, 0.40)) * vec2(1.0, 0.85)) - 0.215);
	glint = max(glint, 0.8 * smoothstep(0.03, -0.03, length(g - vec2(0.30, -0.36)) - 0.10));
	c = mix(c, vec3(1.0), glint * (1.0 - gaze.w));
	float shade = smoothstep(0.30, 0.0, upper_edge(p.x) - p.y) * 0.45 * step(upper_edge(p.x), 1.15);
	c *= 1.0 - shade;

	vec3 pile = texture(strands, vec3(p * 0.9, side)).rgb;
	vec3 felt = lid_tint * mix(0.80, 1.05, pile.r) * mix(0.72, 1.0, smoothstep(1.0, 0.75, length(p)));
	float shut = 1.0 - smoothstep(0.0, 0.12, upper_edge(p.x) - lower_edge(p.x));
	float lash = smoothstep(px, -px, abs(p.y - upper_edge(p.x)) - mix(0.055, 0.115, shut) * sqrt(max(0.0, 1.0 - p.x * p.x * 0.9)));
	felt = mix(felt, line_tint, lash * (1.0 - wince));
	float squeeze = min(line_to(p, vec2(0.62, 0.52), vec2(-0.50, 0.0)), line_to(p, vec2(0.62, -0.52), vec2(-0.50, 0.0)));
	felt = mix(felt, line_tint, wince * smoothstep(px, -px, squeeze - 0.115));
	lid = max(lid, lash * step(lids.x, 1.15) * (1.0 - wince));

	ALBEDO = mix(c, felt, lid);
	ROUGHNESS = mix(0.04, 0.9, lid);
	SPECULAR = mix(0.6, 0.15, lid);
	CLEARCOAT = mix(1.0, 0.0, lid);
	CLEARCOAT_ROUGHNESS = 0.03;
	EMISSION = vec3(0.85) * glint * (1.0 - lid) * (1.0 - gaze.w) + c * gaze.w * (1.0 - lid) * 0.25;
}
