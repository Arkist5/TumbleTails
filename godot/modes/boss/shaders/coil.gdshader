shader_type spatial;
render_mode cull_back, diffuse_burley;
#include "res://modes/boss/shaders/peek.gdshaderinc"

// A bedspring between two points. The mesh only holds how far along the wire (UV.x) and how far round it (UV.y).
instance uniform vec3 from_at;
instance uniform vec3 from_way;
instance uniform vec3 to_at;
instance uniform vec3 to_way;
uniform float turns = 9.0;
uniform float wide = 0.36;
uniform float thick = 0.075;
uniform vec3 paint : source_color = vec3(0.93, 0.72, 0.34);
instance uniform float flash = 0.0;

vec3 along(float t) {
	float u = 1.0 - t;
	return u * u * u * from_at + 3.0 * u * u * t * (from_at + from_way) + 3.0 * u * t * t * (to_at + to_way) + t * t * t * to_at;
}

vec3 wire(float t) {
	vec3 middle = along(t);
	vec3 way = normalize(along(t + 0.01) - along(t - 0.01) + vec3(0.0, 0.0001, 0.0));
	vec3 side = normalize(cross(way, vec3(0.13, 0.21, 0.97)));
	vec3 other = cross(way, side);
	float turn = t * turns * TAU;
	float r = wide * mix(1.0, 0.8, sin(t * PI));
	return middle + (side * cos(turn) + other * sin(turn)) * r;
}

void vertex() {
	for (int i = 0; i < SIGHT_SLOTS; i++) {
		if (holes[i].w == 0.0) {
			break;
		}
		sight[i] = (VIEW_MATRIX * holes[i]).xyz;
	}
	float t = UV.x;
	vec3 at = wire(t);
	vec3 way = normalize(wire(t + 0.002) - wire(t - 0.002));
	vec3 side = normalize(cross(way, vec3(0.31, 0.9, 0.2)));
	vec3 other = cross(way, side);
	float turn = UV.y * TAU;
	NORMAL = side * cos(turn) + other * sin(turn);
	VERTEX = at + NORMAL * thick;
}

void fragment() {
	if (!IN_SHADOW_PASS && peeks(VERTEX, FRAGCOORD.xy)) {
		discard;
	}
	ALBEDO = paint;
	METALLIC = 0.35;
	ROUGHNESS = 0.28;
	EMISSION = paint * (0.14 + 0.35 * flash);
}
