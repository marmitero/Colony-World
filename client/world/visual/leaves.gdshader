shader_type spatial;
render_mode cull_disabled, diffuse_burley;

#include "res://world/visual/wind.gdshaderinc"
#include "res://world/visual/daylight.gdshaderinc"

uniform sampler2D leaf_texture : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 leaf_color : source_color = vec4(1.0);
uniform float wind_strength = 1.0;

void vertex() {
	vec2 root = MODEL_MATRIX[3].xz;
	float height = max(VERTEX.y, 0.0);
	float crown = smoothstep(.72, 3.8, height);
	float flutter = .90 + .10 * sin(TIME * 3.2 + height * 1.8);
	VERTEX.xz += local_bend(MODEL_MATRIX, wind_at(root) * (.20 * wind_strength * crown * flutter));
}

void fragment() {
	vec4 leaf = texture(leaf_texture,UV) * leaf_color;
	ALBEDO = moonlit_albedo(leaf.rgb * vec3(1.07,1.0,.82));
	ALPHA = leaf.a;
	ALPHA_SCISSOR_THRESHOLD = .22;
	ROUGHNESS = .91;
	BACKLIGHT = leaf.rgb * .2;
}
