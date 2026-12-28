shader_type spatial;
render_mode cull_back, diffuse_burley;

// Everything made for the cabinet. Vertex colour is the paint, UV.x how open to the light it is,
// UV.y the stuff: 0 toy plastic, 0.25 chrome, 0.5 plush, 0.75 printed felt, 1 lamp.
uniform sampler2D cloud_map : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float lamp_power = 2.4;
// Closer than this it melts away, for whatever hangs between a high camera and the fight.
instance uniform float near_fade = 0.0;
instance uniform float warn = 0.0;
instance uniform vec4 dye : source_color = vec4(1.0);

varying vec3 at;
varying vec3 facing;

void vertex() {
	at = VERTEX;
	facing = NORMAL;
}

float grainy(vec2 p) {
	vec2 cell = floor(p);
	return fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
}

float star_at(vec2 q, float r, float px) {
	float a = atan(q.x, -q.y);
	float k = abs(fract(a / TAU * 5.0) - 0.5) * 2.0;
	return smoothstep(px, -px, length(q) - r * mix(0.45, 1.0, pow(k, 1.3)));
}

#include "res://front/camera/foreground.gdshaderinc"

void fragment() {
	if (!IN_SHADOW_PASS && in_the_way(VERTEX, FRAGCOORD.xy, CAMERA_VISIBLE_LAYERS, VIEW_MATRIX[1].xyz)) {
		discard;
	}
	if (near_fade > 0.0 && !IN_SHADOW_PASS) {
		float grain = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
		if (grain > smoothstep(near_fade * 0.72, near_fade, -VERTEX.z)) {
			discard;
		}
	}
	float open = clamp(UV.x, 0.0, 1.0);
	float stuff = UV.y;
	vec3 n = normalize(facing);
	// Pure white is where the dye goes.
	vec3 paint = max(COLOR.rgb, vec3(0.0));
	float dyed = step(2.94, paint.r + paint.g + paint.b);
	paint = pow(mix(paint, dye.rgb, dyed), vec3(2.2));
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec2 flat_at = w.y > 0.5 ? at.xz : w.x > 0.5 ? at.zy : at.xy;
	float smudge = texture(cloud_map, flat_at * 0.35).z;
	vec3 shine = vec3(0.0);
	METALLIC = 0.0;
	SPECULAR = 0.5;
	AO = mix(0.35, 1.0, open);
	AO_LIGHT_AFFECT = 0.4;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.001, 0.999), 3.0);
	if (stuff < 0.12) {
		ROUGHNESS = 0.24 + 0.12 * smudge;
		CLEARCOAT = 0.45;
		CLEARCOAT_ROUGHNESS = 0.12;
		shine = paint * edge * 0.35;
	} else if (stuff < 0.4) {
		paint *= mix(0.8, 1.08, smudge);
		METALLIC = 0.92;
		ROUGHNESS = 0.18 + 0.2 * smudge;
	} else if (stuff < 0.62) {
		float weave = grainy(flat_at * 58.0) * 0.5 + grainy(flat_at * 23.0) * 0.5;
		paint *= mix(0.86, 1.1, weave) * mix(0.94, 1.05, smudge);
		ROUGHNESS = 0.96;
		SPECULAR = 0.12;
		shine = paint * edge * 0.55;
	} else if (stuff < 0.88) {
		// Felt with a print: rows of stars and dots, a shade lighter.
		float px = max(length(dFdx(flat_at)), length(dFdy(flat_at)));
		vec2 q = flat_at / 1.15;
		q.x += 0.5 * mod(floor(q.y), 2.0);
		vec2 c = fract(q) - 0.5;
		float odd = mod(floor(q.x) + floor(q.y), 2.0);
		float print = odd < 0.5 ? star_at(c, 0.24, px) : smoothstep(px, -px, length(c) - 0.085);
		print *= smoothstep(0.10, 0.02, px) * step(0.6, n.y);
		paint = mix(paint, paint * 1.55 + 0.035, print * 0.75);
		float weave = grainy(flat_at * 62.0);
		paint *= mix(0.92, 1.06, weave) * mix(0.90, 1.07, smudge);
		ROUGHNESS = 0.97;
		SPECULAR = 0.1;
		shine = paint * edge * 0.3;
	} else {
		// Bulbs chase one another round the frame. Whatever takes the dye is a big calm pane.
		float along = (abs(at.x) > abs(at.z) * 1.45 ? at.z : at.x) * 0.42 + at.y * 0.42;
		float chase = dyed > 0.5 ? 0.42 + 0.14 * smudge : 0.5 + 0.8 * smoothstep(0.3, 0.9, 0.5 + 0.5 * cos(TAU * (along - TIME * 0.8)));
		shine = paint * lamp_power * chase;
		paint *= 0.35;
	}
	paint *= mix(0.6, 1.0, open);
	float pulse = 0.55 + 0.45 * sin(TIME * 13.0);
	ALBEDO = paint;
	EMISSION = shine + vec3(1.0, 0.30, 0.22) * warn * pulse * (0.10 + 0.35 * smoothstep(0.8, 0.3, open));
}
