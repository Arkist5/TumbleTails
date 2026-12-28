shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;

// Stone dust caught in the low sun: torn at the edges, bright toward the light.
uniform sampler2D cloud_map : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec3 lit : source_color = vec3(1.0, 0.86, 0.66);
uniform vec3 dim : source_color = vec3(0.78, 0.60, 0.50);
uniform float thick = 0.5;
varying float own;

void vertex() {
	own = INSTANCE_CUSTOM.y;
	mat4 face = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	float a = INSTANCE_CUSTOM.x;
	face = face * mat4(vec4(cos(a), sin(a), 0.0, 0.0), vec4(-sin(a), cos(a), 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	float size = length(MODEL_MATRIX[0].xyz) * (0.6 + own * 1.2);
	MODELVIEW_MATRIX = VIEW_MATRIX * face * mat4(vec4(size, 0, 0, 0), vec4(0, size, 0, 0), vec4(0, 0, size, 0), vec4(0, 0, 0, 1));
	own += float(INSTANCE_ID) * 0.37;
}

#include "res://front/camera/foreground.gdshaderinc"

void fragment() {
	vec2 p = UV - 0.5;
	float cloud = texture(cloud_map, UV * 0.35 + own).z;
	float round_edge = smoothstep(0.5, 0.08, length(p));
	float body = smoothstep(0.25, 0.95, round_edge * (0.45 + cloud));
	ALBEDO = mix(dim, lit, clamp(0.55 - p.y * 0.9 + (cloud - 0.5) * 0.9, 0.0, 1.0));
	ALPHA = body * thick * COLOR.a * (1.0 - 0.84 * plush_aperture(VERTEX, CAMERA_VISIBLE_LAYERS, VIEW_MATRIX[1].xyz));
	// A cloud right in front of a follow camera would white out the picture.
	ALPHA *= mix(0.2, 1.0, smoothstep(2.0, 6.5, -VERTEX.z));
}
