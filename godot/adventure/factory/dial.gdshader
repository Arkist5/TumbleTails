shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

// Press dies are striped on the OUTSIDE. The prize picker has three
// moving arcs and a tiny cross at the centre. Both tick down inward.
instance uniform float heat = 0.0;
instance uniform float warn = 0.0;
uniform bool picker = false;

float stripe(float r, float centre, float half_width, float aa) {
	return 1.0 - smoothstep(half_width-aa,half_width+aa,abs(r-centre));
}

void fragment() {
	vec2 offset = (UV - .5) * 2.;
	float r = length(offset);
	float a = atan(offset.x,offset.y) / TAU;
	float aa = clamp(fwidth(r)*.72,.002,.045);
	float edge = stripe(r,.934,.018,aa);
	float moving = stripe(r,mix(.80,.20,heat),.015 + .014*heat,aa);
	float fill = (1. - smoothstep(.85,.95,r)) * (.13 + .16*heat);
	float trim = 0.;
	vec3 amber = vec3(1.,.584,.018);
	if (picker) {
		float arc = smoothstep(.047,.08,abs(fract((a+heat*.5)*3.)-.5));
		trim = arc * stripe(r,.818,.058,aa);
		trim += step(min(abs(offset.x),abs(offset.y)),.018) * (1. - smoothstep(.164,.18,r));
		amber = vec3(1.,.79,.111);
	} else {
		float warning = smoothstep(.167,.276,abs(fract(24.*a + 2.*r)-.5));
		trim = warning * stripe(r,.85,.042,aa);
		if (warn > .5) {
			amber = vec3(.77,.167,1.);
			if (warn > 1.5) {
				moving += stripe(r,mix(.665,.115,heat),.018,aa);
				trim += stripe(r,.75,.018,aa);
			}
		}
	}
	float pulse = .85 + .15*cos(heat*(2.5+heat*2.5)*TAU);
	vec3 light = mix(amber,vec3(1.,.035,.013),smoothstep(.22,.84,heat));
	ALBEDO = light * mix(.87,2.64,clamp(edge+trim+moving,0.,1.))*pulse;
	ALPHA = min(.97,edge+trim+fill+moving);
}
