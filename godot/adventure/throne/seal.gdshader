shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, fog_disabled;

// A royal seal stamped on the floor. Draw nothing across a missing
// drawer. All distances are in metres and share the attack's profile.
uniform int design = 0;  // mitten, wish, bow, backswing or roar
instance uniform float warn = .0; // bit mask of missing pieces
instance uniform float heat = .0; // winding up
instance uniform float grow = .0; // flourish after contact
instance uniform vec4 ring = vec4(1.68,1.,1.,.0);
varying vec2 mark;
varying vec2 where;

void vertex() {
	mark = VERTEX.xz;
	where = (MODEL_MATRIX * vec4(VERTEX,1.)).xz;
}

float line(float d, float width, float aa) {
	return 1.-smoothstep(width-aa,width+aa,abs(d));
}

float cushion(vec2 p) {
	// Three toes and a low stitched pad.
	p.x = abs(p.x);
	float d = length((p-vec2(.0,-.205))*vec2(.735,.97))-.267;
	d = min(d,length((p-vec2(.0,.231))*vec2(1.,.91))-.139);
	return min(d,length((p-vec2(.322,.129))*vec2(1.,.89))-.132);
}

float spark(vec2 p) {
	float a = .5+.5*cos(5.*atan(p.x,p.y+.000001));
	return length(p)-.263-.24*a*a;
}

float bow(vec2 p) {
	// Also see RoyalMove.bow_gap. Leave room to get in between the
	// two mitts when his forehead hits the floor.
	p.x = abs(p.x);
	float d = length(p-vec2(.0,2.49))-2.184;
	d = min(d,length(p-vec2(.0,4.71))-.995);
	return min(d,length(p-vec2(2.968,3.616))-1.287);
}

void fragment() {
	float r = length(mark);
	float a = atan(mark.x,mark.y+.000001);
	float aa = clamp(.736*fwidth(r),.009,.071);
	float t = clamp(heat,.0,1.);
	float flash = .654+.346*cos(TAU*t*(1.7+2.3*t));
	float urgent = smoothstep(.527,.88,t);
	float dist = r - ring.x;
	float icon = 0.;
	float piping = .0;
	float fill = .0;
	float tick = .0;
	float seam = .035;
	float end = grow;
	float stroke = .0;
	vec3 accent = vec3(1.,.564,.025);
	vec3 outline = vec3(.203,.024,.081);
	vec3 white = vec3(1.,.827,.417)*1.94;

	if (design <= 1) {
		vec2 stamp = vec2(mark.x,-mark.y)/ring.x;
		float d = design == 0 ? cushion(stamp) : spark(stamp);
		icon = 1.-smoothstep(-aa*.53,aa*.53,d);
		piping = step(.26,fract((a/TAU)*27.+t)) * line(dist+.146,.043,aa);
		float rim = mix(.83,.12,t)*ring.x;
		tick = line(r-rim,.026+t*.009,aa);
		// A second dial fills clockwise from the outside.
		float clock = step(.5-a/TAU,t);
		stroke = line(dist+.119,.061,aa) * clock;
		if (design==1) {
			accent = vec3(.843,.11,.907);
		}
	} else if (design==2) {
		dist = bow(mark);
		float teeth = smoothstep(.0,.14,abs(fract((abs(mark.x)+mark.y)*2.)-.5));
		piping = teeth*line(dist+.174,.053,aa);
		stroke = line(dist+.321,.018,aa);
		icon = 1.-smoothstep(-aa,aa,cushion(vec2(abs(mark.x)-2.968,3.616-mark.y)*.83));
		tick = line(dist+1.94*(1.-t),.039,aa);
		accent = vec3(.965,.099,.096);
	} else if (design==3) {
		float angle = clamp(a,-ring.z,ring.z);
		vec2 axis = vec2(sin(angle),cos(angle));
		dist = length(mark-axis*ring.x)-ring.y;
		float around = (ring.z-ring.w*angle)*ring.x;
		float walk = fract((around-3.*t-4.*grow)*.45);
		float away = abs(r-ring.x);
		float chevron = line(walk+.35*away-.716,.084,aa*.42);
		icon = chevron*(1.-smoothstep(.67,.843,away))*step(abs(a),ring.z+.02);
		piping = line(dist+.171,.052,aa)*step(.39,fract(around*1.146));
		float lead = ring.z*ring.x*2.*grow;
		tick = line(dist+.83*(1.-t),.026,aa);
		stroke = line(around-lead,.094,aa)*step(abs(a),ring.z);
		end = smoothstep(.0,1.25,lead-around);
		accent = vec3(1.,.286,.054);
	} else {
		dist = abs(r-2.87)-.563;
		float d = .671-abs(fract(18.*a/TAU)-.5);
		float arrow = line(r+d-3.14,.073,aa);
		icon = arrow;
		piping = line(dist+.153,.044,aa);
		tick = line(r-mix(2.36,3.29,t),.042,aa);
		accent = vec3(.538,.113,1.);
		white = vec3(1.,.895,.191)*2.4;
	}

	float deck = length(where);
	if (dist>.172 || deck>15.75) { discard; }
	if (warn > .5 && deck > 4.2) {
		int shift = deck > 9.8 ? 8 : 0;
		float n = shift > 0 ? 16. : 8.;
		int lane = int(mod(round(atan(where.x,where.y)/TAU*n),n));
		if ((int(warn) & (1 << (lane+shift)))!=0) { discard; }
	}
	float lip = line(dist,seam,aa);
	fill = (1.-smoothstep(-.083,.071,dist));
	float ground = (.228+.217*t+.128*flash)*fill;
	vec3 hot = design==4 ? vec3(.85,.19,1.) : vec3(1.,.035,.031);
	vec3 paint = mix(accent,hot,urgent);
	float ink = line(dist,.116,aa);
	vec3 colour = mix(paint,outline,ink);
	colour = mix(colour,paint*2.9,clamp(piping+lip,0.,1.));
	colour = mix(colour,white,mix(.371,.924,flash)*icon);
	colour = mix(colour,white,clamp(tick+stroke,.0,1.));
	float alpha = max(ground,.74*ink);
	alpha = max(alpha,max(max(icon,piping),max(max(tick,lip),stroke)));
	ALBEDO = colour;
	ALPHA = clamp(alpha,.0,.993)*(1.-end)*smoothstep(.0,.107,t);
}
