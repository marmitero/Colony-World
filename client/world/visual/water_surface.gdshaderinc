#include "res://world/visual/daylight.gdshaderinc"

uniform vec4 deep_color : source_color = vec4(.075,.22,.29,1.0);
uniform vec4 glow_color : source_color = vec4(.28,.47,.47,1.0);
uniform float wave_height = .045;
uniform bool shoreline = false;
uniform bool fine_ripples = true;
uniform int profile = 0; // Legacy, river, sea, pond and ocean.
uniform float flow_rate = 0.0;
uniform float sea_level = -.58;
uniform bool reflect_sky = false;
uniform sampler2D cloud_density : filter_linear_mipmap, repeat_enable;
uniform bool reflect_scene = false;
uniform sampler2D reflection_frame : source_color, filter_linear, repeat_disable;
uniform vec3 reflection_eye;
uniform mat4 reflection_projection;
uniform float sea_phase = 0.0;
uniform vec4 foam_contacts[4]; // World X/Z, lifetime remaining, impact strength.
uniform vec4 sheltered_cove = vec4(0.0);
uniform vec4 tidal_bounds = vec4(0.0); // First/last X and min/max Z.
uniform float tidal_texel = 0.0;
uniform sampler2D tidal_channel : filter_linear, repeat_disable;
#include "res://world/visual/coast_distance.gdshaderinc"
varying vec3 water_world;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx)*.1031);
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

float noise_2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0),vec2(1),fract(p));
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}

float cove_shelter(vec2 position) {
	vec2 local = (position-sheltered_cove.xy)/max(vec2(1.0),sheltered_cove.zw);
	return 1.0-smoothstep(.54,1.02,length(local));
}

vec3 tidal_section(vec2 p) {
	if (p.x <= tidal_bounds.x || p.x >= tidal_bounds.y ||
		p.y < tidal_bounds.z || p.y > tidal_bounds.w) { return vec3(0.0); }
	float station = (p.x-tidal_bounds.x)/(tidal_bounds.y-tidal_bounds.x);
	float u = mix(tidal_texel*.5,1.0-tidal_texel*.5,station);
	return textureLod(tidal_channel,vec2(u,.5),0.0).rgb;
}

float tidal_influence(float bank, float coast) {
	return smoothstep(0.0,.38,bank)*(1.0-smoothstep(-6.5,3.2,coast));
}

float marine_phase(vec2 point) {
	return dot(point,vec2(.12,.36))+sea_phase;
}

void vertex() {
	water_world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	vec2 p = water_world.xz;
	float coast_fade = profile==2 ? smoothstep(.5,5.0,UV2.x) : 1.0;
	if (profile==4) {
		float coast = shore_distance(p);
		coast_fade = smoothstep(1.0,9.0,coast)*mix(1.0,.18,cove_shelter(p));
		vec3 section = tidal_section(p);
		if (section.y>0.0) {
			float inset = section.y-abs(p.y-section.x);
			coast_fade = max(coast_fade,.30*tidal_influence(inset,coast));
		}
	}
	if (profile==1 && use_coast) {
		float estuary = smoothstep(-4.0,2.6,shore_distance(p));
		VERTEX.y = mix(VERTEX.y,sea_level+.012,estuary);
	}
	VERTEX.y += coast_fade * wave_height * (
		sin(profile==4 ? marine_phase(p) : dot(p,vec2(.18,.61))+TIME*1.31)
		+ .35*sin(dot(p,vec2(-.29,.41))+TIME*.92+.7*sin(p.x*.23)));
	water_world.y = (MODEL_MATRIX * vec4(VERTEX,1.0)).y;
}

void fragment() {
#ifdef WATER_OCEAN
	// Beyond the fade, skip the ripple and reflection work for fully obscured water.
	vec3 sight = water_world-CAMERA_POSITION_WORLD;
	float haze = smoothstep(48.0,308.0,length(sight.xz));
	vec3 horizon = vec3(0.0);
	if (haze>0.0) {
		vec3 ray = normalize(sight);
		horizon = atmospheric_color(ray)+celestial_glow(ray);
		float horizon_density = texture(cloud_density,cloud_field_coordinates(ray)).r;
		horizon = mix(horizon,cloud_shading(horizon_density),cloud_opacity(horizon_density,ray));
		if (haze>=1.0) {
			ALBEDO = vec3(0.0);
			SPECULAR = 0.0;
			EMISSION = horizon;
		}
	}
	if (haze<1.0) {
#endif
	vec2 p = water_world.xz;
	float coast = profile==4 ? shore_distance(p) : 0.0;
	float bank = profile==4 ? max(0.0,coast) : profile==0 ? 5.0 : max(0.0,UV2.x);
	float depth = profile==4 ? 7.0*smoothstep(-1.7,18.0,bank) : profile==0 ? 1.3 : max(0.0,UV2.y);
	float shelter = profile==4 ? cove_shelter(p) : 0.0;
	depth *= mix(1.0,.47,shelter);
	vec3 section = profile==4 ? tidal_section(p) : vec3(0.0);
	float channel_bank = section.y-abs(p.y-section.x);
	float tide = tidal_influence(channel_bank,coast);
	if (tide>0.0) {
		float shelf = min(1.1,section.y*.28);
		float channel_depth = section.z*(.16*smoothstep(0.0,shelf,channel_bank)
			+.84*smoothstep(shelf,section.y,channel_bank));
		depth = mix(depth,channel_depth,tide);
	}
	vec2 detail_uv = profile==1 ? vec2(UV.x-TIME*flow_rate,UV.y) : p;
	float a;
	float b;
	if (profile==1) {
		a = dot(detail_uv,vec2(.85,2.9))+1.10*sin(detail_uv.x*.83)+1.1*noise_2d(detail_uv*.85);
		b = dot(detail_uv,vec2(1.97,-4.3))+.71*sin(detail_uv.x*1.17+detail_uv.y)+1.4*noise_2d(detail_uv*1.13);
	} else {
		float swell = sin(profile==4 ? marine_phase(p) : dot(p,vec2(.18,.61))+TIME*1.31);
		a = dot(p,vec2(.95,1.77))+TIME*1.65+.88*sin(p.x*.49)+2.60*noise_2d(p*.34);
		b = dot(p,vec2(-1.52,2.15))+TIME*2.16+.74*sin(p.y*.43)+2.40*noise_2d(p*.41)+.62*swell;
	}
	float ripple = .58*sin(a)+.42*sin(b);
	vec2 slope = vec2(.074*cos(a)-.052*cos(b),.080*cos(a)+.076*cos(b));
	if (fine_ripples) {
		float cross_ripple = dot(detail_uv,vec2(5.4,-7.5))+TIME*.82+1.45*sin(b)+.89*sin(a);
		float capillary = cos(cross_ripple)*(1.0-smoothstep(26.0,66.0,length(VERTEX)));
		slope += vec2(.047,-.061)*capillary;
		ripple += .16*sin(cross_ripple);
	}
	float bank_impact = 0.0;
	if (tide>0.0) {
		// A front enters each mouth and fades toward the middle. Side crests
		// travel toward the banks, with a smaller rebound into the channel.
		float west = p.x-tidal_bounds.x;
		float east = tidal_bounds.y-p.x;
		float from_west = smoothstep(-44.0,44.0,east-west);
		float travel = mix(east,west,from_west);
		float texture_drift = p.x+TIME*mix(.76,-.76,from_west);
		float phase = travel*.68-TIME*1.55+noise_2d(vec2(texture_drift*.22,p.y*.27))*1.08;
		float incident = phase+channel_bank*3.9+TIME*3.1;
		float rebound = phase-channel_bank*4.7+TIME*3.0;
		float bank_zone = 1.0-smoothstep(.30,2.2,channel_bank);
		float flowing = .72*sin(phase)+.28*sin(phase*1.7+(p.y-section.x)*.84);
		ripple = mix(ripple,flowing,tide*.76);
		vec2 current_slope = vec2(mix(-1.0,1.0,from_west)*.073*cos(phase),
			sign(p.y-section.x)*bank_zone*(.10*cos(incident)+.032*cos(rebound)));
		slope = mix(slope,current_slope,tide*.76);
		float runup = .26+.32*(.5+.5*sin(phase+TIME*1.08));
		float crest = smoothstep(.32,.88,sin(incident)+.18*sin(rebound));
		float foam_breakup = .44+.56*smoothstep(.24,.78,noise_2d(vec2(texture_drift*1.24,channel_bank*5.5)));
		float wash = 1.0-smoothstep(runup,runup+1.15,channel_bank);
		float wet_edge = 1.0-smoothstep(.06,.25,channel_bank);
		bank_impact = (wash*crest*1.10+wet_edge*.23)*foam_breakup;
	}
	slope *= mix(1.0,.28,shelter);
	vec3 disturbed = normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(slope.x,0.0,slope.y));
	float fresnel = pow(1.0-clamp(dot(disturbed,VIEW),0.0,1.0),3.6);
	float surface_glint = smoothstep(.72,1.06,ripple)*(.09+.15*fresnel);

	// Use authored bathymetry to attenuate the submerged sediment texture.
	float attenuation = exp(-depth * ((profile==2 || profile==4) ? .73 : 1.24));
	float sediment = noise_2d(p*2.5 + vec2(.057*sin(a),.057*cos(b)));
	float stone = smoothstep(.61,.90,noise_2d(p*5.8)) * .18;
	vec3 bed = mix(vec3(.103,.091,.053),vec3(.26,.22,.129),sediment)+stone*vec3(.6,.55,.40);
	vec3 water = mix(deep_color.rgb,glow_color.rgb,.15+.14*ripple+.15*fresnel);
	water = mix(water,water*vec3(1.09,1.17,1.06),tide*.60);
	water = mix(water,vec3(.085,.28,.26),shelter*.44);
	vec3 tint = mix(water,bed,attenuation*(.90-.47*fresnel));
	float caustic = smoothstep(.67,.98,sin(a+b)*.51+.54*sin(1.53*b-a));
	tint += vec3(.12,.145,.096)*caustic*attenuation*.52;
	tint += vec3(.18,.23,.23)*surface_glint*mix(1.0,.38,shelter);

	float foam = 0.0;
	if (profile==2 || profile==4) {
		// Breakers brighten on the incoming crest and thin as they wash over sand.
		float swell = sin(marine_phase(p)-bank*.28);
		float beach_rim = 1.0-smoothstep(.08,1.95,bank);
		float breaking = smoothstep(.55,1.6,bank)*(1.0-smoothstep(2.5,6.1,bank));
		foam = (beach_rim*.83+breaking*.72)*smoothstep(.28,.94,swell+.46*noise_2d(p*.74+TIME*.1));
		// Keep open-sea breakers on the beach and bend the foam into the channel.
		float opening = smoothstep(0.0,.70,channel_bank)*(1.0-smoothstep(1.0,5.0,coast));
		foam = max(foam*(1.0-opening),clamp(bank_impact*tide,0.0,1.0));
#ifdef WATER_OCEAN
		if (bank<17.0) {
			for (int i=0; i<4; i++) {
				vec4 contact=foam_contacts[i];
				float age=1.0-contact.z;
				float radius=.80+age*1.8;
				vec2 offset=p-contact.xy;
				if (contact.z>.0 && dot(offset,offset)<radius*radius) {
					float feather=1.0-smoothstep(.20,radius,length(offset));
					float filaments=smoothstep(.31,.77,noise_2d(p*5.5));
					foam=max(foam,feather*contact.z*(.45+contact.w*.55)*(.51+.49*filaments));
				}
			}
		}
#endif
	} else if (profile==1) {
		float flecks = noise_2d(detail_uv*vec2(2.2,5.2));
		float channel_centre = smoothstep(.13,.95,bank);
		foam = smoothstep(.65,.91,flecks) * smoothstep(.55,.96,ripple) * (.27+.19*channel_centre);
		foam += (1.0-smoothstep(.08,.42,bank)) * smoothstep(.5,.84,flecks)*.31;
	} else if (shoreline) {
		float edge = 26.5+1.8*sin(p.x*.12)+.9*sin(p.x*.26+1.2);
		foam=(1.0-smoothstep(.1,.62,abs(p.y-edge-.57)))*smoothstep(.48,.96,ripple);
	}
	if (profile==1 && use_coast) {
		float outlet = shore_distance(p);
		if (outlet>3.5) { discard; }
		float mix_tide = smoothstep(-2.5,3.5,outlet);
		tint = mix(tint,vec3(.17,.32,.32),mix_tide);
		foam *= 1.0-mix_tide;
	}
	bool marine = profile==2 || profile==4;
	vec3 reflection = vec3(0.0);
	float reflected = 0.0;
	if (reflect_sky) {
		vec3 direction = normalize(mat3(INV_VIEW_MATRIX)*reflect(-VIEW,normalize(mix(NORMAL,disturbed,reflect_scene ? 1.0 : .54))));
		vec3 sky = atmospheric_color(direction) + .66*celestial_reflection(direction);
		float density = texture(cloud_density,cloud_field_coordinates(direction)).r;
		sky = mix(sky,cloud_shading(density),cloud_opacity(density,direction));
		reflection = sky*mix(vec3(.72,.87,.94),vec3(.61,.77,.91),float(marine));
		reflected = (marine ? .16 : .10)+fresnel*(marine ? .64 : .43);
		if (reflect_scene) {
			// Sample the mirrored camera at the water plane, then bend its image with the ripples.
			vec4 projected = reflection_projection*vec4(vec3(p.x,sea_level,p.y)-reflection_eye,1.0);
			if (projected.w>.015) {
				vec2 mirrored_uv = projected.xy/projected.w*vec2(.5,-.5)+.5;
				mirrored_uv += slope*vec2(.195,.135)*(.56+.44*fresnel);
				vec2 edge = smoothstep(vec2(.0),vec2(.065),min(mirrored_uv,1.0-mirrored_uv));
				vec4 scene = texture(reflection_frame,mirrored_uv);
				float in_frame = edge.x*edge.y*scene.a;
				vec3 reflected_scene = scene.rgb/max(scene.a,.04)*vec3(.83,.90,.97);
				reflection = mix(reflection,reflected_scene,in_frame);
				reflected = mix(reflected,.36+.60*fresnel,in_frame*mix(1.0,.64,shelter));
			}
		}
	}
	float froth = foam*.66*mix(1.0,.36,shelter);
	float wet_surface = reflected*(1.0-.84*froth);
	ALBEDO = mix(tint,vec3(.68,.79,.75),froth)*(1.0-wet_surface);
	EMISSION = reflection*wet_surface;
	NORMAL = disturbed;
	ROUGHNESS = mix(marine ? .16 : .28,.65,foam)+.09*shelter;
	SPECULAR = marine ? .34 : .23;
#ifdef WATER_OCEAN
	if (haze>0.0) {
		ALBEDO *= 1.0-haze;
		SPECULAR *= 1.0-haze;
		EMISSION = mix(EMISSION,horizon,haze);
	}
	}
#endif
}
