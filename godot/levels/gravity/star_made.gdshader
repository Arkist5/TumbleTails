shader_type spatial;
render_mode cull_back, diffuse_burley;
#include "star_common.gdshaderinc"

// Everything made in the workshop. Vertex colour is the paint, UV.x how open to the light it is,
// UV.y the stuff: 0 marble, 0.25 brass, 0.5 felt, 0.75 inlaid floor, 1 lamp.
uniform sampler2D stone_map : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cloud_map : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float lamp_power = 3.0;
uniform float far_haze = 0.0;
uniform vec3 haze : source_color = vec3(0.22, 0.24, 0.52);
uniform float self_light = 0.0;
uniform float rim_power = 0.7;
instance uniform float warn = 0.0;
instance uniform vec4 dye : source_color = vec4(1.0);

varying vec3 at;
// Size of a pixel on the floor. Taken once from the place itself: the patterns repeat, and their jumps would show as dashes.
varying vec3 facing;

void vertex() {
	at = VERTEX;
	// The tip of a turned shape can come out of the exporter with no direction at all.
	if (dot(NORMAL, NORMAL) < 0.2) {
		NORMAL = vec3(0.0, sign(VERTEX.y + 0.0001), 0.0);
	}
	facing = NORMAL;
}

float line(float d, float w, float px) {
	float s = px * 0.75;
	return smoothstep(w + s, w - s, abs(d));
}

float dot_at(vec2 p, vec2 c, float r, float px) {
	float d = length(p - c);
	float s = px;
	return smoothstep(r + s, r - s, d);
}

float star_at(vec2 p, vec2 c, float r, float px) {
	vec2 q = p - c;
	float a = atan(q.x, -q.y);
	float k = abs(fract(a / TAU * 5.0) - 0.5) * 2.0;
	float d = length(q) - r * mix(0.42, 1.0, pow(k, 1.4));
	float s = px;
	return smoothstep(s, -s, d);
}

float seg(vec2 p, vec2 a, vec2 b, float w, float px) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float d = length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
	float s = px;
	return smoothstep(w + s, w - s, d);
}

// Brass let into the floor: rings, a compass, animals drawn in stars.
float inlay(vec2 p, out float bright, float px) {
	float r = length(p);
	float a = atan(p.y, p.x) / TAU;
	bright = 0.0;
	float brass = 0.0;
	if (r < 4.9) {
		brass = max(line(r - 1.42, 0.035, px), line(r - 2.45, 0.03, px));
		brass = max(brass, line(r - 4.55, 0.03, px));
		// Minute marks between the two rings.
		float m = abs(fract(a * 72.0) - 0.5) / 72.0 * TAU * r;
		float tall = abs(fract(a * 12.0 + 0.5) - 0.5) < 0.09 ? 0.32 : 0.16;
		brass = max(brass, line(m, 0.018, px) * step(4.55 - tall, r) * step(r, 4.55));
		// Long and short compass points.
		float eighth = abs(fract(a * 8.0 + 0.5) - 0.5) / 8.0 * TAU;
		float point = eighth * r - (2.42 - r) * 0.16;
		brass = max(brass, smoothstep(0.012, -0.012, point) * step(1.45, r) * step(r, 2.42));
		// Three plush constellations: bear, bunny, fish.
		const vec2 b[8] = {vec2(-3.75, 0.7), vec2(-3.3, 0.1), vec2(-2.75, 0.35), vec2(-2.85, 1.05), vec2(-3.4, 1.35), vec2(-2.35, 1.65), vec2(-3.7, -0.55), vec2(-2.7, -0.45)};
		const int bl[16] = {0, 1, 1, 2, 2, 3, 3, 4, 4, 0, 3, 5, 1, 6, 2, 7};
		const vec2 c[8] = {vec2(2.75, 1.7), vec2(3.35, 1.3), vec2(3.3, 0.65), vec2(2.75, 0.5), vec2(2.45, 1.1), vec2(3.65, -0.1), vec2(3.05, -0.55), vec2(3.95, 0.4)};
		const int cl[16] = {0, 1, 1, 2, 2, 3, 3, 4, 4, 0, 2, 5, 3, 6, 5, 7};
		const vec2 f[8] = {vec2(-0.95, 3.35), vec2(-0.25, 2.9), vec2(0.6, 3.0), vec2(1.1, 3.35), vec2(0.6, 3.75), vec2(-0.25, 3.85), vec2(-1.55, 2.95), vec2(-1.55, 3.8)};
		const int fl[16] = {0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 0, 0, 6, 0, 7};
		if (r > 2.2 && r < 4.2) {
			// Each pixel is near one of the three at most.
			int which = p.y > 2.4 ? 2 : p.x < 0.0 ? 0 : 1;
			for (int i = 0; i < 8; i++) {
				vec2 from = which == 0 ? b[bl[i * 2]] : which == 1 ? c[cl[i * 2]] : f[fl[i * 2]];
				vec2 to = which == 0 ? b[bl[i * 2 + 1]] : which == 1 ? c[cl[i * 2 + 1]] : f[fl[i * 2 + 1]];
				vec2 star = which == 0 ? b[i] : which == 1 ? c[i] : f[i];
				brass = max(brass, seg(p, from, to, 0.014, px) * 0.85);
				if (distance(p, star) < 0.16) {
					float s = star_at(p, star, 0.12, px);
					brass = max(brass, s);
					bright = max(bright, s);
				}
			}
		}
		vec2 q = p * 2.6;
		vec2 cell = floor(q);
		float h = hash21(cell);
		float speck = dot_at(q, cell + 0.3 + 0.4 * vec2(hash21(cell + 7.0), hash21(cell + 3.0)), 0.05, px) * step(0.62, h) * step(2.6, r) * step(r, 4.1);
		brass = max(brass, speck * 0.8);
		bright = max(bright, max(speck, line(r - 4.55, 0.03, px)));
	} else if (r < 7.62) {
		// Moon phases round the middle floor.
		brass = max(line(r - 5.14, 0.028, px), line(r - 7.3, 0.028, px));
		float n = a * 24.0;
		float k = floor(n + 0.5);
		float across = (n - k) / 24.0 * TAU * r;
		vec2 q = vec2(across, r - 6.22);
		float disc = smoothstep(0.012, -0.012, length(q) - 0.2);
		float phase = mod(k, 8.0) / 8.0 * 0.8 - 0.4;
		float bite = smoothstep(-0.012, 0.012, length(q - vec2(phase, 0.0)) - 0.19);
		float full = step(abs(mod(k, 8.0) - 4.0), 0.1);
		brass = max(brass, mod(k, 2.0) < 0.5 ? max(disc * max(bite, full), line(length(q) - 0.2, 0.014, px)) : dot_at(q, vec2(0.0), 0.05, px));
		bright = max(line(r - 5.14, 0.028, px), line(r - 7.3, 0.028, px));
		bright = max(bright, disc * max(bite, full) * 0.7);
	} else {
		float edge = 10.45;
		brass = line(r - 8.0, 0.026, px);
		float n = a * 36.0;
		float k = floor(n + 0.5);
		float across = (n - k) / 36.0 * TAU * r;
		vec2 q = vec2(across, r - 9.15);
		brass = max(brass, mod(k, 3.0) < 0.5 ? star_at(q, vec2(0.0), 0.2, px) : dot_at(q, vec2(0.0), 0.04, px));
		bright = max(brass, 0.0);
	}
	return brass;
}

#include "res://front/camera/foreground.gdshaderinc"

void fragment() {
	if (!IN_SHADOW_PASS && in_the_way(VERTEX, FRAGCOORD.xy, CAMERA_VISIBLE_LAYERS, VIEW_MATRIX[1].xyz)) {
		discard;
	}
	float open = clamp(UV.x, 0.0, 1.0);
	float stuff = UV.y;
	vec3 n = normalize(facing);
	// Edge samples can reach a hair past the triangle, below nothing, and pow() of that is no number.
	vec3 paint = max(COLOR.rgb, vec3(0.0)) * dye.rgb;
	paint = pow(paint, vec3(2.2));
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec2 flat_at = w.y > 0.5 ? at.xz : w.x > 0.5 ? at.zy : at.xy;
	vec3 shine = vec3(0.0);
	METALLIC = 0.0;
	SPECULAR = 0.5;
	AO = mix(0.4, 1.0, open);
	AO_LIGHT_AFFECT = 0.35;
	if (stuff < 0.12 || (stuff > 0.62 && stuff < 0.88)) {
		// Marble: soft cloud and a few thin veins.
		vec4 drift = texture(cloud_map, flat_at * 0.11 + n.xz * 0.2);
		vec4 fine = texture(stone_map, flat_at * 0.5);
		float vein = abs(drift.z - 0.5 + (fine.z - 0.5) * 0.12);
		vein = smoothstep(0.035, 0.0, vein);
		paint *= mix(0.86, 1.1, drift.z) * mix(0.96, 1.04, fine.z);
		paint = mix(paint, paint * 1.5 + 0.05, vein * 0.4);
		ROUGHNESS = 0.34 + 0.14 * fine.z;
		SPECULAR = 0.45;
		if (stuff > 0.62 && n.y > 0.8) {
			float bright;
			float brass = inlay(at.xz, bright, max(length(dFdx(at.xz)), length(dFdy(at.xz))));
			float crest;
			vec3 glow = glow_at(length(at.xz), crest);
			paint = mix(paint, vec3(0.80, 0.50, 0.19), brass);
			METALLIC = brass * 0.85;
			ROUGHNESS = mix(ROUGHNESS, 0.36, brass);
			shine = glow * (brass * 0.35 + bright * 1.5) * (1.0 + 2.2 * crest + eager * 0.8);
			shine += glow * crest * crest * 0.85;
			float soak = mix(soak_was, soak_now, smoothstep(-0.3, 0.3, wash - length(at.xz)));
			float grey = dot(paint, vec3(0.3, 0.55, 0.15));
			paint = mix(paint, glow_now * grey * 1.35, soak * (1.0 - brass) * 0.5);
		}
	} else if (stuff < 0.4) {
		float smudge = texture(cloud_map, flat_at * 0.6).z;
		paint *= mix(0.82, 1.1, smudge) * mix(0.45, 1.0, smoothstep(0.15, 0.85, open));
		METALLIC = 0.9;
		ROUGHNESS = 0.26 + 0.2 * smudge;
	} else if (stuff < 0.62) {
		// Felt: a soft edge of light and a weave close up.
		float weave = grainy(flat_at * 46.0) * 0.5 + grainy(flat_at * 19.0) * 0.5;
		paint *= mix(0.86, 1.1, weave);
		ROUGHNESS = 0.95;
		SPECULAR = 0.15;
		float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.001, 0.999), 3.0);
		shine = paint * rim * 0.4;
	} else {
		shine = paint * lamp_power;
		paint *= 0.4;
	}
	if (stuff > 0.62 && stuff < 0.88 && n.y < 0.985) {
		// The rounded edge of a tile is too thin to shine without sparkling.
		ROUGHNESS = 0.9;
		SPECULAR = 0.05;
		paint *= 0.72;
		shine = vec3(0.0);
	}
	paint *= mix(0.62, 1.0, open);
	if (far_haze > 0.0) {
		shine += paint * self_light + pow(1.0 - clamp(dot(NORMAL, VIEW), 0.001, 0.999), 2.5) * haze * rim_power;
		paint = mix(paint, haze * 0.5, far_haze);
	}
	float pulse = 0.55 + 0.45 * sin(TIME * 13.0);
	float hot = smoothstep(0.75, 0.25, open) + (stuff > 0.62 && stuff < 0.88 ? 0.16 : 0.03);
	ALBEDO = paint;
	EMISSION = shine + vec3(1.0, 0.36, 0.16) * warn * pulse * hot * 1.6;
}
