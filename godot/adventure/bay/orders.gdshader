shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled, depth_draw_never;

// On the sloping ends a flat decal would lose its outer rim under the
// planks. Follow the Islander's two gradients right out to the gunwale.
uniform vec2 station = vec2(0.,1.);
instance uniform float heat = 0.;
instance uniform float ring = 0.;
instance uniform float grow = 0.;
instance uniform float warn = 0.;

void vertex() {
	float x = station.x+VERTEX.x*station.y;
	VERTEX.y += max(-8.-x,0.)/3.+max(x-8.,0.)*(.85/2.7);
}

float line(float distance_to_edge, float width, float aa) {
	return 1.-smoothstep(width-aa,width+aa,abs(distance_to_edge));
}

void fragment() {
	vec2 p = (UV-.5)*2.;
	float radius = length(p);
	float aa = clamp(fwidth(radius)*.64,.004,.048);
	if (radius > .994) { discard; }
	float turn = atan(p.x,-p.y+.00001)/TAU;
	float arc = fract(turn+1.);
	float boundary = 1.-smoothstep(.938-aa,.963+aa,radius);
	float progress = clamp(ring,.001,1.);
	float pulse = .5+.5*sin(7.*grow+smoothstep(.148,.91,progress)*5.);
	float tick = line(fract(turn*8.+.5)-.5,.022,.015);
	float rim = line(radius-.85,.057,aa);
	float trim = line(radius-.85,.104,aa);
	vec3 white = vec3(2.01,1.86,1.34);
	vec3 shadow = vec3(.013,.009,.043);
	vec3 color = vec3(.007,.714,.546);
	float shine = .0;
	float luminous = .0;
	float wash = .0;
	float edge = .0;
	float mark = .0;
	float ground = .0;
	if (heat < 1.5) {
		// Pump. A gold plus, four stitching marks and a green fill.
		color = vec3(1.32,.455,.007);
		float fill = smoothstep(.056,.93,progress);
		color = mix(color,vec3(.017,1.32,.629),smoothstep(.013,.173,ring));
		edge = mix(.71+.23*pulse,1.,fill);
		shine = .94*step(arc,progress)*rim;
		wash = .33;
		ground = .22;
		mark = (1.-smoothstep(.225,.268,max(abs(p.x),abs(p.y)))) *
				(1.-smoothstep(.047,.101,min(abs(p.x),abs(p.y))));
		luminous = tick * smoothstep(.621,.661,radius)*(1.-smoothstep(.687,.748,radius));
	} else if (heat < 2.5) {
		// Return fire. Four diamond pointers move towards the breech.
		color = vec3(.011,1.1,1.19);
		float along = abs(fract(4.*turn+.5)-.5);
		float arrow = radius - along*.82;
		luminous = line(arrow-.448-.074*pulse,.065,aa)*(1.-smoothstep(.181,.21,along));
		edge = .36 + .63*step(.24,fract(turn*8.+.11*grow));
		wash = .15;
		ground = .318;
	} else {
		// At a threatened station the white beat shrinks towards the
		// point of impact. Three notches mark a ball, teeth mark a bite.
		color = mix(vec3(1.13,.054,.009),vec3(1.42,.009,.051),.42+.58*progress);
		edge = 1.;
		float stripes = abs(fract(13.*turn+.5)-.5);
		float tooth = smoothstep(.473,.521,radius-.631*stripes);
		float lugs = line(fract(3.*turn+.5)-.5,.091,.01);
		luminous = mix(lugs*step(.545,radius),tooth,warn)*(1.-smoothstep(.701,.763,radius));
		float inner = mix(.73,.071,progress);
		float closing = line(radius-inner,.027,aa);
		wash = .329+.26*progress+.216*(1.-step(inner,radius))*progress+.084*pulse;
		ground = .342;
		shine = max(.91*closing,rim*step(arc,progress)*.91);
		vec2 aim = abs(p);
		mark = line(min(aim.x,aim.y),.026,aa)*smoothstep(.044,.102,radius)*(1.-smoothstep(.27,.32,radius));
		mark += line(radius-.204,.025,aa);
	}
	float body = max(rim*edge,luminous);
	vec3 base = mix(shadow,color,wash);
	base = mix(base,shadow,trim);
	base = mix(base,color,body);
	ALBEDO = mix(base,white,clamp(max(shine,.84*luminous)+.95*mark,0.,1.));
	ALPHA = min(.99,max(max(max(.964*trim,body),shine+mark),.21+ground+.46*wash))*boundary;
}
