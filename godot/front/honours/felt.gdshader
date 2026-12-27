shader_type canvas_item;
render_mode unshaded;

// A padded midnight-blue lining, a soft pool of light on the turntable,
// and a faint cross weave. Coordinates in the same space as Screen.
uniform vec2 extent = vec2(1920., 1080.);

void fragment() {
	vec2 p = (UV - vec2(.5)) * extent + vec2(960., 540.);
	vec2 patch = vec2(p.x + p.y, p.x - p.y) / 160.;
	vec2 st = abs(fract(patch) - vec2(.5));
	vec2 seam = smoothstep(vec2(.465), vec2(.5), st);
	vec2 thread = smoothstep(vec2(.46), vec2(.485), st) - smoothstep(vec2(.485), vec2(.5), st);
	vec2 dash = smoothstep(vec2(.12), vec2(.25), abs(fract(patch.yx * 13.) - vec2(.5)));
	float button = 1. - smoothstep(0., .042, length(st - vec2(.5)));
	float raise = 1. - dot(st, st);
	float weave = (sin(p.x * 1.91) * cos(p.y * 1.91)) * .009;
	vec2 bulb = p - vec2(457., 414.);
	float falloff = clamp(length((p - vec2(900., 200.)) / vec2(1600., 1170.)), 0., 1.);
	vec3 felt = mix(vec3(.11, .25, .42), vec3(.036, .086, .205), falloff);
	felt += raise * .042 - max(seam.x, seam.y) * .011 + dot(dash, thread) * .013 - button * .02;
	float beam = 1. - smoothstep(.02, 1., abs(bulb.x) / max(80., 180. + (p.y + 130.) * .45));
	float pool = 1. - smoothstep(.02, 1., length(bulb / vec2(550., 570.)));
	felt += vec3(.09, .23, .24) * pool;
	felt += vec3(.13, .125, .096) * beam * (1. - smoothstep(330., 840., p.y));
	COLOR = vec4(felt + vec3(weave), 1.);
}
