extends Node3D

const Facets = preload("res://world/visual/faceted_mesh.gd")
const Coral = preload("res://world/visual/tide_coral.gd")
const SHELL := Color("#a35f42")
const CLAW := Color("#b77357")
const GLASS := Color("#79c6c2")
const WATER := Color("#50848e")
const SALT := Color("#d7e1cc")
static var crab_body: ArrayMesh
static var crab_claw: ArrayMesh
static var crab_leg: ArrayMesh
static var brine_body: ArrayMesh
static var brine_fin: ArrayMesh
static var brine_train: ArrayMesh
var elemental: bool
var pivot: Node3D
var limbs: Array[Node3D] = []
var train: Node3D
var motion := "idle"
var age := 0.0
var phase := 0.0

func _init(brine: bool) -> void:
	elemental=brine

func _ready() -> void:
	pivot=Node3D.new()
	add_child(pivot)
	if elemental:
		if brine_body==null:
			make_elemental()
		Facets.add_model(pivot,brine_body)
		for side in [-1.0,1.0]:
			arm(Vector3(side*.35,.1,.03),side,brine_fin)
		train=Node3D.new()
		pivot.add_child(train)
		Facets.add_model(train,brine_train).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		if crab_body==null:
			make_crab()
		Facets.add_model(pivot,crab_body)
		for side in [-1.0,1.0]:
			arm(Vector3(side*.54,.02,.30),side,crab_claw)
		for row in range(3):
			for side in [-1.0,1.0]:
				arm(Vector3(side*.51,-.12,.17-row*.27),side,crab_leg)

func arm(at: Vector3, side: float, asset: ArrayMesh) -> void:
	var joint:=Node3D.new()
	pivot.add_child(joint)
	joint.position=at
	var model:=Facets.add_model(joint,asset)
	model.scale.x=side
	limbs.append(joint)

func play_motion(action: String) -> void:
	motion=action
	age=0.0

func _process(delta: float) -> void:
	age+=delta
	var moving:=motion in ["patrol","chase","return"]
	phase+=delta*(10.0 if moving else 3.4)
	var attack:=sin(clampf(age/.72,0,1)*PI) if motion=="attack" else 0.0
	var hurt:=sin(clampf(age/.52,0,1)*PI) if motion=="hit" else 0.0
	var fall:=smoothstep(0,.67,age) if motion=="dead" else 0.0
	if elemental:
		pivot.position=Vector3(.12*sin(phase*.42),lerpf(.88+.10*cos(phase*.53)-attack*.23,.23,fall),attack*.25)
		pivot.rotation=Vector3(.30*attack,.16*sin(phase*.42),.30*hurt+.93*fall)
		pivot.scale=Vector3.ONE.lerp(Vector3(1.24,.21,1.24),fall)
		limbs[0].rotation=Vector3(-1.22*attack,0,-.36*sin(phase))
		limbs[1].rotation=Vector3(-1.22*attack,0,.36*sin(phase))
		train.rotation.y=-phase*.3
	else:
		var step:=sin(phase)*(.42 if moving else .05)
		pivot.position.y=lerpf(.53+absf(step)*.12,.26,fall)
		pivot.rotation=Vector3(-.14*attack,.09*step,1.62*fall+.17*hurt)
		limbs[0].rotation.y=attack*.58+.11*sin(phase)
		limbs[1].rotation.y=-attack*.58-.11*sin(phase)
		limbs[0].rotation.x=-attack*.48
		limbs[1].rotation.x=-attack*.48
		for i in range(2,limbs.size()):
			limbs[i].rotation.y=step*(1.0 if i%3==0 else -1.0)
			limbs[i].rotation.z=step*.24*(1.0 if i%2==0 else -1.0)

static func make_crab() -> void:
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	Facets.loft(surface,Vector3(0,.04,-.04),Vector3(.67,.36,.60),SHELL)
	Facets.loft(surface,Vector3(0,-.14,.12),Vector3(.57,.19,.51),SALT.darkened(.08))
	for i in range(5):
		var x:=(i-2)*.225
		Facets.loft(surface,Vector3(x,.20,-.17),Vector3(.14,.18,.33),SHELL.lightened(.11))
	for side in [-1.0,1.0]:
		Coral.branch(surface,Vector3(side*.36,.1,.36),Vector3(side*.42,.23,.47),.052,.042,SHELL)
		Facets.loft(surface,Vector3(side*.42,.24,.51),Vector3(.079,.073,.076),Color("#36373b"))
	crab_body=Facets.finish(surface)
	surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	Coral.branch(surface,Vector3.ZERO,Vector3(.29,.08,.37),.111,.12,SHELL)
	Facets.loft(surface,Vector3(.31,.095,.45),Vector3(.215,.16,.29),CLAW)
	Facets.loft(surface,Vector3(.19,.104,.71),Vector3(.094,.10,.27),CLAW.lightened(.14))
	Facets.loft(surface,Vector3(.44,.135,.68),Vector3(.105,.11,.24),CLAW)
	crab_claw=Facets.finish(surface)
	surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	Coral.branch(surface,Vector3.ZERO,Vector3(.31,.12,-.09),.072,.070,SHELL)
	Coral.branch(surface,Vector3(.31,.12,-.09),Vector3(.47,-.34,-.21),.068,.037,CLAW)
	crab_leg=Facets.finish(surface)

static func make_elemental() -> void:
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	Facets.loft(surface,Vector3(0,.25,0),Vector3(.43,.49,.31),WATER)
	Facets.loft(surface,Vector3(0,.59,.09),Vector3(.34,.31,.30),GLASS)
	Facets.loft(surface,Vector3(0,.53,.343),Vector3(.19,.12,.066),WATER.darkened(.27))
	Facets.loft(surface,Vector3(0,.23,.288),Vector3(.17,.24,.12),SALT)
	for side in [-1.0,1.0]:
		Facets.loft(surface,Vector3(side*.105,.56,.388),Vector3(.048,.044,.043),SALT)
		Coral.branch(surface,Vector3(side*.14,.67,.04),Vector3(side*.29,.94,-.12),.107,.029,SALT)
	brine_body=Facets.finish(surface)
	surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	Facets.loft(surface,Vector3(.219,.09,.025),Vector3(.31,.18,.24),WATER)
	Coral.branch(surface,Vector3(.33,.12,.12),Vector3(.52,.33,.42),.135,.084,GLASS)
	Facets.loft(surface,Vector3(.52,.30,.43),Vector3(.15,.19,.24),GLASS.lightened(.09))
	brine_fin=Facets.finish(surface)
	surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(9):
		var a:=TAU*i/9.0
		var b:=TAU*(i+1)/9.0
		var top:=Vector3(.36*cos(a),.15,.34*sin(a))
		var next:=Vector3(.36*cos(b),.15,.34*sin(b))
		var tail:=Vector3(.22*cos(a+.91),-.72+.078*sin(i*3.4),.22*sin(a+.91)-.20)
		Facets.face(surface,top,next,tail,GLASS.darkened(.12*(i%3)))
		Facets.face(surface,top,tail,Vector3(.22*cos(a-.39),-.39,.35*sin(a-.39)-.19),GLASS)
	brine_train=Facets.finish(surface)
	var veil:=brine_train.surface_get_material(0) as StandardMaterial3D
	veil.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	veil.albedo_color=Color(1,1,1,.79)
