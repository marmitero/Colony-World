extends Node3D

const Hull=preload("res://menu_assets/boat.glb")
const Foam=preload("res://world/visual/boat_wake.gdshader")
const SEATS:Array[Vector3]=[Vector3(0,.42,-1.32),Vector3(-.42,.42,.85),Vector3(.42,.42,.85)]
var captain:=""
var hull:Node3D
var wake:MeshInstance3D
var target:=Vector2.ZERO
var heading:=0.0
var moored:=true
var strength:=0.0
var low_fx:=false
var expedition:=false
var dock:=""

func setup(low:bool)->void:
	low_fx=low
	hull=Hull.instantiate()
	hull.scale=Vector3(1.5,1.2,1.55)
	add_child(hull)
	wake=MeshInstance3D.new()
	var strip:=PlaneMesh.new()
	strip.size=Vector2(8,12)
	wake.mesh=strip
	wake.position=Vector3(0,.075,-6.1)
	wake.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material:=ShaderMaterial.new()
	material.shader=Foam
	wake.material_override=material
	add_child(wake)
	wake.hide()

func apply(data:Dictionary)->void:
	var point:=Vector2(data["x"],data["z"])
	if captain!=data["owner"] or point.distance_to(target)>8.0 or bool(data["moored"])!=moored:
		position=Vector3(point.x,-.39,point.y)
		rotation.y=float(data["heading"])
	captain=data["owner"]
	target=point
	expedition=bool(data.get("expedition",false))
	dock=String(data.get("dock",""))
	heading=float(data["heading"])
	moored=data["moored"]

func seat(index:int)->Vector3:
	return hull.to_global(SEATS[clampi(index,0,SEATS.size()-1)])

func _process(delta:float)->void:
	var previous:=position
	position.x=lerpf(position.x,target.x,1.0-exp(-12.0*delta))
	position.z=lerpf(position.z,target.y,1.0-exp(-12.0*delta))
	rotation.y=lerp_angle(rotation.y,heading,1.0-exp(-10.0*delta))
	var elapsed:=Time.get_ticks_msec()*.001
	var phase:=position.x*.18+position.z*.61+elapsed*1.31
	var offshore:=target.y>1125.0 or target.x>1740.0
	var level:=-.72 if expedition and offshore else -.39
	if expedition and target.x>1850 and target.y<-315:
		level=lerpf(level,-.48,1.0-smoothstep(12.0,48.0,target.distance_to(Vector2(1970,-382.8))))
	if dock=="vigilia" and moored:level=-.48
	position.y=level+sin(phase)*(.028 if moored else .09)
	hull.rotation.x=sin(phase+.6)*(.016 if moored else .04)
	hull.rotation.z=sin(elapsed*.86+position.x*.1)*(.018 if moored else .042)
	var speed:=Vector2(position.x-previous.x,position.z-previous.z).length()/maxf(delta,.001)
	strength=move_toward(strength,clampf(speed/4.5,0,1) if not moored else 0.0,delta*1.8)
	wake.visible=not low_fx and strength>.03
	if wake.visible:wake.material_override.set_shader_parameter("strength",strength)
