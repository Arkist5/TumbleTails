shader_type spatial;
render_mode cull_back, diffuse_burley;
#include "res://arena/shaders/ruins_common.gdshaderinc"

// Basalt, warm earth, crystal and moss. Vertex colour: r open to the sky, g moss, b a tone for each joint.
// UV.x worn edge. UV.y what it is: 0 rock, 0.5 crystal, 1 a lip of thick moss.
uniform sampler2D stone_map : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss_map : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 slate : source_color = vec3(0.37, 0.36, 0.40);
uniform vec3 clay : source_color = vec3(0.60, 0.41, 0.29);
uniform vec3 pale : source_color = vec3(0.70, 0.64, 0.55);
uniform vec3 dirt : source_color = vec3(0.15, 0.12, 0.16);
uniform vec3 edge : source_color = vec3(0.82, 0.76, 0.66);
uniform vec3 moss_dark : source_color = vec3(0.14, 0.30, 0.10);
uniform vec3 moss_light : source_color = vec3(0.46, 0.62, 0.20);
uniform vec3 amber : source_color = vec3(1.0, 0.60, 0.16);
uniform vec3 ember : source_color = vec3(1.0, 0.24, 0.06);
uniform float radius = 1.85;
uniform float scale = 0.40;
// Columns get carved tops; the mountain and the giant do not.
uniform bool column = false;
uniform vec3 cloud : source_color = vec3(0.72, 0.86, 0.94);
uniform bool plain = false;
// Rings of light running out from a stomp: x and z of the rune, how far out they are, how bright.
uniform vec4 rings[4];
instance uniform float glow = 0.0;
instance uniform float warn = 0.0;
instance uniform float own = 0.0;
// Below 0 there is no rune here. From 0 to 1 it is waking up again, at 1 it is lit.
instance uniform float rune = -1.0;

varying vec3 at;
varying vec3 facing;
varying float high;
varying float deep;
varying vec2 spot;

void vertex() {
	at = VERTEX;
	facing = NORMAL;
	high = MODEL_MATRIX[3].y;
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	deep = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

// Distance to the rim of a hexagon with a corner at the back.
float hexagon(vec2 p, float r) {
	p = abs(p);
	return max(dot(p, vec2(0.5, 0.8660254)), p.x) - r * 0.8660254;
}

float pad(vec2 p, vec2 c, vec2 r, float a) {
	p -= c;
	p = vec2(p.x * cos(a) + p.y * sin(a), p.y * cos(a) - p.x * sin(a));
	float k = length(p / r);
	return (k - 1.0) * min(r.x, r.y);
}

// A paw, toes to the back.
float paw(vec2 p) {
	float d = pad(p, vec2(0.0, 0.24), vec2(0.42, 0.33), 0.0);
	d = min(d, pad(p, vec2(-0.53, -0.10), vec2(0.15, 0.21), -0.45));
	d = min(d, pad(p, vec2(-0.20, -0.42), vec2(0.16, 0.23), -0.12));
	d = min(d, pad(p, vec2(0.20, -0.42), vec2(0.16, 0.23), 0.12));
	return min(d, pad(p, vec2(0.53, -0.10), vec2(0.15, 0.21), 0.45));
}

#include "res://front/camera/foreground.gdshaderinc"

// Use a single projection on the distant rocks on medium and on slow cards.
// Keep the grain on the playspace, including the cracked and glowing columns.
void relief_at(sampler2D map, vec3 p, vec3 n, float size, float strength, out vec3 bent, out float height) {
	if (plain) {
		vec3 q = p * size;
		vec3 face = abs(n);
		vec2 side = face.x > face.z ? q.zy : q.xy + 0.71;
		height = texture(map, face.y > max(face.x, face.z) ? q.xz + 0.37 : side).z;
		bent = n;
	} else {
		triplanar(map, p, n, size, strength, bent, height);
	}
}

void fragment() {
	if (!IN_SHADOW_PASS && in_the_way(VERTEX, FRAGCOORD.xy, CAMERA_VISIBLE_LAYERS, VIEW_MATRIX[1].xyz)) {
		discard;
	}
	vec3 n = normalize(facing);
	vec3 place = at + vec3(own * 3.7, own * 5.3, own * 1.9);
	// The exporter turns V over.
	bool crystal = UV.y > 0.25 && UV.y < 0.75;
	bool lip = UV.y < 0.25;
	float open = COLOR.r;
	vec3 bent = n;
	float grain = 0.5;
	vec3 colour;
	vec3 light = vec3(0.0);
	float rough = 0.88;
	float moss = 0.0;
	if (crystal) {
		float tip = open;
		colour = mix(vec3(0.30, 0.08, 0.02), vec3(0.90, 0.30, 0.02), tip);
		light = vec3(1.0, 0.33, 0.02) * (0.10 + 0.75 * tip * tip + glow * 2.2 * tip);
		rough = 0.18;
		open = 1.0;
	} else {
		relief_at(stone_map, place, n, scale, column ? 0.5 : 0.6, bent, grain);
		float stain = texture(stone_map, place.xz * 0.05 + place.y * 0.04).z;
		float top = column ? smoothstep(0.75, 0.95, n.y) * smoothstep(-0.12, -0.02, at.y) : 0.0;
		if (top > 0.0) {
			open = mix(open, 0.72 + 0.28 * smoothstep(0.0, -0.5, hexagon(at.xz, radius)), top);
		}
		// Bands of warm earth run through the grey, wavering as they go round.
		float band = sin(place.y * 1.9 + stain * 5.0 + COLOR.b * 4.0) * 0.5 + 0.5;
		vec3 side = mix(slate, clay, smoothstep(0.45, 0.95, band * 0.8 + COLOR.b * 0.35));
		side *= 0.78 + 0.4 * fract(COLOR.b * 7.31);
		// Down between the columns it is dark, so heights read from above.
		side *= column ? mix(0.26, 0.72, smoothstep(-4.2, -0.1, at.y)) : 1.0;
		vec3 flag = mix(pale, clay, 0.10 + 0.22 * stain) * (0.86 + 0.10 * fract(own * 0.618));
		flag *= mix(0.80, 1.20, smoothstep(0.0, 3.2, high));
		if (rune >= -0.5) {
			flag = mix(flag, slate * 0.46, smoothstep(1.42, 1.2, length(at.xz)));
		}
		colour = mix(side, flag, top) * mix(0.66, 1.2, grain);
		colour = mix(dirt, colour, smoothstep(0.08, 0.7, open + (grain - 0.5) * 0.25));
		float worn = smoothstep(0.35, 0.9, UV.x + (grain - 0.5) * 0.7) * smoothstep(0.3, 0.8, open);
		colour = mix(colour, edge * mix(0.8, 1.1, grain), worn * (column ? 0.13 : 0.32) * (1.0 - top));

		float rim = hexagon(at.xz, radius);
		float green = lip ? 1.0 : COLOR.g;
		if (column && top > 0.0) {
			// Moss creeps in from the rim, further on some sides than others, and follows the cracks.
			float creep = texture(moss_map, place.xz * 0.07).z * 0.9 + texture(moss_map, place.zx * 0.19).z * 0.45;
			green = max(green, top * (smoothstep(-1.15, -0.05, rim) * 0.95 + (creep - 0.72) * 1.15));
			if (rune >= -0.5) {
				green *= smoothstep(1.02, 1.3, length(at.xz));
			}
		}
		if (green > 0.05) {
			vec3 moss_bent;
			float tuft;
			relief_at(moss_map, place, n, 0.62, lip ? 0.8 : 0.55, moss_bent, tuft);
			moss = lip ? 1.0 : smoothstep(0.34, 0.6, green + (tuft - 0.5) * 0.42 - (grain - 0.5) * 0.38);
			vec3 fresh = mix(moss_dark, moss_light, (column ? mix(0.35, 0.8, smoothstep(0.1, 0.95, tuft)) : smoothstep(0.1, 0.95, tuft)) * mix(0.6, 1.0, stain));
			if (column) {
				fresh *= mix(0.78, 1.16, smoothstep(0.0, 3.2, high));
				// The last hand's width before the edge is in shade, so every column has an outline.
				fresh *= mix(1.0, 0.42, smoothstep(-0.10, -0.015, rim));
			}
			colour = mix(colour, fresh * mix(0.6, 1.0, open), moss);
			bent = normalize(mix(bent, moss_bent, moss));
		}

		if (column) {
			// A wave is coming: light climbs out of the joints and runs round the rim.
			float joint = smoothstep(0.75, 0.3, open) + smoothstep(0.34, 0.12, grain) * 0.7;
			float ring = top * exp(-pow((rim + 0.42) * 9.0, 2.0));
			float fill = top * (0.10 + 0.30 * smoothstep(-1.7, 0.0, rim));
			float beat = 0.8 + 0.2 * sin(TIME * 26.0);
			light += vec3(1.0, 0.47, 0.07) * glow * beat * (joint * (1.0 - moss) * 1.5 + ring * 2.4 + fill * 0.5 + UV.x * 0.7);
			for (int i = 0; i < 4; i++) {
				if (rings[i].w > 0.0) {
					float gap = (distance(spot, rings[i].xy) - rings[i].z);
					float front = exp(-gap * gap * 14.0) + 0.16 * smoothstep(-2.6, 0.0, gap) * step(gap, 0.0);
					light += vec3(1.0, 0.46, 0.07) * front * rings[i].w * mix(0.2, 1.0, top) * 1.5;
				}
			}
			// About to break off: red cracks across the top and down the sides.
			if (warn > 0.0) {
				vec3 split = texture(stone_map, place.xz * 0.16 + place.y * 0.1).xyz - 0.5;
				float crack = smoothstep(0.50, 0.34, texture(stone_map, place.xz * 0.21 + place.y * vec2(0.13, 0.21) + split.xy * 0.05).z);
				float shine = crack * smoothstep(0.0, 0.5, warn) * (0.6 + 0.4 * sin(TIME * 14.0 + own));
				colour = mix(colour, colour.ggg * vec3(1.05, 0.62, 0.42), moss * min(warn * 2.0, 0.75));
				colour = mix(colour, dirt * 0.6, crack * min(warn * 4.0, 0.92));
				light += ember * shine * 6.0 + ember * warn * ring * (1.6 + sin(TIME * 14.0)) * 1.6;
			}
			if (rune > -0.5 && top > 0.0) {
				float d = paw(at.xz * 0.96);
				float circle = abs(length(at.xz) - 1.14) - 0.055;
				float carved = 1.0 - smoothstep(-0.02, 0.015, min(d, circle));
				float bevel = smoothstep(0.05, 0.0, abs(min(d, circle)));
				colour = mix(colour, edge * 0.95, bevel * 0.35);
				colour = mix(colour, dirt * 1.3, carved * 0.8);
				// Resting it is dark; the ring fills like a clock until it wakes.
				float turn = atan(at.x, -at.z) / TAU + 0.5;
				float ready = step(0.999, rune);
				float clock = step(turn, rune) * (1.0 - smoothstep(-0.02, 0.015, circle));
				float breathe = 0.82 + 0.18 * sin(TIME * 2.6 + own);
				float inside = 1.0 - smoothstep(-0.03, 0.01, min(d, circle));
				light += vec3(1.0, 0.52, 0.10) * (inside * ready * breathe * 4.2 + (1.0 - ready) * clock * 0.7);
				light += vec3(1.0, 0.42, 0.06) * ready * breathe * 0.22 * smoothstep(1.5, 0.2, length(at.xz));
			}
		}
		rough = mix(0.88, 0.97, moss);
	}
	// Everything goes down into bright morning cloud.
	float sunk = smoothstep(-6.0, -20.0, deep) * 0.86;
	colour *= 1.0 - sunk;
	light += cloud * sunk * 0.62;
	NORMAL = normalize(mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * bent);
	ALBEDO = colour;
	ROUGHNESS = rough;
	SPECULAR = crystal ? 0.7 : 0.3;
	AO = mix(0.35, 1.0, open);
	AO_LIGHT_AFFECT = 0.25;
	EMISSION = light;
}
