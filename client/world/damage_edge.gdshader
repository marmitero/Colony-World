shader_type canvas_item;
render_mode unshaded;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	vec2 edge = abs(UV - vec2(0.5)) * 2.0;
	float vignette = smoothstep(0.70, 1.0, max(edge.x, edge.y));
	COLOR = vec4(0.68, 0.10, 0.09, vignette * strength);
}
