shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled, skip_vertex_transform;

// A drawn line of wind that runs across the sky and loops the loop on the way.
// INSTANCE_CUSTOM: phase, across, height, character.
uniform vec2 way = vec2(1.0, 0.0);
uniform float gale = 0.0;
uniform float flow = 0.0;
uniform vec3 centre = vec3(0.0);
varying float along;
varying float edge;
varying float shown;

const float SPAN = 38.0;

vec3 path(float s, float start, float r, float seed) {
	float x = s;
	float y = 0.0;
	float z = 0.0;
	float round_trip = 6.2832 * r;
	if (r > 0.05 && s > start) {
		float turn = min((s - start) / r, 6.2832);
		x = start + sin(turn) * r + turn * r * 0.24;
		y = (1.0 - cos(turn)) * r;
		z = turn * 0.07;
		if (s > start + round_trip) {
			x += s - start - round_trip;
		}
	}
	y += sin(x * 0.42 + seed * 20.0) * 0.32 + sin(x * 0.17 + seed * 9.0) * 0.5;
	z += sin(x * 0.27 + seed * 31.0) * 0.55;
	return vec3(x, y, z);
}

void vertex() {
	float own = INSTANCE_CUSTOM.w;
	float r = own > 0.45 ? 0.35 + own * 0.6 : 0.0;
	float len = 5.0 + own * 6.0;
	float whole = SPAN + 6.2832 * r + len;
	float head = fract(flow * (0.8 + own * 0.4) / whole + INSTANCE_CUSTOM.x) * whole;
	float start = SPAN * (0.28 + 0.4 * fract(own * 7.7));
	float s = head - UV.x * len;
	vec3 p = path(s, start, r, own);
	vec3 q = path(s + 0.06, start, r, own);
	vec3 ahead = vec3(way.x, 0.0, way.y);
	vec3 side = vec3(-way.y, 0.0, way.x);
	mat3 turn = mat3(ahead, vec3(0.0, 1.0, 0.0), side);
	vec3 base = centre + side * (INSTANCE_CUSTOM.y - 0.5) * 21.0 + vec3(0.0, 0.55 + INSTANCE_CUSTOM.z * INSTANCE_CUSTOM.z * 5.6, 0.0) - ahead * SPAN * 0.5;
	vec3 world = base + turn * p;
	vec3 tangent = normalize(turn * (q - p));
	vec3 eye = normalize(CAMERA_POSITION_WORLD - world);
	float taper = pow(sin(3.1416 * clamp(UV.x * 0.94 + 0.03, 0.0, 1.0)), 0.7);
	world += normalize(cross(tangent, eye)) * (UV.y - 0.5) * (0.15 + own * 0.17) * taper;
	along = UV.x;
	edge = UV.y;
	shown = smoothstep(0.0, 5.0, s) * smoothstep(whole - len, whole - len - 6.0, s) * smoothstep(own * 0.45, own * 0.45 + 0.3, gale);
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float soft = smoothstep(0.0, 0.22, edge) * smoothstep(1.0, 0.78, edge);
	float core = smoothstep(0.16, 0.42, edge) * smoothstep(0.84, 0.58, edge);
	ALBEDO = mix(vec3(0.10, 0.50, 0.95), vec3(2.4), core);
	ALPHA = soft * mix(0.55, 0.95, core) * shown * smoothstep(1.0, 0.75, along);
}
