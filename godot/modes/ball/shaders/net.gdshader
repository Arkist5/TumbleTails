shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;

// String net. It gives where the ball presses into it and swings after a goal. NORMAL points out of the goal.
uniform vec3 ball = vec3(0.0, -50.0, 0.0);
uniform float ball_radius = 0.80;
uniform float billow = 0.0;
uniform vec3 billow_at = vec3(0.0);
uniform vec3 string_tint : source_color = vec3(1.0, 0.97, 0.90);
uniform float mesh_size = 0.27;
varying float lit;

void vertex() {
	vec3 n = NORMAL;
	vec3 gap = ball - VERTEX;
	float high = dot(gap, n);
	float wide = length(gap - n * high);
	float poke = clamp(high + ball_radius, 0.0, 1.3) * step(-1.6, high) * step(high, 1.4);
	float give = poke * exp(-pow(wide / 0.95, 2.0));
	float loose = COLOR.r;
	float away = distance(VERTEX, billow_at);
	give += billow * sin(TIME * 15.0 - away * 2.6) * exp(-away * 0.35) * 0.55 * loose;
	give += 0.02 * sin(TIME * 1.7 + VERTEX.y * 2.0 + VERTEX.z * 1.4) * loose;
	VERTEX += n * give * mix(0.15, 1.0, loose);
	lit = give;
}

#include "res://front/camera/foreground.gdshaderinc"

void fragment() {
	if (!IN_SHADOW_PASS && in_the_way(VERTEX, FRAGCOORD.xy, CAMERA_VISIBLE_LAYERS, VIEW_MATRIX[1].xyz)) {
		discard;
	}
	vec2 p = vec2(UV.x + UV.y, UV.x - UV.y) * 0.7071 / mesh_size;
	vec2 cell = abs(fract(p) - 0.5);
	vec2 w = fwidth(p);
	vec2 thick = max(vec2(0.075), w * 0.8);
	vec2 cord = smoothstep(vec2(0.5) - thick - w, vec2(0.5) - thick + w * 0.2, cell);
	float a = max(cord.x, cord.y);
	ALBEDO = string_tint;
	ROUGHNESS = 0.9;
	EMISSION = string_tint * (0.16 + clamp(lit, 0.0, 1.0) * 0.5);
	ALPHA = a * 0.8 * min(1.0, 0.09 / max(max(w.x, w.y) * 0.45, 0.09));
}
