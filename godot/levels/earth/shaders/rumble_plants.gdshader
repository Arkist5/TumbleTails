shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
#include "res://arena/shaders/ruins_common.gdshaderinc"

// Grass, flowers and vines that ride a column. Vertex colour is the colour. UV: how far it bends, its own phase.
uniform vec4 feet[8];
uniform float sway = 0.09;
uniform float glow_through = 0.28;
varying vec3 tone;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 push = wind_at(world, TIME) * sway;
	push += vec3(sin(TIME * 3.1 + UV.y * 40.0), 0.0, cos(TIME * 2.7 + UV.y * 31.0)) * 0.012;
	for (int i = 0; i < 8; i++) {
		vec3 away = world - feet[i].xyz;
		float near = 1.0 - smoothstep(0.15, 0.7, length(away * vec3(1.0, 0.7, 1.0)));
		push += (normalize(vec3(away.x, 0.0, away.z) + 0.001) * 0.2 - vec3(0.0, 0.12, 0.0)) * near * feet[i].w;
	}
	VERTEX += (inverse(mat3(MODEL_MATRIX)) * push) * UV.x * UV.x;
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.65));
	tone = COLOR.rgb * mix(0.88, 1.12, UV.y);
}

#include "res://front/camera/foreground.gdshaderinc"

void fragment() {
	if (!IN_SHADOW_PASS && in_the_way(VERTEX, FRAGCOORD.xy, CAMERA_VISIBLE_LAYERS, VIEW_MATRIX[1].xyz)) {
		discard;
	}
	ALBEDO = tone * 0.82;
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
	BACKLIGHT = tone * glow_through;
	NORMAL = normalize(mat3(VIEW_MATRIX) * vec3(0.0, 1.0, 0.0) + NORMAL * 0.5);
}
