shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;

// Only the broken edges and the pulse of light sit over the usual sweet material.
// Use the shape before its recoil so the marks stay on the icing.
uniform vec3 centre;
uniform vec3 along;
uniform vec3 impact;
uniform bool slice;
uniform float damage = 0.0;
uniform float warning = 0.0;
uniform float pulse = 0.0;
uniform float flash = 0.0;
varying vec3 baked;

#include "res://front/camera/foreground.gdshaderinc"

void vertex() {
	baked = VERTEX;
}

float zig(float t) {
	return abs(fract(t) - 0.5) - 0.25;
}

// A fracture travelling away from the point of impact in straight, jagged steps.
float split_line(vec2 p, vec2 axis, float reach, float offset) {
	float t = dot(p, axis);
	float across = dot(p, vec2(-axis.y, axis.x));
	across += 0.58 * zig(t * 1.42 + offset) + 0.16 * zig(t * 3.84 - offset);
	return max(abs(across) + 0.018 * t, max(-t, t - reach));
}

void fragment() {
	if (!IN_SHADOW_PASS && in_the_way(VERTEX, FRAGCOORD.xy, CAMERA_VISIBLE_LAYERS, VIEW_MATRIX[1].xyz)) {
		discard;
	}
	vec3 q = baked - centre;
	// The cuts pass through the cake on a slant. They meet across the top and both sides.
	float depth = dot(q, along.zyx);
	vec2 p = vec2(dot(q, along), q.y);
	if (slice) {
		depth = depth * sign(centre.x) + 2.24;
		p += vec2(0.28 * depth, 0.19 - 0.46 * depth);
	} else {
		p = (p + vec2(0.48, 0.76) * depth) * 1.55;
		p.x = mod(p.x + 1.2, 2.4) - 1.2;
	}
	float broken = max(damage, warning);
	float reach = (slice ? 0.69 : 0.28) + broken * (slice ? 2.48 : 1.75);
	float seam = split_line(p, vec2(0.71, 0.704), reach, 0.13);
	seam = min(seam, split_line(p, vec2(-0.87, 0.493), reach * 1.14, 0.82));
	seam = min(seam, split_line(p, vec2(0.55, -0.835), reach * 0.9, 0.65));
	seam = min(seam, split_line(p, vec2(-0.41, -0.912), reach, 0.34));
	float width = 0.03 + 0.046 * broken;
	float aa = clamp(fwidth(seam), 0.006, 0.078);
	float cut = 1.0 - smoothstep(width - aa, width + aa, seam);
	float edge = 1.0 - smoothstep(width + 0.016 - aa, width + 0.016 + aa, seam);
	float cracks = smoothstep(0.0, 0.2, broken);
	if (slice) {
		// Leave the jam and gold bullseye easy to recognise after a light hit.
		float seal_radius = 0.82 - 0.63 * smoothstep(0.1, 0.86, broken);
		float radius = length(vec2(dot(q, along), q.y + 0.19));
		cracks *= smoothstep(seal_radius, seal_radius + 0.16, radius + 0.45 * abs(depth));
	}
	float heat = warning * (0.42 + pulse * 0.58);
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float distance_to_hit = length(baked - impact);
	float shock = abs(distance_to_hit - (0.26 + (1.0 - flash) * 1.4));
	float light = flash * (1.0 - smoothstep(0.15, 1.25, distance_to_hit));
	float glint = flash * (1.0 - smoothstep(0.015, 0.10, shock));
	float glow = heat * (0.15 + rim * 0.19) + light * 0.57 + glint * 0.9;
	vec3 warm = vec3(2.35, 0.54, 0.025);
	vec3 core = mix(vec3(0.038, 0.008, 0.012), vec3(3.6, 1.36, 0.04), heat * heat);
	vec3 lip = mix(vec3(1.36, 0.68, 0.24), vec3(0.11, 0.024, 0.01), smoothstep(0.12, 0.68, heat));
	vec3 line = mix(lip, core, cut);
	ALBEDO = mix(mix(warm, vec3(3.0, 2.2, 1.1), max(glint, light)), line, edge * cracks);
	ALPHA = clamp(glow + 0.95 * edge * cracks, 0.0, 1.0);
}
