shader_type spatial;
render_mode cull_disabled;
// A short arc of water through a broken seal. UVs are unnecessary. The
// stamps on the particles store the nozzle speed and the offset in time.
instance uniform float grow = 0.;
instance uniform float heat = 0.;
instance uniform float warn = 0.;
varying float bright;

void vertex() {
	vec4 rnd = INSTANCE_CUSTOM;
	float falling = fract(grow*(1.36+.321*rnd.g)+rnd.r);
	float t = falling * .748;
	float force = 1.-.74*heat;
	float up = 5.77 + 1.66*rnd.b;
	vec3 start = vec3(0.,.158,-.46);
	vec3 vel = vec3((rnd.a-.5)*1.98,up,-(1.41+rnd.g));
	vec3 p = t*vel + vec3(0.,-10.35*t*t,0.);
	float s = (.057+.079*rnd.b)*(.81+.19*sin(11.*grow+3.*rnd.r));
	VERTEX *= vec3(s,s*(2.2-falling),s);
	VERTEX.z -= .26*VERTEX.y;
	VERTEX *= force*(1.-smoothstep(.83,.97,falling));
	VERTEX += start+force*p;
	bright = .55*rnd.a+.45*falling;
}

void fragment() {
	vec3 blue = mix(vec3(.021,.386,.915),vec3(.17,.65,1.),warn);
	vec3 c = mix(blue,vec3(.83,1.,1.),smoothstep(.17,.84,bright));
	ALBEDO = c;
	EMISSION = c*.31;
	ROUGHNESS = .215;
	SPECULAR = .54;
}
