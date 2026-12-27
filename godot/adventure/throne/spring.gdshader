shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
#include "res://front/camera/foreground.gdshaderinc"

// A wound gold spring carries the glove. Each turn owns an entire cross
// section so extending it opens daylight between the coils. ring.xyz is
// the wrist in this sleeve's frame. The tops bow up over the players.
instance uniform vec4 ring = vec4(.0,.0,1.,.0);
instance uniform vec4 glow : source_color = vec4(1.,1.,1.,.0);
varying float stitch;

void vertex() {
	float t = VERTEX.z;
	vec3 rise = vec3(.0,4.*ring.w,.0);
	vec3 axis = ring.xyz;
	vec3 spine = axis*t + rise*t*(1.-t);
	vec3 forward = normalize(axis + rise*(1.-2.*t));
	vec3 side = normalize(cross(vec3(.0,.0,1.),forward));
	vec3 outward = cross(forward,side);
	mat3 loom = mat3(side,outward,forward);
	// t is the point along the arc, UV is the winding at that point.
	// Constant wire thickness even when the hand is fully extended.
	vec2 curl = vec2(cos(UV.x),sin(UV.x));
	vec3 radius = loom*vec3(curl,.0);
	vec3 travel = normalize(axis + rise*(1.-2.*t) + loom*vec3(-curl.y,curl.x,.0)*(TAU*11.*.327));
	vec3 cord = normalize(cross(travel,radius));
	vec3 n = cord*sin(UV.y)+radius*cos(UV.y);
	VERTEX = spine + radius*.327 + n*.068;
	NORMAL = n;
	stitch = t;
}

void fragment() {
	if (!IN_SHADOW_PASS && in_the_way(VERTEX,FRAGCOORD.xy,CAMERA_VISIBLE_LAYERS,VIEW_MATRIX[1].xyz)) {
		discard;
	}
	vec3 gold = mix(vec3(1.,.516,.068),vec3(.963,.223,.036),smoothstep(.41,.77,stitch));
	float gleam = pow(max(.0,dot(NORMAL,VIEW)),3.);
	ALBEDO = mix(gold,glow.rgb,glow.a);
	METALLIC = .71;
	ROUGHNESS = .25;
	EMISSION = gold*(.068+.24*gleam) + glow.rgb*glow.a*.275;
}
