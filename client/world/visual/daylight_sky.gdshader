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

float solar_veil(vec3 direction) {
	vec2 drift = cloud_coordinates(direction);
	// Thin horizontal strands use world-space cloud drift, independent of the solar disk.
	vec2 strands = drift*vec2(19.0,63.0);
	float wisps = .68*sky_noise(strands)+.32*sky_noise(strands*2.1+vec2(11.0,3.0));
	float low_sun = 1.0-smoothstep(.10,.42,sky_sun_direction.y);
	return mix(.22,.42,low_sun)+.37*smoothstep(.26,.80,wisps);
}

vec3 moonlit_clouds(vec3 sky,vec3 direction,vec2 uv) {
	vec3 moon = -sky_sun_direction;
	float night = 1.0-sky_daylight;
	float under = moon.y-direction.y;
	float band = smoothstep(-.10,.11,under)*(1.0-smoothstep(.28,.61,under));
	float near_moon = smoothstep(.77,.98,dot(direction,moon));
	if (night*band*near_moon<.001 || moon.y<.02 || direction.y<.025) {
		return sky;
	}
	vec2 streak = uv*vec2(15.0,44.0);
	float billows = .68*sky_noise(streak)+.32*sky_noise(streak*2.25+vec2(4.5,16.0));
	float coverage = smoothstep(.18,.73,billows)*night*band*near_moon;
	float glow = pow(max(0.0,dot(direction,moon)),18.0);
	vec3 silver = mix(vec3(.115,.15,.22),vec3(.54,.62,.77),glow*.78);
	// Translucent clouds soften the lunar disk and retain its halo.
	return mix(sky,silver,coverage*.75)+vec3(.12,.16,.24)*coverage*glow;
}

vec3 draw_disks(vec3 sky,vec3 direction) {
	float horizon = smoothstep(-.005,.007,direction.y);
	vec3 sun = sky_sun_direction;
	if (dot(direction,sun)>.98) {
		vec2 surface = disk_coordinates(direction,sun,sun_radius());
		float r = length(surface);
		float limb = sqrt(max(0.0,1.0-r*r));
		float veil = solar_veil(direction);
		float air = 1.0-smoothstep(.015,.32,direction.y);
		vec3 center = mix(vec3(.98,.96,.90),vec3(1.0,.91,.76),air);
		vec3 edge = mix(vec3(.83,.83,.79),vec3(.91,.66,.49),air);
		vec3 photosphere = mix(edge,center,pow(limb,.57));
		float disk = disk_coverage(r)*horizon;
		vec3 mist = mix(vec3(.79,.83,.85),vec3(.86,.60,.46),air*.76);
		float fringe = (1.0-smoothstep(.82,1.28,r))*horizon;
		sky = mix(sky,mist,fringe*veil*.24);
		sky = mix(sky,photosphere,disk*(1.0-veil*.58));
		sky = mix(sky,mist,disk*veil*.25);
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
	ALBEDO = moonlit_clouds(mix(color,cloud_color,cloud*.74),direction,cloud_uv);
}
