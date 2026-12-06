global uniform vec3 sky_sun_direction;
global uniform float sky_daylight;
global uniform float sky_twilight;
global uniform vec2 sky_cloud_shift;

vec3 atmospheric_color(vec3 direction) {
	float height = clamp(direction.y, 0.0, 1.0);
	float horizon = pow(1.0-height, 3.3);
	float heading = max(dot(normalize(vec3(direction.x,.06,direction.z)),
		normalize(vec3(sky_sun_direction.x,.06,sky_sun_direction.z))),0.0);
	vec3 zenith = mix(vec3(.018,.034,.085), vec3(.22,.47,.74), sky_daylight);
	vec3 rim = mix(vec3(.105,.153,.26),vec3(.71,.83,.84),sky_daylight);
	vec3 sunset = mix(vec3(.60,.28,.33),vec3(1.0,.57,.31),pow(heading,3.0));
	rim = mix(rim,sunset,sky_twilight*.87);
	return mix(zenith,rim,horizon);
}

vec3 celestial_glow(vec3 direction) {
	float solar = max(0.0,dot(direction,sky_sun_direction));
	float lunar = max(0.0,dot(direction,-sky_sun_direction));
	float sun_above = smoothstep(-.035,.025,sky_sun_direction.y);
	float moon_above = smoothstep(-.025,.055,-sky_sun_direction.y);
	vec3 sun_tint = mix(vec3(1.0,.97,.78),vec3(1.0,.56,.26),sky_twilight);
	return sun_tint*sun_above*(.27*pow(solar,32.0)+.90*smoothstep(.99945,.99970,solar))
		+vec3(.67,.78,1.0)*moon_above*(.12*pow(lunar,96.0)+.67*smoothstep(.99952,.99976,lunar));
}

vec2 cloud_coordinates(vec3 direction) {
	return direction.xz / max(.21, direction.y+.23)*.14 - sky_cloud_shift + vec2(.44,.23);
}
