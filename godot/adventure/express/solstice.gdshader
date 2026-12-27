shader_type sky;

// The navy and cornflower bands are continuous around the horizon, even
// under the bridge. A hand-cut moon hangs over the same pass in both views.
uniform vec3 zenith : source_color = vec3(0.043, 0.079, 0.23);
uniform vec3 pass : source_color = vec3(0.40, 0.42, 0.71);
uniform vec3 light : source_color = vec3(0.19, 0.45, 0.81);

vec3 hash(vec2 seed) {
	vec3 p = fract(seed.xyx * vec3(.1031, .1030, .0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.xxy + p.yzz) * p.zyx);
}

float stars(vec2 sky, float scale) {
	vec2 tile = sky * scale;
	vec3 r = hash(floor(tile));
	vec2 p = abs(fract(tile) - .25 - r.xy * .5);
	float size = .015 + .025 * r.z * r.z;
	float disc = 1. - smoothstep(size * .23, size * 1.53, length(p));
	float glint = max(0.,1. - min(p.x + p.y * .125,p.y + p.x * .125) / (.72 * size));
	return mix(disc, max(glint,disc),step(.90,r.z)) * r.z * r.z;
}

void sky() {
	vec3 dir = EYEDIR;
	float y = dir.y;
	vec2 uv = dir.xz / (1. + abs(y));
	vec3 base = mix(pass, zenith, smoothstep(-.035, .73, pow(max(y,0.), .62)));
	float lane = .273 + .082 * sin(uv.x * 7.5 - uv.y * 3.5) + .036 * sin(uv.x * 21. + uv.y * 11.2);
	float band = smoothstep(-.07,.056,y - lane) * (1. - smoothstep(.0,.28,y - lane));
	float threads = .86 + .1 * sin(uv.x * 54. + uv.y * 21.) + .04 * sin(uv.x * 231. + uv.y * 87.);
	base += light * band * threads * .4;
	float dots = stars(uv,22.) + .52 * stars(uv+3.34, 49.);
	base += vec3(1.0,1.18,1.51) * dots * smoothstep(.055,.38,y);
	vec3 moon = normalize(vec3(-.39,.32,-1.0));
	float off = length(dir - moon);
	float glow = .018 / (off * off * 9.0 + .023);
	base += glow * vec3(.51,.68,1.0);
	vec2 spot = vec2(dot(dir - moon, normalize(cross(moon, vec3(0,1,0)))), dir.y - moon.y);
	float mark = .18 * (1. - smoothstep(.009,.012, length(spot - vec2(.032,.018))));
	mark += .11 * (1. - smoothstep(.004,.007, length(spot - vec2(.013,.034))));
	mark += .15 * (1. - smoothstep(.005,.008, length(spot + vec2(.029,.018))));
	COLOR = mix(base, vec3(1.75,1.88,2.01) - mark, 1. - smoothstep(.055, .057, off));
}
