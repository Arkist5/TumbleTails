shader_type spatial;
render_mode cull_back, world_vertex_coords;

// A cylinder bent along a sagging line between two points. UV.y runs along it.
uniform vec3 from_point;
uniform vec3 to_point;
uniform vec3 bend;
uniform float thick = 0.026;
uniform vec3 tint : source_color = vec3(1.0, 0.82, 0.45);

vec3 along(float t) {
	return mix(mix(from_point, bend, t), mix(bend, to_point, t), t);
}

void vertex() {
	float t = VERTEX.y + 0.5;
	vec3 way = normalize(along(t + 0.02) - along(t - 0.02));
	vec3 side = normalize(cross(way, abs(way.y) < 0.95 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
	vec3 out_way = side * VERTEX.x + cross(way, side) * VERTEX.z;
	NORMAL = normalize(out_way + way * 0.0001);
	VERTEX = along(t) + out_way * thick;
}

void fragment() {
	ALBEDO = tint * (0.8 + 0.2 * step(0.5, fract(UV.y * 14.0 + UV.x)));
	ROUGHNESS = 0.9;
}
