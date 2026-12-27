shader_type spatial;
#include "res://front/camera/foreground.gdshaderinc"
#include "res://adventure/workshop/lacquer.gdshaderinc"

// Every part of a press dissolves together when a sight line passes
// through the die. A hole cut in the near side would expose the hollow
// far side or a row of tiny floating cogs.
uniform vec3 socket;
instance uniform float grow = 4.55;
varying flat float opening;

float screen(vec3 eye, vec4 plush, mat4 from_eye) {
	if (plush.w <= .0) {
		return .0;
	}
	vec3 here = (from_eye * vec4(plush.xyz,1.)).xyz;
	vec2 to = here.xz - eye.xz;
	float far = max(.02,length(to));
	vec2 dir = to / far;
	vec2 relative = socket.xz - eye.xz;
	float along = dot(relative,dir);
	float across = length(relative - dir*along);
	float reach = sqrt(max(.01, 6.25 - across*across));
	float start = along - reach;
	float mask = (1. - smoothstep(2.02,2.74,across)) * smoothstep(-.68,.0,along+reach);
	mask *= smoothstep(.06,1.,far-start);
	float front = mix(eye.y, here.y+.82, clamp(start/far,0.,1.));
	float back = mix(eye.y,here.y,clamp((along + reach)/far,0.,1.));
	float under = smoothstep(-.42,.43, front - (socket.y + grow));
	float above = 1.-smoothstep(9.94,10.75,back-socket.y);
	return under * above * mask;
}

void vertex() {
	local = VERTEX;
	vec3 eye = CAMERA_POSITION_WORLD;
	float high = eye.y - socket.y;
	opening = (1.-smoothstep(2.21,3.14,length(eye.xz-socket.xz))) *
		smoothstep(grow-.57,grow+.05,high) * (1.-smoothstep(10.06,11.34,high));
	uint seat = CAMERA_VISIBLE_LAYERS & 49152u;
	if (seat == 16384u || seat == 0u) {
		opening = max(opening,screen(eye,first_plush,INV_VIEW_MATRIX));
	}
	if (seat == 32768u || seat == 0u) {
		opening = max(opening,screen(eye,second_plush,INV_VIEW_MATRIX));
	}
}

void fragment() {
	if (!IN_SHADOW_PASS) {
		float grainy = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(.06711056,.00583715))));
		if (grainy < opening) {
			discard;
		}
	}
	coat(VERTEX, COLOR.rgb, ALBEDO, ROUGHNESS, SPECULAR, METALLIC, EMISSION);
}
