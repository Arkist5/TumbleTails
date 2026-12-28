shader_type sky;
// The party room, a very long way away and out of focus.
float dots(vec2 uv, float count, float size, float seed, out float tone) {
	vec2 cell = floor(uv*count);
	vec2 f = fract(uv*count)-.5;
	float h = fract(sin(dot(cell,vec2(127.1,311.7))+seed)*43758.5453);
	float k = fract(h*57.31);
	tone = fract(h*13.7);
	vec2 off = (vec2(k,fract(h*91.7))-.5)*.4;
	float d = length(f-off);
	return smoothstep(size,size*.82,d)*step(.60,h)*(.55+.45*smoothstep(size*.5,size,d));
}
void sky() {
	float y = EYEDIR.y;
	float a = atan(EYEDIR.x,EYEDIR.z)/6.28318;
	vec3 wall = mix(vec3(.13,.055,.17),vec3(.055,.035,.13),smoothstep(-.1,.9,y));
	wall = mix(wall,vec3(.33,.13,.15),smoothstep(.45,.0,abs(y-.03))*.75);
	float tone;
	float glow = dots(vec2(a*22.,y*3.7),1.,.30,1.7,tone);
	vec3 bulb = tone < .25 ? vec3(1.,.42,.35) : tone < .5 ? vec3(1.,.78,.36) : tone < .75 ? vec3(.36,.86,.80) : vec3(.70,.52,1.);
	wall += bulb*glow*.42*smoothstep(-.05,.1,y)*smoothstep(.72,.45,y);
	float small = dots(vec2(a*61.,y*9.8),1.,.22,9.3,tone);
	wall += mix(vec3(1.,.70,.35),vec3(1.,.9,.7),tone)*small*.30*smoothstep(-.02,.05,y)*smoothstep(.4,.25,y);
	COLOR = wall;
}
