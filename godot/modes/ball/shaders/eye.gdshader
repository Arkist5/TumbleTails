shader_type spatial;

// A goal's eye. Local -Z looks at the ball; the lid closes from above.
uniform vec3 iris : source_color = vec3(0.16, 0.42, 0.85);
uniform vec3 lid : source_color = vec3(0.12, 0.33, 0.72);
instance uniform float shut = 0.1;
instance uniform float small = 0.0;
varying vec3 d;

void vertex() {
	d = normalize(VERTEX);
}

#include "res://front/camera/foreground.gdshaderinc"

void fragment() {
	if (!IN_SHADOW_PASS && in_the_way(VERTEX, FRAGCOORD.xy, CAMERA_VISIBLE_LAYERS, VIEW_MATRIX[1].xyz)) {
		discard;
	}
	vec3 n = normalize(d);
	float off = acos(clamp(-n.z, -1.0, 1.0));
	float w = fwidth(off);
	float size = mix(0.62, 0.42, small);
	vec3 colour = vec3(0.98, 0.96, 0.92);
	colour = mix(colour, iris, 1.0 - smoothstep(size, size + w, off));
	colour = mix(colour, vec3(0.012, 0.01, 0.03), 1.0 - smoothstep(size * 0.66, size * 0.66 + w, off));
	float glint = length(n.xy - vec2(-0.17, 0.25)) - 0.10;
	colour = mix(colour, vec3(1.0), (1.0 - smoothstep(-0.01, 0.02, glint)) * step(n.z, 0.0));
	float line = mix(1.05, -1.05, shut);
	float closed = smoothstep(line - 0.03, line + 0.03, n.y);
	ALBEDO = mix(colour, lid, closed);
	EMISSION = mix(colour, vec3(0.0), closed) * 0.10;
	ROUGHNESS = mix(0.12, 0.9, closed);
}

#include "velvet.gdshaderinc"
