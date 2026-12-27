// Shared by every ruins shader: one wind, one way to read the packed detail maps.
vec3 wind_at(vec3 world, float time) {
	float gust = sin(world.x * 0.23 - time * 1.1) * 0.5 + sin(world.x * 0.11 + world.z * 0.17 - time * 0.67) * 0.5;
	float flutter = sin(world.x * 2.1 + world.z * 1.7 - time * 4.3);
	return vec3(0.62 + gust * 0.45 + flutter * 0.10, 0.0, 0.18 + gust * 0.16 - flutter * 0.08);
}

// Height comes back in `height`, the bumped normal in `bent`. Most points face one axis, so
// the other two samples are skipped when they would not show.
void triplanar(sampler2D map, vec3 p, vec3 n, float scale, float relief, out vec3 bent, out float height) {
	vec3 w = pow(abs(n), vec3(5.0));
	w /= w.x + w.y + w.z;
	w = max(w - 0.04, 0.0);
	w /= w.x + w.y + w.z;
	p *= scale;
	vec3 dx = dFdx(p);
	vec3 dy = dFdy(p);
	vec3 push = vec3(0.0);
	height = 0.0;
	if (w.x > 0.0) {
		vec3 s = textureGrad(map, p.zy, dx.zy, dy.zy).xyz;
		push += vec3(0.0, s.y * 2.0 - 1.0, s.x * 2.0 - 1.0) * w.x;
		height += s.z * w.x;
	}
	if (w.y > 0.0) {
		vec3 s = textureGrad(map, p.xz + 0.37, dx.xz, dy.xz).xyz;
		push += vec3(s.x * 2.0 - 1.0, 0.0, s.y * 2.0 - 1.0) * w.y;
		height += s.z * w.y;
	}
	if (w.z > 0.0) {
		vec3 s = textureGrad(map, p.xy + 0.71, dx.xy, dy.xy).xyz;
		push += vec3(s.x * 2.0 - 1.0, s.y * 2.0 - 1.0, 0.0) * w.z;
		height += s.z * w.z;
	}
	bent = normalize(n + push * relief);
}
