shader_type spatial;
// Everything in the wardrobe: felt, knitting, shiny plastic, brass, fluff and little lamps, told
// apart by a number in the mesh so that one material dresses everybody.

uniform sampler3D strands : repeat_enable, filter_linear_mipmap;
// How far the middle and the end of the soft part have swung from rest, in the piece's own space.
instance uniform vec3 bend_mid = vec3(0.0);
instance uniform vec3 bend_end = vec3(0.0);
instance uniform vec3 hang = vec3(0.0, -1.0, 0.0);
instance uniform vec4 glow : source_color = vec4(0.0);
instance uniform float wet = 0.0;
instance uniform float dipped = 0.0;
instance uniform float snowy = 0.0;

varying vec3 rest;
varying vec3 trim_tint;
varying flat float kind;
varying flat float stripe;

void vertex() {
	rest = VERTEX;
	trim_tint = CUSTOM0.rgb;
	kind = floor(UV.y + 0.5);
	stripe = CUSTOM0.w;
	float v = COLOR.a;
	if (v > 0.0) {
		vec3 swung = hang + bend_mid * (4.0 - 8.0 * v) + bend_end * (4.0 * v - 1.0);
		VERTEX += bend_mid * (4.0 * v * (1.0 - v)) + bend_end * (2.0 * v * v - v);
		vec3 a = normalize(hang);
		vec3 b = normalize(swung);
		vec3 axis = cross(a, b);
		float along = dot(a, b);
		if (along > -0.95) {
			// The shortest turn from a to b, applied to the normal.
			vec3 n = NORMAL;
			NORMAL = normalize(n * along + cross(axis, n) + axis * (dot(axis, n) / (1.0 + along)));
		}
	}
}

void fragment() {
	float into = UV.x;
	if (stripe > 0.001) {
		into = stripe * 0.21 - abs(mod(UV2.y, stripe) - stripe * 0.5);
	}
	float edge = max(stripe > 0.001 ? fwidth(UV2.y) : fwidth(UV.x), 0.0006);
	vec3 c = mix(COLOR.rgb, trim_tint, smoothstep(-edge, edge, into));
	float shade = UV2.x;
	float near = clamp(1.0 - length(fwidth(rest)) * 90.0, 0.0, 1.0);
	float wool = texture(strands, rest * 5.0).r;
	float height = 0.0;
	ROUGHNESS = 0.92;
	SPECULAR = 0.25;
	RIM = 0.35;
	RIM_TINT = 0.7;
	if (kind < 0.5) {
		height = wool * 0.0035;
		c *= mix(0.86, 1.08, wool);
	} else if (kind < 1.5) {
		// Rows of knitting: little Vs that follow the yarn.
		float row = UV2.y * 210.0;
		float across = atan(rest.x, rest.z) * 26.0 + rest.y * 60.0;
		float loops = abs(sin(row + abs(fract(across / 6.2832) - 0.5) * 5.0));
		height = loops * 0.007;
		c *= mix(1.0, 0.72 + 0.38 * loops, near) * mix(0.92, 1.05, wool);
	} else if (kind < 2.5) {
		ROUGHNESS = 0.24;
		SPECULAR = 0.55;
		RIM = 0.1;
	} else if (kind < 3.5) {
		ROUGHNESS = 0.27 + 0.10 * wool;
		METALLIC = 0.62;
		SPECULAR = 0.6;
		RIM = 0.15;
	} else if (kind < 4.5) {
		float tuft = texture(strands, rest * 9.0).r;
		height = (tuft + wool) * 0.010;
		c *= mix(0.80, 1.10, tuft);
		RIM = 0.6;
	} else {
		ROUGHNESS = 0.2;
		EMISSION = c * c * 0.55;
	}
	if (height > 0.0) {
		vec3 dx = dFdx(VERTEX);
		vec3 dy = dFdy(VERTEX);
		vec3 r1 = cross(dy, NORMAL);
		vec3 r2 = cross(NORMAL, dx);
		float size = dot(dx, r1);
		vec3 slope = sign(size) * (dFdx(height) * r1 + dFdy(height) * r2);
		NORMAL = normalize(abs(size) * NORMAL - slope * near);
	}
	c *= mix(1.0, 0.5, wet);
	c = mix(c, vec3(0.085, 0.032, 0.014), smoothstep(0.3, 0.7, dipped) * 0.92);
	if (snowy > 0.0) {
		c = mix(c, vec3(0.86, 0.92, 1.0) * mix(0.85, 1.0, shade), smoothstep(-0.04, 0.14, snowy * 0.86 - 0.33 + 0.33 * dot(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz) - 0.2 - 0.2 * sin(rest.x * 43.0 + sin(rest.y * 37.0)) * cos(rest.y * 41.0 + rest.z * 33.0)));
	}
	ROUGHNESS = mix(ROUGHNESS, 0.3, wet * 0.8);
	ALBEDO = mix(c * mix(0.42, 1.0, shade), glow.rgb, glow.a);
	AO = mix(0.6, 1.0, shade);
	EMISSION += glow.rgb * glow.a * 0.5;
}
