shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform float strength = 0.0;

void fragment() {
	float travel = 1.0 - UV.y;
	float spread = mix(.14,.53,travel);
	float churn = sin(travel*35.0-TIME*5.0+sin(UV.x*25.0))*sin(UV.x*89.0+travel*32.0+TIME*.8);
	float edge = abs(abs(UV.x-.5)-spread+churn*.022);
	float arms = (1.0-smoothstep(.012,.042,edge)) * smoothstep(-.35,.75,churn);
	float center = (1.0-smoothstep(.018,.12,abs(UV.x-.5))) * smoothstep(.23,.9,churn);
	float fade = smoothstep(0.0,.15,travel)*(1.0-smoothstep(.36,1.0,travel));
	ALBEDO = vec3(.70,.91,.88);
	ALPHA = (arms*.48+center*.20)*fade*strength;
}
