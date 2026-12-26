shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform float fade : hint_range(0.0,1.0) = 1.0;
uniform float flicker : hint_range(0.0,1.0) = 0.0;
void fragment() {
	float ripple = sin(TIME*19.0 + UV.x*6.3 + UV.y*8.5)*0.5+0.5;
	float pulse = 1.0-flicker*0.25*ripple;
	ALBEDO=mix(COLOR.rgb,vec3(1.0,0.95,0.83),pow(COLOR.a,5.0)*0.32);
	ALPHA=pow(COLOR.a,1.26)*fade*pulse;
}
