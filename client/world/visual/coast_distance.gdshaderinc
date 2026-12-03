uniform sampler2D coast_distance : filter_linear, repeat_disable;
uniform vec4 coast_extent = vec4(0.0,0.0,1.0,1.0);
uniform float distance_scale = 32.0;
uniform bool use_coast = false;

float shore_distance(vec2 position) {
	vec2 uv = (position-coast_extent.xy)/coast_extent.zw;
	if (any(lessThan(uv,vec2(0.0))) || any(greaterThan(uv,vec2(1.0)))) { return distance_scale; }
	return (textureLod(coast_distance,uv,0.0).r*2.0-1.0)*distance_scale;
}
