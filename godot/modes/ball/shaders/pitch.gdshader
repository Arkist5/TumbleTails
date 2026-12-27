shader_type spatial;

// Felt grass in mown strips, with every line sewn on. Positions are the same metres the rules use.
uniform sampler2D fuzz_map : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 grass_a : source_color = vec3(0.32, 0.66, 0.40);
uniform vec3 grass_b : source_color = vec3(0.24, 0.57, 0.37);
uniform vec3 chalk : source_color = vec3(1.0, 0.95, 0.84);
uniform vec3 blue : source_color = vec3(0.18, 0.50, 0.95);
uniform vec3 red : source_color = vec3(0.84, 0.06, 0.24);
uniform vec3 tongue : source_color = vec3(0.93, 0.40, 0.48);
uniform vec3 gold : source_color = vec3(1.0, 0.76, 0.20);
uniform vec3 plum : source_color = vec3(0.30, 0.18, 0.42);
uniform float line = 11.0;
uniform float side = 6.6;
uniform float corner = 3.2;
uniform float gap = 1.7;
uniform float wide = 3.2;
uniform vec4 round_things[4];
varying vec3 at;

float box(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec2 p = at.xz;
	vec3 fuzz = texture(fuzz_map, p * 0.55).xyz;
	vec3 fine = texture(fuzz_map, p.yx * 1.9 + 0.3).xyz;
	float soft = fwidth(p.x) + fwidth(p.y);
	// Mown strips lean opposite ways, so they catch the light in turn.
	float strip = p.x / (line / 5.5);
	float lean = smoothstep(-0.06, 0.06, sin(strip * PI) * 0.5);
	vec3 colour = mix(grass_b, grass_a, lean);
	colour = mix(colour, colour * mix(vec3(0.86, 1.0, 1.16), vec3(1.16, 1.0, 0.82), step(0.0, p.x)), 0.55);
	colour *= mix(0.80, 1.16, fuzz.z) * mix(0.86, 1.10, fine.z);
	float edge = -box(p, vec2(line, side), corner);
	// Lines: outline, halfway, circle, spot and the two goal boxes.
	float sewn = abs(edge - 0.38) - 0.05;
	if (abs(p.x) > line - 0.6 && abs(p.y) < wide) {
		sewn = abs(abs(p.x) - line + 0.02) - 0.07;
	}
	sewn = min(sewn, max(abs(p.x) - 0.05, -(edge - 0.38)));
	float r = length(p);
	sewn = min(sewn, abs(r - 2.05) - 0.05);
	float spot = r - 0.2;
	float area = box(vec2(abs(p.x) - line, p.y), vec2(2.7, 3.75), 0.9);
	float area_line = max(abs(area) - 0.05, abs(p.x) - line + 0.38);
	float ribbon = 1.0 - smoothstep(-soft, soft, min(sewn, spot));
	float team_ribbon = 1.0 - smoothstep(-soft, soft, area_line);
	// A line is a strip of felt: a dark crease each side and a thread down the middle.
	float crease = smoothstep(0.075, 0.0, min(min(sewn, spot), area_line)) * (1.0 - max(ribbon, team_ribbon));
	colour *= 1.0 - crease * 0.42;
	vec3 team = p.x < 0.0 ? blue : red;
	colour = mix(colour, team * 0.10 + colour, 1.0 - smoothstep(-0.1, 0.0, area));
	vec3 tape = mix(chalk, team, team_ribbon) * mix(0.86, 1.05, fine.z);
	float dash = smoothstep(0.0, 0.2, sin((p.x + p.y) * 21.0) + 0.2) * smoothstep(0.035, 0.02, abs(min(sewn, area_line) + 0.03));
	tape *= 1.0 - dash * 0.22;
	colour = mix(colour, tape, max(ribbon, team_ribbon));
	// Holes in the boards: hazard stripes right at the brink.
	float brink = step(abs(p.x), gap) * smoothstep(side - 0.42 - soft, side - 0.42, abs(p.y));
	float bars = smoothstep(-0.1, 0.1, sin((p.x + p.y) * 9.0));
	colour = mix(colour, mix(plum, gold, bars) * mix(0.85, 1.05, fine.z), brink);
	// The goal's mouth has a tongue.
	float mouth = smoothstep(line + 0.05, line + 0.10, abs(p.x));
	float groove = smoothstep(0.10, 0.0, abs(p.y)) * 0.30;
	colour = mix(colour, tongue * mix(0.8, 1.1, fuzz.z) * (1.0 - groove) * mix(1.0, 0.45, smoothstep(line + 0.3, line + 2.4, abs(p.x))), mouth);
	float shade = 1.0;
	for (int i = 0; i < 4; i++) {
		shade *= mix(0.55, 1.0, smoothstep(round_things[i].z - 0.12, round_things[i].z + 0.5, length(p - round_things[i].xy)));
	}
	shade *= mix(0.72, 1.0, smoothstep(-0.05, 0.55, abs(p.x) < gap ? 1.0 : mix(edge, 1.0, mouth)));
	ALBEDO = colour * shade;
	ROUGHNESS = 0.96;
	vec3 bump = vec3((fuzz.xy + fine.xy - 1.0) * 0.30, 0.0);
	bump.x += (lean - 0.5) * 0.22;
	NORMAL = normalize(mat3(VIEW_MATRIX) * normalize(vec3(bump.x, 1.0, bump.y)));
}

#include "velvet.gdshaderinc"
