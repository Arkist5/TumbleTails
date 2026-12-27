shader_type spatial;
render_mode cull_back;

// Made things: urns, floats, rafts, palm trunks. Vertex colour is the paint; UV.x how glossy.
uniform sampler2D stone_map : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float level = -0.6;
varying vec3 at;
varying vec3 world;

void vertex() {
	at = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

#include "res://front/camera/foreground.gdshaderinc"

void fragment() {
	if (!IN_SHADOW_PASS && in_the_way(VERTEX, FRAGCOORD.xy, CAMERA_VISIBLE_LAYERS, VIEW_MATRIX[1].xyz)) {
		discard;
	}
	float grain = texture(stone_map, vec2(at.x + at.z, at.y * 1.7) * 0.9).z;
	float wet = smoothstep(0.12, -0.02, world.y - level);
	ALBEDO = COLOR.rgb * mix(mix(0.72, 1.18, grain), 1.0, UV.x) * mix(1.0, 0.75, wet);
	ROUGHNESS = mix(mix(0.85, 0.22, UV.x), 0.25, wet);
	SPECULAR = 0.45;
}
