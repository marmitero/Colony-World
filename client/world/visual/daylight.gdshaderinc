global uniform vec3 sky_sun_direction;
global uniform float sky_daylight;
global uniform float sky_twilight;
global uniform vec2 sky_cloud_shift;
global uniform vec4 sky_nama_horizon;
global uniform vec4 sky_grade_horizon;
global uniform vec3 sky_grade_zenith;
global uniform vec4 sky_grade_glow;
global uniform vec4 sky_weather_zenith;
global uniform vec4 sky_weather_horizon;
global uniform vec4 sky_moon_tint;

vec3 atmospheric_color(vec3 direction) {
	float height = clamp(direction.y, 0.0, 1.0);
	float horizon = pow(1.0-height, 3.3);
	float heading = max(dot(normalize(vec3(direction.x,.06,direction.z)),
		normalize(vec3(sky_sun_direction.x,.06,sky_sun_direction.z))),0.0);
	vec3 zenith = mix(vec3(.018,.034,.085), vec3(.22,.47,.74), sky_daylight);
	vec3 rim = mix(vec3(.105,.153,.26),vec3(.71,.83,.84),sky_daylight);
	vec3 sunset = mix(vec3(.60,.28,.33),vec3(1.0,.57,.31),pow(heading,3.0));
	rim = mix(rim,sunset,sky_twilight*.87);
	float last_light = 1.0-smoothstep(.07,.38,abs(sky_sun_direction.y));
	float sample_weight = sky_nama_horizon.w*last_light*(1.0-pow(heading,5.0))*.24;
	rim = mix(rim,sky_nama_horizon.xyz*.70,sample_weight);
	zenith = mix(zenith,sky_grade_zenith,sky_grade_horizon.w*.5);
	rim = mix(rim,sky_grade_horizon.xyz,sky_grade_horizon.w*.48);
	float east = pow(heading,4.0)*sky_grade_glow.w;
	vec3 dawn = sky_grade_glow.xyz * mix(.30,.91,sky_daylight);
	rim = mix(rim,dawn,east*.5);
	vec3 weather = mix(sky_weather_zenith.xyz,sky_weather_horizon.xyz,horizon);
	return mix(mix(zenith,rim,horizon),weather,sky_weather_zenith.w);
}

float sun_radius() {
	// Sine of the angular radius, from 7.5° high in the sky to 9° near the horizon.
	return mix(.131,.156,1.0-smoothstep(.05,.52,abs(sky_sun_direction.y)));
}

const float MOON_RADIUS = .119;

vec3 sun_halo_color() {
	vec3 halo = mix(vec3(1.0,.91,.73),vec3(1.0,.62,.34),sky_twilight);
	return mix(halo,sky_grade_glow.xyz,sky_grade_glow.w*.33);
}

float sun_visibility() {
	return 1.0-sky_weather_horizon.w*.76;
}

float moon_visibility() {
	return 1.0-sky_weather_horizon.w*.73;
}

vec3 moon_color(vec3 base) {
	return mix(base,sky_moon_tint.xyz,sky_moon_tint.w*.40);
}

vec3 celestial_glow(vec3 direction) {
	float solar = max(0.0,dot(direction,sky_sun_direction));
	float lunar = max(0.0,dot(direction,-sky_sun_direction));
	float sun_above = smoothstep(-.18,.045,sky_sun_direction.y);
	float moon_above = smoothstep(-.14,.07,-sky_sun_direction.y);
	return sun_halo_color()*sun_above*sun_visibility()*(.22*pow(solar,18.0)+.19*pow(solar,70.0))
		+moon_color(vec3(.41,.55,.83))*moon_above*moon_visibility()*(.10*pow(lunar,35.0)+.12*pow(lunar,92.0));
}

vec3 celestial_reflection(vec3 direction) {
	float solar = dot(direction,sky_sun_direction);
	float lunar = dot(direction,-sky_sun_direction);
	float sun_width = sun_radius()*.58;
	float moon_width = MOON_RADIUS*.50;
	float sun_disk = smoothstep(1.0-sun_width*sun_width,1.0,solar);
	float moon_disk = smoothstep(1.0-moon_width*moon_width,1.0,lunar);
	return celestial_glow(direction)+sun_halo_color()*sun_disk*.79*sun_visibility()*smoothstep(-.08,.05,sky_sun_direction.y)
		+moon_color(vec3(.65,.75,.97))*moon_disk*.59*moon_visibility()*smoothstep(-.04,.07,-sky_sun_direction.y);
}

vec2 cloud_coordinates(vec3 direction) {
	return direction.xz / max(.21, direction.y+.23)*.14 - sky_cloud_shift + vec2(.44,.23);
}

// Compress distant clouds toward the horizon without a singularity at eye level.
vec2 cloud_field_coordinates(vec3 direction) {
	float height = max(0.0,direction.y);
	float cloud_projection_depth = height+.31-.075*(1.0-smoothstep(0.0,.23,height));
	return direction.xz * (.44/cloud_projection_depth) - sky_cloud_shift;
}

float cloud_air_transmission(vec3 direction) {
	// Haze reduces cloud contrast toward the skyline while retaining distant silhouettes.
	return mix(.44,1.0,smoothstep(0.0,.13,direction.y))*smoothstep(-.13,-.035,direction.y);
}

float cloud_opacity(float density, vec3 direction) {
	float cover = sky_weather_horizon.w;
	return smoothstep(.39-cover*.19,.68-cover*.19,density)
		* cloud_air_transmission(direction) * mix(.76,.97,cover);
}

vec3 cloud_shading(float density) {
	vec3 shade = mix(vec3(.10,.145,.235),vec3(.91,.92,.88),sky_daylight);
	shade = mix(shade,vec3(.97,.60,.49),sky_twilight*.66);
	vec3 diffuse = mix(sky_weather_horizon.xyz,vec3(.74,.79,.88),sky_daylight*.60);
	shade = mix(shade,diffuse,sky_weather_horizon.w*.72);
	shade = mix(shade,moon_color(shade)*.56,sky_moon_tint.w*.29);
	return shade * mix(.79,1.0,smoothstep(.43,.73,density));
}

vec3 moonlit_albedo(vec3 pigment) {
	float luma = dot(pigment,vec3(.2126,.7152,.0722));
	vec3 muted = mix(pigment,vec3(luma)*vec3(.90,.97,1.09),.27);
	return mix(muted,pigment,sky_daylight);
}
