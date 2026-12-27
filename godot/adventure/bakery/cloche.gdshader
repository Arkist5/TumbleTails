shader_type spatial;
render_mode blend_mix, specular_schlick_ggx, cull_back, shadows_disabled, depth_draw_never;
#include "res://front/camera/foreground.gdshaderinc"

varying vec3 home;
varying vec3 radial;

void vertex() {
	home = VERTEX;
	radial = NORMAL;
}

void fragment() {
	if (in_the_way(VERTEX, FRAGCOORD.xy, CAMERA_VISIBLE_LAYERS, VIEW_MATRIX[1].xyz)) {
		discard;
	}
	float rim = pow(1.0 - max(dot(NORMAL,VIEW),0.0),2.35);
	float sweep = dot(normalize(radial + vec3(0.0, .012, .0)),
			normalize(vec3(.60,.0,.80)));
	float strip = (smoothstep(.996,.999,sweep) + .53 * smoothstep(.977,.979,sweep)
			* (1.0 - smoothstep(.985,.988,sweep))) * smoothstep(.4,.81,home.y);
	float bounce = smoothstep(.83,.95,-sweep) * smoothstep(.3,.75,home.y);
	float flash = max(max(strip,.44*bounce),.61*rim);
	ALBEDO = mix(vec3(.21,.71,.92),vec3(1.0),flash);
	ROUGHNESS = .13;
	SPECULAR = .48;
	EMISSION = vec3(.68,.91,1.0) * flash;
	ALPHA = clamp(.077 + rim * .68 + .45 * flash, .0, .86);
}
