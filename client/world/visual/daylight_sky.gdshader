shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, fog_disabled;

#include "res://world/visual/daylight.gdshaderinc"

uniform sampler2D cloud_panorama : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 sky_direction;

float sky_hash(vec2 point) {
	return fract(sin(dot(point,vec2(127.1,311.7)))*43758.5453);
}

void vertex() {
	sky_direction = VERTEX;
}

void fragment() {
	vec3 direction = normalize(sky_direction);
	vec3 color = atmospheric_color(direction) + celestial_glow(direction);
	vec2 cloud_uv = cloud_coordinates(direction);
	vec3 cloud_sample = texture(cloud_panorama,cloud_uv).rgb;
	float cloud = smoothstep(.02,.28,cloud_sample.r-cloud_sample.b*.78)
		* smoothstep(.018,.26,direction.y);
	vec3 cloud_color = mix(vec3(.10,.145,.235),vec3(.91,.92,.88),sky_daylight);
	cloud_color = mix(cloud_color,vec3(.97,.60,.49),sky_twilight*.66);
	color = mix(color,cloud_color,cloud*.74);
	vec2 celestial = vec2(atan(direction.z,direction.x),direction.y)*142.0;
	vec2 star_cell = floor(celestial);
	vec2 star_pos = vec2(sky_hash(star_cell),sky_hash(star_cell+13.0))*.73+.135;
	float star = (1.0-smoothstep(.045,.14,length(fract(celestial)-star_pos)))
		* smoothstep(.977,1.0,sky_hash(star_cell+87.0));
	color += vec3(.76,.86,1.0)*star*(1.0-sky_daylight)*(1.0-cloud)*smoothstep(.08,.34,direction.y);
	ALBEDO = color;
}
