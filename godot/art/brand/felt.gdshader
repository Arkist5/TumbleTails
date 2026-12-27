shader_type canvas_item;
render_mode unshaded;

// Blue felt, a pintuck and a row of stitches. Fade the very edge to the
// boot colour for the rest of the screen in 4:3 and ultrawide.
float thread(vec2 p) {
	return fract(52.982 * fract(dot(p, vec2(0.0671, 0.00584))));
}

void fragment() {
	vec2 canvas = vec2(1920.,1080.);
	vec2 p = UV * canvas;
	vec2 q = (UV - .5) * vec2(1.16,1.);
	vec3 edging = vec3(.055,.333,.641);
	vec3 field = mix(vec3(.033,.58,.757),vec3(.047,.327,.778),smoothstep(.14,1.,UV.y));
	vec3 light = mix(field,vec3(.307,.863,.885),exp(-dot(q,q)*4.6));
	vec2 weave = vec2(p.x-1.67*p.y,p.x+1.67*p.y);
	light *= .998 + .024 * (cos(weave.x) + cos(weave.y));
	light += (thread(floor(p))-.5)*.054;
	vec2 seam = abs(p-canvas*.5) - vec2(842.,422.);
	float d = length(max(seam,vec2(0.))) + min(max(seam.x,seam.y),0.);
	float rim = smoothstep(70.,88.,d);
	float welt = exp(-pow(abs(d-80.)*.144,2.));
	light = mix(light,edging, .68*rim+.32*smoothstep(95.,117.,d));
	light *= 1. - .34 * welt + .115 * exp(-pow(abs(d-91.)*.186,2.));
	// One quarter of the rounded rectangle, from top centre to right.
	if (abs(d-80.) < 12.) {
		float u = seam.x <= 0. ? seam.x+842. : 842. + (seam.y>0. ?
				80.*atan(seam.x,seam.y) : 40.*PI-seam.y);
		float step_size = (842.+40.*PI+422.)/56.;
		float run = mod(u+.5*step_size,step_size) - .5*step_size;
		float from_end = max(0.,abs(run)-5.5);
		float y = d-80.;
		float a = length(vec2(from_end,y));
		float shadow = length(vec2(from_end,y-1.45));
		light *= 1. - .58*(1.-smoothstep(2.1,4.8,shadow));
		vec3 floss = mix(vec3(.46,.77,.867),vec3(1.,.99,.88),1.-smoothstep(.45,3.,abs(y+.75)));
		light = mix(light,floss,1.-smoothstep(1.77,2.68,a));
	}
	float edge = min(min(p.x,1920.-p.x),min(p.y,1080.-p.y));
	COLOR = vec4(mix(edging,light,smoothstep(1.,20.,edge)),1.);
}
