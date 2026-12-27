shader_type spatial;
#include "res://front/camera/foreground.gdshaderinc"
#include "res://adventure/workshop/lacquer.gdshaderinc"

// A crane can swing between a distant player and the common camera.
// Measure a sight line in each pane without hiding a rescuer's target.
uniform int part = 0;
instance uniform float warn = 0.0;
varying flat float opening;

float screen(vec3 middle, vec4 plush) {
	if (plush.w <= .0) {
		return .0;
	}
	vec3 dir = normalize(plush.xyz);
	float along = max(.0,dot(middle,dir));
	float gap = length(middle - dir * along);
	float front = length(plush.xyz) - along;
	return (1.-smoothstep(1.66,2.41,gap)) * smoothstep(1.96,3.06,front);
}

void vertex() {
	local = VERTEX;
	// All pieces have the same centre even on a recording. A hinge
	// rotates only about local X, leaving its horizontal axis unchanged.
	vec3 bell = MODEL_MATRIX[3].xyz;
	if (part == 1) {
		bell.xz -= normalize(MODEL_MATRIX[2].xz) * .72;
		bell.y += .30;
	} else if (part == 2) {
		bell.y -= .49;
	}
	vec3 middle = (VIEW_MATRIX * vec4(bell - vec3(0.,.54,0.),1.)).xyz;
	uint seat = CAMERA_VISIBLE_LAYERS & 49152u;
	opening = 1.-smoothstep(1.63,2.53,length(middle));
	if (seat == 0u || seat == 16384u) {
		opening = max(opening,screen(middle,first_plush));
	}
	if (seat == 0u || seat == 32768u) {
		opening = max(opening,screen(middle,second_plush));
	}
	// When the two players line up in one picture the farther one
	// must never erase the claw carrying the nearer one.
	if (warn > .5 && (seat == 0u || (seat == 16384u && warn < 1.5) || (seat == 32768u && warn >= 1.5))) {
		opening = .0;
	}
}

void fragment() {
	if (!IN_SHADOW_PASS) {
		float grainy = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(.06711056,.00583715))));
		if (grainy < opening || (part == 2 && warn < .5 && in_the_way(VERTEX,FRAGCOORD.xy,CAMERA_VISIBLE_LAYERS,VIEW_MATRIX[1].xyz))) {
			discard;
		}
	}
	coat(VERTEX, COLOR.rgb, ALBEDO, ROUGHNESS, SPECULAR, METALLIC, EMISSION);
}
