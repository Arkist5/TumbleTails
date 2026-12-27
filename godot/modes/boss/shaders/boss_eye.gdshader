shader_type spatial;
render_mode diffuse_burley;
#include "res://modes/boss/shaders/peek.gdshaderinc"

// A big glass eye with felt lids, all drawn on one dome. +x on the dome is toward the outside of the face.
uniform vec3 iris : source_color = vec3(1.0, 0.72, 0.16);
uniform vec3 felt : source_color = vec3(0.48, 0.34, 0.70);
uniform sampler3D strands : repeat_enable, filter_linear_mipmap;
instance uniform float side = 1.0;
// upper edge, lower edge, slant (positive droops outward), bend
instance uniform vec4 lids = vec4(1.2, -1.2, 0.0, 0.0);
// look x, look y, pupil size, dizziness
instance uniform vec4 gaze = vec4(0.0, 0.0, 1.0, 0.0);
instance uniform float heat = 0.0;

varying vec2 at;

float upper(float x) { return lids.x - lids.z * x + lids.w * (1.0 - x * x); }
float lower(float x) { return lids.y + 0.4 * lids.z * x + 0.3 * lids.w * (1.0 - x * x); }

void vertex() {
	for (int i = 0; i < SIGHT_SLOTS; i++) {
		if (holes[i].w == 0.0) {
			break;
		}
		sight[i] = (VIEW_MATRIX * holes[i]).xyz;
	}
	at = vec2(UV.x * side, UV.y);
	float out_by = max(at.y - upper(at.x), lower(at.x) - at.y);
	VERTEX += NORMAL * 0.035 * smoothstep(-0.03, 0.1, out_by);
}

void fragment() {
	if (!IN_SHADOW_PASS && peeks(VERTEX, FRAGCOORD.xy)) {
		discard;
	}
	vec2 p = at;
	float open_by = min(upper(p.x) - p.y, p.y - lower(p.x));
	float px = max(fwidth(open_by), 0.004);
	float lid = clamp(0.5 - open_by / px, 0.0, 1.0);
	vec2 q = p - vec2(gaze.x * side, gaze.y) * 0.42;
	float r = length(q);
	float ring = 0.56;
	vec3 white = mix(vec3(1.0, 0.97, 0.92), vec3(0.66, 0.56, 0.66), smoothstep(0.6, 1.05, length(p)) * 0.6);
	vec3 disc = mix(iris * 0.45, iris * 1.25, smoothstep(0.3, -0.5, q.y));
	disc = mix(disc, vec3(1.0, 0.12, 0.04), heat);
	disc *= 0.86 + 0.14 * sin(atan(q.y, q.x) * 14.0) * smoothstep(0.2, 0.4, r);
	disc = mix(disc, vec3(0.05, 0.02, 0.05), smoothstep(ring - 0.12, ring - 0.02, r));
	float pupil = 0.34 * gaze.z;
	disc = mix(vec3(0.015, 0.008, 0.02), disc, smoothstep(pupil - 0.03, pupil + 0.03, r));
	vec3 c = mix(disc, white, smoothstep(ring - 0.02, ring + 0.02, r));
	float coil = abs(fract(length(p) * 2.1 - atan(p.y, p.x) / TAU - TIME * 0.9) - 0.5) * 2.0;
	c = mix(c, mix(vec3(0.16, 0.06, 0.2), vec3(1.0, 0.96, 0.9), smoothstep(0.42, 0.56, coil)), gaze.w);
	vec2 g = vec2(p.x * side, p.y);
	float glint = smoothstep(0.03, -0.03, length(g - vec2(-0.24, 0.34)) - 0.17);
	glint = max(glint, 0.8 * smoothstep(0.03, -0.03, length(g - vec2(0.26, -0.30)) - 0.08)) * (1.0 - gaze.w);
	c = mix(c, vec3(1.0), glint);
	c *= 1.0 - smoothstep(0.34, 0.0, upper(p.x) - p.y) * 0.5;
	vec3 pile = texture(strands, vec3(p * 0.9, side)).rgb;
	vec3 cloth = felt * mix(0.75, 1.1, pile.r);
	float lash = smoothstep(px, -px, abs(p.y - upper(p.x)) - 0.055);
	cloth = mix(cloth, vec3(0.05, 0.02, 0.08), lash);
	lid = max(lid, lash * step(lids.x, 1.1));
	ALBEDO = mix(c, cloth, lid);
	ROUGHNESS = mix(0.05, 0.9, lid);
	SPECULAR = mix(0.6, 0.15, lid);
	EMISSION = (vec3(0.8) * glint + c * (0.10 + gaze.w * 0.2) + vec3(1.0, 0.16, 0.05) * heat * smoothstep(ring, 0.2, r) * 0.8) * (1.0 - lid);
}
