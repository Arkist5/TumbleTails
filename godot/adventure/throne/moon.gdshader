shader_type sky;

// Celeste. The moon sits behind the heart over the palace in the north.
// Keep its elevation in world space as the view tumbles into the well.
uniform vec3 zenith : source_color = vec3(.098,.098,.275);
uniform vec3 lilac : source_color = vec3(.404,.310,.624);
uniform vec3 dawn : source_color = vec3(1.,.608,.51);
uniform vec3 dusk : source_color = vec3(.529,.396,.604);
uniform vec3 violet : source_color = vec3(.271,.239,.443);
uniform vec3 well : source_color = vec3(.161,.157,.267);

vec3 dice(vec2 p) {
	vec3 k = fract(p.xxy*vec3(.1031,.1099,.0957));
	k += dot(k,k.zxy+27.18);
	return fract((k.xxy+k.yzz)*k.zyx);
}

float star(vec2 sky, float density) {
	vec2 point = sky*density;
	vec3 seed = dice(floor(point));
	vec2 at = abs(fract(point)-.23-seed.xy*.54);
	float size = mix(.013,.039,seed.z*seed.z);
	float spark = 1.-smoothstep(.0,size,length(at));
	if (seed.z > .93) {
		float cuts = min(at.x+.145*at.y,at.y+.145*at.x);
		spark += .81*(1.-smoothstep(.0,size*.61,cuts));
	}
	return spark*pow(seed.z,3.);
}

void sky() {
	vec3 d = EYEDIR;
	float az = radians(13.7);
	float el = radians(6.6);
	vec3 light = vec3(sin(az)*cos(el),sin(el),-cos(az)*cos(el));
	float near = length(d-light);
	vec2 map = d.xz/(1.+abs(d.y));
	float north = smoothstep(-.63,.95,dot(light.xz,d.xz));
	vec3 horizon = mix(dusk,dawn,north);
	vec3 base = mix(horizon,lilac,smoothstep(-.043,.275,d.y));
	base = mix(base,zenith,smoothstep(.137,.82,d.y));
	base = mix(base,violet,smoothstep(.02,.276,-d.y));
	base = mix(base,well,smoothstep(.245,.84,-d.y));
	float field = star(map,24.) + .57*star(map + vec2(.333,.717),42.);
	base += vec3(.92,.87,1.) * field * smoothstep(.049,.247,d.y) * 1.45;
	float aura = exp(-3.64*near*near) + 1.05*exp(-35.*near*near);
	base += aura * vec3(.24,.085,.043);
	float disc = 1.-smoothstep(.1066,.1096,near);
	vec3 pearl = mix(vec3(1.53,.73,.33),vec3(2.24,1.74,1.04),smoothstep(-.01,.181,d.y));
	base += vec3(.44,.222,.067)*exp(-251.*max(.0,near-.108));
	COLOR = mix(base,pearl,disc);
}
