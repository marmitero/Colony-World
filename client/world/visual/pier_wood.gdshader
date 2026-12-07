shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform bool joined_boards = false;
uniform float water_level = -.58;
uniform bool model_timber = false;
uniform vec4 timber_tint : source_color = vec4(1.0);
uniform bool horizontal_timber = false;
varying float elevation;
varying vec3 local_position;
varying vec3 local_normal;

float wood_hash(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*.1031);
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

float grain_noise(vec2 p) {
	vec2 cell=floor(p);
	vec2 f=smoothstep(vec2(0.0),vec2(1.0),fract(p));
	return mix(mix(wood_hash(cell),wood_hash(cell+vec2(1,0)),f.x),
		mix(wood_hash(cell+vec2(0,1)),wood_hash(cell+vec2(1,1)),f.x),f.y);
}

void vertex() {
	elevation=(MODEL_MATRIX*vec4(VERTEX,1.0)).y;
	local_position=VERTEX;
	local_normal=NORMAL;
}

void fragment() {
	vec2 grain=UV;
	vec3 wood=COLOR.rgb;
	if (model_timber) {
		vec3 normal=abs(normalize(local_normal));
		vec3 local=local_position;
		grain=normal.x>normal.z ? vec2(local.z,local.y) : vec2(local.x,local.y);
		if (horizontal_timber && normal.x<.8) {
			grain=vec2(local.y+local.z,local.x);
		} else if (normal.y>.65) {
			grain=local.xz;
		}
		wood=timber_tint.rgb;
	}
	float join_shadow=1.0;
	if (joined_boards) {
		float board=floor(UV.x*3.25);
		join_shadow=mix(.34,1.0,smoothstep(.006,.062,min(fract(UV.x*3.25),1.0-fract(UV.x*3.25))));
		grain.x+=wood_hash(vec2(board,0))*.8;
		wood*=.84+.30*wood_hash(vec2(board,4.0));
	}
	float knot=0.0;
	float rings=0.0;
	if (!model_timber && UV2.x>.5) {
		vec2 end=UV*vec2(1.0,1.08)-vec2(.015,-.021);
		float radius=length(end)+.013*grain_noise(UV*25.0);
		rings=.5+.5*sin(radius*142.0);
		knot=1.0-smoothstep(.012,.032,radius);
	} else {
		vec2 knot_cell=vec2(grain.x*1.8,grain.y*.45);
		vec2 grid=floor(knot_cell);
		vec2 local=fract(knot_cell)-vec2(.38+.27*wood_hash(grid),.43);
		vec2 stretched=local*vec2(1.0,2.2);
		float radius=length(stretched);
		knot=(1.0-smoothstep(.025,.145,radius))*step(.54,wood_hash(grid+3.0));
		grain.x+=knot*local.x*1.8+.024*sin(grain.y*3.8)+.022*sin(grain.y*8.3+grain.x*4.0);
		rings=grain_noise(grain*vec2(69.0,1.9))*.7+grain_noise(grain*vec2(22.0,.65))*.3;
	}
	float wear=grain_noise(grain*vec2(7.5,2.3));
	float pores=grain_noise(grain*vec2(112.0,7.0));
	float wet=1.0-smoothstep(water_level+.05,water_level+.38,elevation+wear*.11);
	vec3 base=wood*(.76+.37*rings+.13*wear);
	base=mix(base,vec3(.17,.105,.064),knot*.64);
	base*=join_shadow*mix(1.0,.71,wet)*(.9+pores*.16);
	vec3 wet_base=mix(base,base*vec3(.79,1.05,.78),wet*.7);
	ALBEDO=model_timber ? mix(wood,wet_base,1.0-smoothstep(30.0,68.0,length(VERTEX))) : wet_base;
	ROUGHNESS=mix(.76,.32,wet);
	SPECULAR=.24+wet*.16;
}
