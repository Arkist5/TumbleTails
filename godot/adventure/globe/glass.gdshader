shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, fog_disabled, shadows_disabled;
varying vec3 dome;
void vertex() { dome = NORMAL; }
void fragment() {
	float edge = pow(1.-abs(dot(normalize(NORMAL),VIEW)),3.4);
	float a = atan(dome.x,dome.z);
	float pane = smoothstep(.06,.0,abs(a-.72)-.11)*smoothstep(.12,.3,dome.y)*smoothstep(.84,.66,dome.y);
	pane += .6*smoothstep(.05,.0,abs(a-1.03)-.03)*smoothstep(.16,.3,dome.y)*smoothstep(.8,.66,dome.y);
	pane += .7*smoothstep(.06,.0,abs(a+2.3)-.10)*smoothstep(.2,.4,dome.y)*smoothstep(.8,.6,dome.y);
	ALBEDO = vec3(.36,.60,.86)*edge*.46+vec3(.75,.90,1.)*pane*.15;
}
