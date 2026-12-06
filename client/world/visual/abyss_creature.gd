extends Node3D

const Facets = preload("res://world/visual/faceted_mesh.gd")
const Ore = preload("res://world/visual/abyss_ore.gd")
const ASH := Color("#544b48")
const BRONZE := Color("#795849")
const CHAR := Color("#394047")
const EMBER := Color("#cf884d")
const IVORY := Color("#beb093")
static var hound: ArrayMesh
static var hound_leg: ArrayMesh
static var armor: ArrayMesh
static var gauntlet: ArrayMesh
static var greave: ArrayMesh
var sentinel: bool
var body: Node3D
var limbs: Array[Node3D] = []
var phase := 0.0
var elapsed := 0.0
var motion := "idle"

func _init(guardian:bool)->void:
	sentinel=guardian

func _ready()->void:
	body=Node3D.new()
	add_child(body)
	if sentinel:
		if armor==null:
			bake_sentinel()
		Facets.add_model(body,armor)
		for side in [-1.0,1.0]:
			add_limb(Vector3(side*.53,1.62,.03), side, gauntlet)
		for side in [-1.0,1.0]:
			add_limb(Vector3(side*.24,.81,.00), side, greave)
	else:
		if hound==null:
			bake_hound()
		Facets.add_model(body,hound)
		for row in [-1.0,1.0]:
			for side in [-1.0,1.0]:
				add_limb(Vector3(side*.29,-.14,row*.51), side, hound_leg)

func add_limb(origin:Vector3,side:float,asset:ArrayMesh)->void:
	var joint:=Node3D.new()
	body.add_child(joint)
	joint.position=origin
	Facets.add_model(joint,asset).scale.x=side
	limbs.append(joint)

func play_motion(action:String)->void:
	motion=action
	elapsed=0.0

func _process(delta:float)->void:
	elapsed+=delta
	var moving:=motion in ["patrol","chase","return"]
	phase+=delta*(9.6 if moving else 3.4)
	var strike:=sin(clampf(elapsed/.74,0,1)*PI) if motion=="attack" else 0.0
	var recoil:=sin(clampf(elapsed/.55,0,1)*PI) if motion=="hit" else 0.0
	var fall:=smoothstep(0,.76,elapsed) if motion=="dead" else 0.0
	var step:=sin(phase)*(.45 if moving else .034)
	if sentinel:
		body.position.y=lerpf(.04+.07*absf(step)+.10*strike,.21,fall)
		body.rotation=Vector3(.24*strike,.39*strike,.24*recoil+1.39*fall)
		limbs[0].rotation=Vector3(step-1.8*strike,0,-.24)
		limbs[1].rotation=Vector3(-step-.80*strike,0,.24)
		limbs[2].rotation.x=step
		limbs[3].rotation.x=-step
	else:
		body.position=Vector3(0,lerpf(.71+.10*absf(step)+.21*strike,.25,fall),.22*strike)
		body.rotation=Vector3(-.38*strike,.10*step,.28*recoil+1.38*fall)
		for i in range(limbs.size()):
			var gait:=step if i==0 or i==3 else -step
			limbs[i].rotation.x=lerpf(gait+(.78 if i>=2 else -.60)*strike,.52,fall)

static func bake_hound()->void:
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	Facets.loft(surface,Vector3(0,0,-.20),Vector3(.34,.30,.74),ASH)
	Facets.loft(surface,Vector3(0,.11,.34),Vector3(.39,.42,.54),CHAR)
	Facets.loft(surface,Vector3(0,.17,.69),Vector3(.267,.24,.29),ASH.lightened(.14))
	Facets.loft(surface,Vector3(0,.005,.89),Vector3(.227,.16,.35),CHAR)
	Facets.loft(surface,Vector3(0,-.11,.96),Vector3(.19,.09,.26),ASH)
	for side in [-1.0,1.0]:
		Facets.loft(surface,Vector3(side*.135,.225,.908),Vector3(.056,.039,.05),EMBER)
		Facets.loft(surface,Vector3(side*.19,.01,1.06),Vector3(.037,.115,.05),IVORY)
		Facets.loft(surface,Vector3(side*.18,.35,.66),Vector3(.084,.16,.13),BRONZE)
		Ore.chip(surface,Vector3(side*.20,.23,.15),Vector3(side*.28,.65,-.06),.101)
		Ore.chip(surface,Vector3(side*.15,.21,-.34),Vector3(side*.23,.49,-.71),.084)
	hound=Facets.finish(surface)
	surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	Facets.loft(surface,Vector3(.018,-.18,-.02),Vector3(.13,.25,.18),ASH)
	Facets.loft(surface,Vector3(.014,-.37,.10),Vector3(.097,.21,.17),CHAR)
	Facets.loft(surface,Vector3(.031,-.52,.18),Vector3(.112,.09,.18),ASH.lightened(.08))
	hound_leg=Facets.finish(surface)

static func bake_sentinel()->void:
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	Facets.loft(surface,Vector3(0,.94,0),Vector3(.37,.28,.23),CHAR)
	Facets.loft(surface,Vector3(0,1.38,.01),Vector3(.50,.48,.34),ASH)
	Facets.loft(surface,Vector3(0,1.51,.25),Vector3(.295,.29,.143),BRONZE)
	Facets.loft(surface,Vector3(0,1.56,.38),Vector3(.138,.15,.062),EMBER)
	Facets.loft(surface,Vector3(0,1.96,.03),Vector3(.24,.30,.25),CHAR)
	Facets.loft(surface,Vector3(0,1.94,.25),Vector3(.23,.15,.086),BRONZE)
	for side in [-1.0,1.0]:
		Facets.loft(surface,Vector3(side*.101,1.99,.33),Vector3(.045,.031,.029),EMBER)
		Ore.chip(surface,Vector3(side*.31,1.6,-.1),Vector3(side*.44,2.12,-.25),.14)
	armor=Facets.finish(surface)
	surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	Facets.loft(surface,Vector3(.025,-.13,0),Vector3(.22,.22,.24),BRONZE)
	Facets.loft(surface,Vector3(.049,-.43,.13),Vector3(.177,.26,.201),CHAR)
	Facets.loft(surface,Vector3(.03,-.72,.22),Vector3(.201,.19,.23),ASH)
	gauntlet=Facets.finish(surface)
	surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	Facets.loft(surface,Vector3(.005,-.22,0),Vector3(.17,.31,.16),CHAR)
	Facets.loft(surface,Vector3(.032,-.52,.07),Vector3(.146,.27,.16),BRONZE)
	Facets.loft(surface,Vector3(.04,-.74,.16),Vector3(.156,.11,.20),ASH)
	greave=Facets.finish(surface)
