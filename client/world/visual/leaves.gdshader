shader_type spatial;
render_mode cull_disabled, diffuse_burley;

uniform sampler2D leaf_texture : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 leaf_color : source_color = vec4(1.0);
uniform float wind_strength = 1.0;

void vertex() {
	vec2 root = MODEL_MATRIX[3].xz;
	float phase = dot(root,vec2(.13,.19));
	float height = max(VERTEX.y,0.0);
	float crown = smoothstep(.55,4.8,height);
	float breeze = sin(TIME*1.35 + phase)*.105 + sin(TIME*2.9 + phase*.8 + height)*.038;
	VERTEX.x += wind_strength * crown * breeze;
	VERTEX.z += wind_strength * crown * cos(TIME*1.17 + phase + height*.6)*.081;
}

void fragment() {
	vec4 leaf = texture(leaf_texture,UV) * leaf_color;
	ALBEDO = leaf.rgb * vec3(1.07,1.0,.82);
	ALPHA = leaf.a;
	ALPHA_SCISSOR_THRESHOLD = .22;
	ROUGHNESS = .91;
	BACKLIGHT = leaf.rgb * .2;
}
