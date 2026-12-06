shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, fog_disabled;

#include "res://world/visual/daylight.gdshaderinc"

uniform sampler2D cloud_panorama : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 sky_direction;

float sky_hash(vec2 point) {
	return fract(sin(dot(point,vec2(127.1,311.7)))*43758.5453);
}

float sky_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 blend = smoothstep(vec2(0.0),vec2(1.0),fract(p));
	return mix(mix(sky_hash(cell),sky_hash(cell+vec2(1,0)),blend.x),
		mix(sky_hash(cell+vec2(0,1)),sky_hash(cell+vec2(1,1)),blend.x),blend.y);
}

vec2 disk_coordinates(vec3 sight,vec3 axis,float radius) {
	vec3 right = normalize(cross(vec3(0,1,0),axis));
	vec3 up = cross(axis,right);
	float compression = mix(.88,1.0,smoothstep(.02,.30,abs(axis.y)));
	return vec2(dot(sight,right)/radius,dot(sight,up)/(radius*compression));
}

float disk_coverage(float r) {
	float edge = clamp(fwidth(r)*.75,.004,.065);
	return 1.0-smoothstep(1.0-edge,1.0+edge,r);
}

vec3 draw_disks(vec3 sky,vec3 direction) {
	float horizon = smoothstep(-.005,.007,direction.y);
	vec3 sun = sky_sun_direction;
	if (dot(direction,sun)>.98) {
		vec2 surface = disk_coordinates(direction,sun,sun_radius());
		float r = length(surface);
		float limb = sqrt(max(0.0,1.0-r*r));
		float granules = .61*sky_noise(surface*19.0)+.39*sky_noise(surface*51.0);
		float air = 1.0-smoothstep(.015,.32,direction.y);
		vec3 center = mix(vec3(1.0,.96,.85),vec3(1.0,.87,.60),air);
		vec3 edge = mix(vec3(1.0,.71,.43),vec3(.96,.40,.15),air);
		vec3 photosphere = mix(edge,center,pow(limb,.67))*(.94+.12*granules);
		sky = mix(sky,photosphere,disk_coverage(r)*horizon);
	}
	vec3 moon = -sun;
	if (dot(direction,moon)>.987) {
		vec2 surface = disk_coordinates(direction,moon,MOON_RADIUS);
		float r = length(surface);
		float maria = smoothstep(.39,.68,sky_noise(surface*3.9+vec2(5,2)));
		float ridges = sky_noise(surface*18.0+24.0);
		float crater = 1.0-smoothstep(.035,.10,length(surface-vec2(-.28,.22)));
		float shade = .91-.34*maria+.15*ridges-.13*crater;
		vec3 lunar_rock = mix(vec3(.68,.76,.89),vec3(.79,.66,.56),
			1.0-smoothstep(.015,.29,direction.y));
		sky = mix(sky,lunar_rock*shade,disk_coverage(r)*horizon);
	}
	return sky;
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
	vec2 celestial = vec2(atan(direction.z,direction.x),direction.y)*142.0;
	vec2 star_cell = floor(celestial);
	vec2 star_pos = vec2(sky_hash(star_cell),sky_hash(star_cell+13.0))*.73+.135;
	float star = (1.0-smoothstep(.045,.14,length(fract(celestial)-star_pos)))
		* smoothstep(.977,1.0,sky_hash(star_cell+87.0));
	color += vec3(.76,.86,1.0)*star*(1.0-sky_daylight)*(1.0-cloud)*smoothstep(.08,.34,direction.y);
	color = draw_disks(color,direction);
	ALBEDO = mix(color,cloud_color,cloud*.74);
}
