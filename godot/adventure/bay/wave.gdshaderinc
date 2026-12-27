// Height and horizontal gradient in world metres. BayWater.crest is the
// sampler used by the performers. Follow this phase even in slow motion.
vec3 channel(vec2 p, float t, float gale) {
	float lee = 1. - smoothstep(21.,37.,length(p));
	float h = mix(.288,1.+.81*gale,lee);
	vec3 phase = p.x*vec3(.492,.189,1.63) + p.y*vec3(.33,-.76,.773)
			+ t*vec3(1.91,1.42,2.74);
	vec3 scale = h*vec3(.132,.079,.034);
	vec3 change = cos(phase)*scale;
	return vec3(-dot(change,vec3(.492,.189,1.63)),dot(sin(phase),scale),-dot(change,vec3(.33,-.76,.773)));
}
