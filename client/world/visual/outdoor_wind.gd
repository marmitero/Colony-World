extends RefCounted
## Shared outdoor wind and the short-lived trail used by the grass shader.

const MAX_FOOTFALLS := 8
const RECOVERY_SECONDS := 1.15
const SAMPLE_SECONDS := .13
const AUTO_STRENGTH := 1.30
const AUTOMATIC_BEARINGS := [64.0, 148.0, 244.0, 424.0]
const SEGMENT_SECONDS := 120
const DWELL_SECONDS := 75
const WIND_PERIOD := SEGMENT_SECONDS*3
const CLOUD_RATE := .0035

var time := 0.0
var sampling_time := 0.0
var wind := automatic_wind(0.0)
var cloud_shift := Vector2.ZERO
var manual := false
var manual_wind := Vector2.ZERO
var cloud_bias := Vector2.ZERO
var cloud_travel := PackedVector2Array()
var footfalls := PackedVector4Array()
var last_positions: Dictionary = {}

func _init() -> void:
	# Integrate the periodic wind once. Clients joining later get the same cloud phase.
	cloud_travel.resize(WIND_PERIOD+1)
	var previous:=automatic_wind(0.0)
	for i in range(1,WIND_PERIOD+1):
		var next:=automatic_wind(i)
		cloud_travel[i]=cloud_travel[i-1]+(previous+next)*.5*CLOUD_RATE
		previous=next

static func automatic_wind(weather:float)->Vector2:
	var phase:=fposmod(weather,WIND_PERIOD)
	var segment:=floori(phase/SEGMENT_SECONDS)
	var fraction:=smoothstep(DWELL_SECONDS,SEGMENT_SECONDS,fposmod(phase,SEGMENT_SECONDS))
	var angle:=deg_to_rad(lerpf(AUTOMATIC_BEARINGS[segment],AUTOMATIC_BEARINGS[segment+1],fraction))
	return Vector2(sin(angle),-cos(angle))*AUTO_STRENGTH

func automatic_cloud(weather:float)->Vector2:
	var phase:=fposmod(weather,WIND_PERIOD)
	var i:=floori(phase)
	var active:=cloud_travel[i].lerp(cloud_travel[i+1],phase-i)
	var cycles:=floorf(weather/WIND_PERIOD)
	var total:=cloud_travel[WIND_PERIOD]
	return wrap_cloud(active+Vector2(fposmod(float(total.x)*cycles,1.0),fposmod(float(total.y)*cycles,1.0)))

func update(delta: float, weather_seconds: float = -1.0, visual_rate:float=1.0) -> void:
	time += delta
	var weather := time if weather_seconds<0.0 else weather_seconds
	wind=automatic_wind(weather)
	var natural_cloud:=automatic_cloud(weather)
	if manual:
		wind=manual_wind
		cloud_shift=wrap_cloud(cloud_shift+wind*delta*visual_rate*CLOUD_RATE)
		cloud_bias=wrap_cloud(cloud_shift-natural_cloud)
	else:
		cloud_shift=wrap_cloud(natural_cloud+cloud_bias)
	RenderingServer.global_shader_parameter_set("outdoor_wind",wind)
	sampling_time += delta

func wrap_cloud(point:Vector2)->Vector2:
	return Vector2(fposmod(point.x,1.0),fposmod(point.y,1.0))

func set_compass_wind(strength:float,bearing:float)->void:
	var angle:=deg_to_rad(bearing)
	manual_wind=Vector2(sin(angle),-cos(angle))*strength

func sample(id: String, point: Vector2) -> void:
	var previous: Vector2 = last_positions.get(id,point)
	last_positions[id] = point
	var step := point-previous
	if step.length_squared() < .08 or step.length_squared() > 4.0:
		return
	if footfalls.size() == MAX_FOOTFALLS:
		footfalls.remove_at(0)
	footfalls.append(Vector4(point.x,point.y,step.angle(),time))

func upload(material: ShaderMaterial) -> void:
	while not footfalls.is_empty() and time-footfalls[0].w >= RECOVERY_SECONDS:
		footfalls.remove_at(0)
	if material == null:
		return
	var packed := PackedVector4Array()
	packed.resize(MAX_FOOTFALLS)
	for i in range(footfalls.size()):
		var entry := footfalls[i]
		entry.w = 1.0 - smoothstep(0.0,RECOVERY_SECONDS,time-entry.w)
		packed[i] = entry
	material.set_shader_parameter("footfalls",packed)
	material.set_shader_parameter("footfall_count",footfalls.size())
