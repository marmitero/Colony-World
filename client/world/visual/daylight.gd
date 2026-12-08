extends RefCounted
## Server time advances against a monotonic clock so local clock changes cannot jump the sun.

const CYCLE_SECONDS := 3600.0
const LIGHT_INTERVAL := 1.0/15.0
const NamaqualandDay := preload("res://world/visual/namaqualand_day.gd")
const NamaqualandNight := preload("res://world/visual/namaqualand_night.gd")

var last_server_ms := 0
var anchor := 1800.0
var target := 1800.0
var elapsed := LIGHT_INTERVAL
var preview_rate := 1.0
var preview_offset := 0.0
var sun_direction := Vector3.UP
var daylight := 1.0
var twilight := 0.0
var cloud_cover := 0.0

func synchronize(server_ms:int, round_trip_ms:int=0)->void:
	if server_ms<=last_server_ms:return
	var sample:=float(server_ms)*.001+clampf(round_trip_ms*.0005,0.0,.3)
	if last_server_ms==0 or absf(anchor-sample)>5.0:
		anchor=sample
		elapsed=LIGHT_INTERVAL
	target=sample
	last_server_ms=server_ms

func advance(delta:float)->void:
	anchor+=delta
	target+=delta
	anchor=move_toward(anchor,target,delta*.30)
	preview_offset+=delta*(preview_rate-1.0)
	elapsed+=delta

func visual_time()->float:
	return anchor+preview_offset

func reset_preview()->void:
	preview_rate=1.0
	preview_offset=0.0
	elapsed=LIGHT_INTERVAL

func sample(seconds:float)->void:
	var angle:=TAU*(fposmod(seconds,CYCLE_SECONDS)/CYCLE_SECONDS-.25)
	var elevation:=sin(angle)*.91
	var axis:=Vector3(.91,0,-.41).normalized()
	var horizontal:=axis*cos(angle)+Vector3(axis.z,0,-axis.x)*sin(angle)*.38
	sun_direction=Vector3(horizontal.x,elevation,horizontal.z).normalized()
	cloud_cover=NamaqualandNight.cloud_cover(seconds)
	daylight=smoothstep(-.16,.24,sun_direction.y)
	twilight=(1.0-smoothstep(.05,.39,absf(sun_direction.y)))*smoothstep(-.23,-.07,sun_direction.y)

func illuminate(sun:DirectionalLight3D,env:Environment,cloud_shift:Vector2,light_tint:Color,
		ambient_tint:Color,indoors:bool,reduced:bool,dry_light:float,city_grade:float=0.0)->void:
	if elapsed<LIGHT_INTERVAL:return
	elapsed=fmod(elapsed,LIGHT_INTERVAL)
	sample(visual_time())
	RenderingServer.global_shader_parameter_set("sky_sun_direction",sun_direction)
	RenderingServer.global_shader_parameter_set("sky_daylight",daylight)
	RenderingServer.global_shader_parameter_set("sky_twilight",twilight)
	RenderingServer.global_shader_parameter_set("sky_cloud_shift",cloud_shift)
	var axis:=Vector3(-.42,.8,-.42).normalized() if indoors else sun_direction
	var day:=1.0 if indoors else daylight
	var warm:=0.0 if indoors else twilight
	var facing:=axis if axis.y>=0 else -axis
	# Limit grazing shadows near the horizon while the visible disk keeps its true orbit.
	facing.y=maxf(.16,facing.y)
	sun.look_at_from_position(Vector3.ZERO,-facing,Vector3.UP)
	var low_sun:=solar_glow(axis.y) if not indoors else 0.0
	var hour:=fposmod(visual_time(),CYCLE_SECONDS)*24.0/CYCLE_SECONDS
	var strength:=0.0 if indoors else NamaqualandDay.weight(hour)
	var grade:=NamaqualandDay.sample(hour,dry_light)
	var rim:=grade[1].lerp(Vector3.ONE,.21)*lerpf(.28,.86,day)
	var zenith:=grade[0]*lerpf(.13,.81,day)
	var sunrise:=(1.0-smoothstep(6.90,9.40,hour))*strength
	var glow:=grade[2]
	RenderingServer.global_shader_parameter_set("sky_grade_horizon",Vector4(rim.x,rim.y,rim.z,strength))
	RenderingServer.global_shader_parameter_set("sky_grade_zenith",zenith)
	RenderingServer.global_shader_parameter_set("sky_grade_glow",Vector4(glow.x,glow.y,glow.z,sunrise))
	sun.light_color=Color("#c0d6ff").lerp(light_tint,day).lerp(Color("#ffb570"),maxf(warm*.73,low_sun*.52))
	sun.light_color=sun.light_color.lerp(Color(glow.x,glow.y,glow.z),sunrise*low_sun*.25)
	var cover:=0.0 if indoors else cloud_cover
	var night:=0.0 if indoors else 1.0-smoothstep(-.47,-.14,axis.y)
	var overcast:=cover*day*(1.0-warm*.55)
	var moon:=NamaqualandNight.moon_exposure(-axis.y,cover)
	var moon_tint:Vector3=NamaqualandNight.Moonlit[2]
	var night_zenith:Vector3=NamaqualandNight.Clear[0].lerp(NamaqualandNight.Moonlit[0],moon)*lerpf(.020,.085,moon)
	var night_rim:Vector3=NamaqualandNight.Clear[1].lerp(NamaqualandNight.Moonlit[1],moon)*lerpf(.091,.26,moon)
	var weather_mix:=night*.81+overcast*.72*(1.0-night)
	var night_share:=night*.81/maxf(weather_mix,.001)
	var weather_zenith:Vector3=NamaqualandNight.Overcast[0].lerp(Vector3.ONE,.40).lerp(night_zenith,night_share)
	var weather_rim:Vector3=NamaqualandNight.Overcast[1].lerp(Vector3.ONE,.54).lerp(night_rim,night_share)
	RenderingServer.global_shader_parameter_set("sky_weather_zenith",Vector4(weather_zenith.x,weather_zenith.y,weather_zenith.z,weather_mix))
	RenderingServer.global_shader_parameter_set("sky_weather_horizon",Vector4(weather_rim.x,weather_rim.y,weather_rim.z,cover))
	RenderingServer.global_shader_parameter_set("sky_moon_tint",Vector4(moon_tint.x,moon_tint.y,moon_tint.z,moon))
	var diffuse:Vector3=NamaqualandNight.Overcast[2].lerp(Vector3.ONE,.48)
	sun.light_color=sun.light_color.lerp(Color(diffuse.x,diffuse.y,diffuse.z).linear_to_srgb(),overcast*.31)
	sun.light_color=sun.light_color.lerp(Color(moon_tint.x,moon_tint.y,moon_tint.z).linear_to_srgb(),night*moon*.38)
	var solar:=smoothstep(-.015,.38,axis.y)
	var lunar:=smoothstep(.03,.35,-axis.y)
	sun.light_energy=.28*lunar*(1.0-cover*.62)+(.98*solar+.14*low_sun)*(1.0-overcast*.37)
	sun.shadow_enabled=indoors or axis.y>.07 or (not reduced and axis.y<-.23)
	sun.shadow_opacity=lerpf(.34,.9,smoothstep(.10,.47,absf(axis.y)))*(1.0 if axis.y>0 else .56)*(1.0-cover*.65)
	env.ambient_light_color=Color("#b3c2de").lerp(ambient_tint,day).lerp(Color("#e1a690"),warm*.30)
	var fill:=Color(weather_rim.x,weather_rim.y,weather_rim.z).linear_to_srgb()
	env.ambient_light_color=env.ambient_light_color.lerp(fill,overcast*.23+night*moon*.15)
	env.ambient_light_energy=lerpf(.50,.70,day)-low_sun*.095+overcast*.05+night*moon*.04
	# A neutral night fill keeps painted plaster and roofs legible under dense clouds.
	var city_night:=night*city_grade
	env.ambient_light_color=env.ambient_light_color.lerp(Color("#dedbd8"),city_night*.76)
	env.ambient_light_energy=lerpf(env.ambient_light_energy,.61,city_night)
	env.background_color=Color("#202b43").lerp(Color("#abc7c7"),day).lerp(Color("#c28e79"),warm*.58)
	env.background_color=env.background_color.lerp(Color(rim.x,rim.y,rim.z).linear_to_srgb(),strength*.28)
	env.background_color=env.background_color.lerp(fill,weather_mix*.25)
	env.fog_light_color=env.background_color
	env.adjustment_enabled=not indoors
	env.adjustment_brightness=lerpf(1.075,1.0,day)
	env.adjustment_contrast=lerpf(1.045,1.0,day)
	env.adjustment_saturation=lerpf(lerpf(.84,1.0,day),1.0,city_night)


static func solar_glow(height:float)->float:
	return smoothstep(.045,.16,height)*(1.0-smoothstep(.18,.55,height))
