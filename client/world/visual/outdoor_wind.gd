extends RefCounted
## Shared outdoor wind and the short-lived trail used by the grass shader.

const MAX_FOOTFALLS := 8
const RECOVERY_SECONDS := 1.15
const SAMPLE_SECONDS := .13

var time := 0.0
var sampling_time := 0.0
var wind := Vector2(.6,.35)
var cloud_shift := Vector2.ZERO
var manual := false
var manual_wind := Vector2.ZERO
var cloud_bias := Vector2.ZERO
const CLOUD_RATE := .0035
var footfalls := PackedVector4Array()
var last_positions: Dictionary = {}

func update(delta: float, weather_seconds: float = -1.0, visual_rate:float=1.0) -> void:
	time += delta
	var weather := time if weather_seconds<0.0 else weather_seconds
	var kx := TAU*29.0/3600.0
	var kz := TAU*19.0/3600.0
	var ax := fposmod(weather,3600.0)*kx
	var az := fposmod(weather,3600.0)*kz
	wind = Vector2(.34+.49*cos(ax),.18+.47*sin(az))
	# Analytic integral of both components. The texture repeats at the wrap.
	var natural_cloud := Vector2(
		fposmod((.34*weather+.49/kx*sin(ax))*CLOUD_RATE,1.0),
		fposmod((.18*weather-.47/kz*cos(az))*CLOUD_RATE,1.0))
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
