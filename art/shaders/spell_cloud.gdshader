shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform float fade : hint_range(0.0,1.0) = 1.0;
uniform float turbulence = 1.0;
float hash(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float noise(vec2 p){
	vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void fragment(){
	vec2 p = UV*2.0-1.0;
	float n = noise(p*3.5+vec2(TIME*0.65,-TIME*1.8))*0.62 + noise(p*9.0+vec2(-TIME*0.9,TIME))*0.38;
	float d=length(p)+turbulence*(n-0.48)*0.55;
	float falloff=pow(max(0.0,1.0-d),2.2);
	vec3 hot=mix(COLOR.rgb,vec3(1.0,0.92,0.79),pow(falloff,3.4)*0.64);
	ALBEDO=hot;
	ALPHA=falloff*(0.52+n*0.72)*COLOR.a*fade;
}
