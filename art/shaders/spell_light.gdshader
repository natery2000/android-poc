shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform float fade : hint_range(0.0,1.0) = 1.0;
uniform float flicker : hint_range(0.0,1.0) = 0.0;
void fragment() {
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * fade * (1.0-flicker*0.22*(0.5+0.5*sin(TIME*23.0+UV.x*19.0)));
}
