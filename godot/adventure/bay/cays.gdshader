shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

// Distant scenery has sun and contact baked into the vertex colours.
// Weight in U drives the palms, the buoyant plume and the wet sand.
uniform int kind = 0;
instance uniform float grow = 0.;
instance uniform float warn = 0.;
varying float mist;
varying float breakwater;

void vertex() {
	float base = length(VERTEX.xz);
	float t = grow;
	float drift = dot(VERTEX.xz, vec2(.142,.104));
	breakwater = 0.;
	float gust = 1.+warn*.75;
	if (kind == 0) {
		float breeze = sin(drift+t*1.82) + .4*sin(t*3.64+drift*2.19);
		VERTEX.xz += vec2(.208,-.118)*UV.x*breeze*gust;
	} else if (kind == 1) {
		VERTEX.x += UV.x * (2.2*sin(t*.48+UV.x*4.6)+warn*4.2);
		VERTEX.y += UV.x * (1.19*cos(t*.77+UV.x*5.1));
		VERTEX.z += UV.x * (1.5*sin(t*.62+UV.x*3.8));
	} else {
		float wake = sin(TAU*7.*UV.y + t*1.95 + UV.x*4.);
		breakwater = .58 + .42*wake;
		VERTEX.y += .038*wake;
	}
	mist = smoothstep(41.,156.,base);
}

void fragment() {
	vec3 base = COLOR.rgb;
	if (kind == 2) {
		base *= .83 + .24*breakwater;
	} else {
		base *= (1. + .58 * UV.y);
	}
	float haze = smoothstep(61.,168.,length(VERTEX)) * (.28 + warn*.52);
	vec3 sky = mix(vec3(.61,.80,.85),vec3(.25,.34,.54),warn);
	vec3 shade = mix(vec3(1.),vec3(.41,.58,.79),warn*(1.-.93*UV.y*float(kind!=2)));
	ALBEDO = mix(base*shade,sky,clamp(haze+mist*.043,0.,.91));
}
