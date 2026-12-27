shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Dense cloth on the top of the cushion. Fade the crossing threads
// independently as their spacing falls below two screen pixels.
uniform sampler3D weave : repeat_enable, filter_linear_mipmap;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec2 p = mat2(vec2(.88295,.46947),vec2(-.46947,.88295)) * local.xz;
	vec2 uv = p * vec2(53., 67.);
	vec2 visible = vec2(1.) - smoothstep(vec2(.22), vec2(.49), fwidth(uv));
	vec2 rib = cos(uv * 6.283185) * visible;
	float cloth = dot(rib, vec2(.034,.036)) + rib.x* .019 * sin(uv.y*3.14159) * visible.y;
	vec3 fibres = texture(weave, local * vec3(.67,1.68,1.23)).rgb - .5;
	float fleck = texture(weave, local*.118).g - .5;
	vec3 dye = COLOR.rgb * (1. + fleck * .19 + dot(fibres,vec3(.056,.109,.08)) + cloth);
	float d = length(local.xz);
	float quilt = pow(abs(cos(atan(p.y,p.x)*9.)),4.);
	dye *= 1. - .054 * quilt * smoothstep(.87,2.09,d) * (1. - smoothstep(3.71,3.95,d));
	ALBEDO = dye;
	ROUGHNESS = .871;
	SPECULAR = .159;
	NORMAL = normalize(NORMAL + vec3((fibres.rg*.286 + rib*.078) * (1. - smoothstep(6.,16.,-VERTEX.z)),0.));
}
