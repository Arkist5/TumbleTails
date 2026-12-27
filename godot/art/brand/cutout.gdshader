shader_type canvas_item;
render_mode unshaded;

// Cream piping around a cut felt silhouette and a short contact shadow.
void fragment() {
	vec2 step_size = vec2(1./1920., 1./1080.);
	vec4 c = texture(TEXTURE, UV);
	vec2 down = UV - vec2(0.,.015);
	float pip = 0.;
	float shade = 0.;
	for (int i=0; i<16; i++) {
		vec2 dir = vec2(cos(float(i)*.39269908),sin(float(i)*.39269908));
		pip = max(pip, texture(TEXTURE,UV + dir*step_size*9.).a);
		shade += texture(TEXTURE,down + dir*step_size*(11.+9.*float(i%2))).a;
	}
	float alpha = max(pip,c.a);
	vec3 body = mix(vec3(1.,.985,.922), c.rgb, c.a);
	float dark = .415 * min(shade*.15, 1.);
	COLOR = vec4(mix(vec3(.03,.21,.46),body,alpha), max(alpha, dark));
}
