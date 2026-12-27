shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
#include "ruins_common.gdshaderinc"

// Vertex colour is the leaf colour. UV: how far it sways, its own phase.
uniform float sway = 0.16;
uniform vec3 puff_centre = vec3(0.0);
uniform float puff = 0.0;
uniform float glow_through = 0.55;
varying vec3 tone;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 wind = wind_at(world, TIME);
	float own = sin(TIME * (2.6 + UV.y * 2.0) + UV.y * 40.0);
	VERTEX += (wind * 0.7 + vec3(own * 0.3, own * 0.35, own * 0.2)) * UV.x * sway;
	if (puff > 0.0) {
		NORMAL = normalize(mix(NORMAL, normalize(VERTEX - puff_centre), puff));
	}
	tone = COLOR.rgb * mix(0.85, 1.15, UV.y);
}

#include "res://front/camera/foreground.gdshaderinc"

void fragment() {
	if (!IN_SHADOW_PASS && in_the_way(VERTEX, FRAGCOORD.xy, CAMERA_VISIBLE_LAYERS, VIEW_MATRIX[1].xyz)) {
		discard;
	}
	if (!FRONT_FACING && puff < 0.1) {
		NORMAL = -NORMAL;
	}
	ALBEDO = tone;
	ROUGHNESS = 0.8;
	SPECULAR = 0.25;
	BACKLIGHT = tone * glow_through;
}
