extends Node3D

const Facets = preload("res://world/visual/faceted_mesh.gd")
const PULSE_RADIUS := 3.6
const STONE := Color("#484e5a")
const PLATE := Color("#727988")
const COPPER := Color("#9a7455")
const LIGHT := Color("#f5d888")

static var carapace: ArrayMesh
static var mantle: ArrayMesh
static var talon: ArrayMesh
var body := Node3D.new()
var wings: Array[Node3D] = []
var feet: Array[Node3D] = []
var ring: MeshInstance3D
var motion := "idle"
var elapsed := 0.0
var phase := 0.0

func _ready()->void:
	add_child(body)
	if carapace==null:
		bake_models()
	Facets.add_model(body,carapace)
	for side in [-1.0,1.0]:
		var wing:=Node3D.new()
		body.add_child(wing)
		wing.position=Vector3(side*.52,1.32,-.13)
		Facets.add_model(wing,mantle).scale.x=side
		wings.append(wing)
		var foot:=Node3D.new()
		body.add_child(foot)
		foot.position=Vector3(side*.27,.76,0)
		Facets.add_model(foot,talon).scale.x=side
		feet.append(foot)

func play_motion(action:String)->void:
	motion=action
	elapsed=0
	if action!="charge" and is_instance_valid(ring):
		ring.hide()

func show_charge(ground:Callable)->void:
	if not is_instance_valid(ring):
		ring=MeshInstance3D.new()
		ring.top_level=true
		ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var paint:=StandardMaterial3D.new()
		paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.cull_mode=BaseMaterial3D.CULL_DISABLED
		paint.albedo_color=Color("#eec368")
		ring.material_override=paint
		add_child(ring)
	var center:=global_position
	ring.global_position=center
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(40):
		var a:=TAU*i/40.0
		var b:=TAU*(i+.78)/40.0
		var quad: Array[Vector3]=[]
		for sample in [Vector2(a,PULSE_RADIUS-.19),Vector2(b,PULSE_RADIUS-.19),Vector2(b,PULSE_RADIUS),Vector2(a,PULSE_RADIUS)]:
			var p:Vector2=Vector2(cos(sample.x),sin(sample.x))*sample.y
			var y:=float(ground.call(Vector2(center.x,center.z)+p))+.055-center.y
			quad.append(Vector3(p.x,y,p.y))
		Facets.face(st,quad[0],quad[1],quad[2],LIGHT)
		Facets.face(st,quad[0],quad[2],quad[3],LIGHT)
	ring.mesh=st.commit()
	ring.show()

func _process(delta:float)->void:
	elapsed+=delta
	var moving:=motion in ["chase","return","patrol"]
	phase+=delta*(7.5 if moving else 2.4)
	var gait:=sin(phase)*(.51 if moving else .02)
	var opening:=smoothstep(0,.86,elapsed) if motion=="charge" else 0.0
	var thrust:=sin(PI*clampf(elapsed/.66,0,1)) if motion=="attack" else 0.0
	var recoil:=sin(PI*clampf(elapsed/.48,0,1)) if motion=="hit" else 0.0
	var fall:=smoothstep(0,.76,elapsed) if motion=="dead" else 0.0
	body.rotation=Vector3(.24*thrust-.10*opening,0,1.33*fall+.08*recoil)
	body.position.y=lerpf(.02+.07*absf(gait)+.16*opening,.20,fall)
	for i in range(2):
		var side:=-1.0 if i==0 else 1.0
		wings[i].rotation=Vector3(-.09+.29*thrust,side*(.24-.71*opening+.49*thrust),side*(-.37+.61*opening-.23*thrust))
		feet[i].rotation.x=side*gait

static func bake_models()->void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Facets.loft(st,Vector3(0,.82,-.03),Vector3(.38,.31,.29),STONE)
	Facets.loft(st,Vector3(0,1.24,.04),Vector3(.54,.45,.37),PLATE)
	Facets.loft(st,Vector3(0,1.33,.35),Vector3(.26,.27,.14),COPPER)
	Facets.loft(st,Vector3(0,1.36,.47),Vector3(.127,.16,.082),LIGHT)
	Facets.loft(st,Vector3(0,1.79,.07),Vector3(.27,.37,.23),STONE)
	Facets.loft(st,Vector3(0,1.77,.29),Vector3(.17,.13,.3),COPPER)
	for side in [-1.0,1.0]:
		Facets.loft(st,Vector3(side*.12,1.9,.276),Vector3(.056,.041,.036),LIGHT)
		Facets.face(st,Vector3(side*.16,2.08,.14),Vector3(side*.39,2.38,-.16),Vector3(side*.23,1.9,-.10),PLATE)
		Facets.face(st,Vector3(side*.13,2.07,-.15),Vector3(side*.39,2.38,-.16),Vector3(side*.23,1.9,-.10),STONE)
	carapace=Facets.finish(st)

	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var root:=Vector3(-.08,0,.03)
	var knuckle:=Vector3(.68,.40,-.19)
	for i in range(5):
		var x:=.62+i*.23
		var y:=.78-i*.20
		var a:=knuckle.lerp(Vector3(.18,-.49,.11),i*.16)
		var b:=root.lerp(Vector3(.52,-.68,.05),float(i)/5.0)
		var tip:=Vector3(x,y,-.42-i*.11)
		Facets.face(st,a,b,tip,PLATE.darkened(i*.038))
		Facets.face(st,a,tip,Vector3(b.x,b.y,b.z-.18),STONE)
		Facets.face(st,b,Vector3(b.x,b.y,b.z-.18),tip,COPPER if i<2 else STONE.lightened(.08))
	Facets.loft(st,Vector3(.24,.09,0),Vector3(.40,.24,.19),PLATE)
	mantle=Facets.finish(st)

	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Facets.loft(st,Vector3(.05,-.20,0),Vector3(.16,.27,.21),STONE)
	Facets.loft(st,Vector3(.05,-.49,.10),Vector3(.12,.26,.15),PLATE)
	for toe in [-.09,0.0,.09]:
		Facets.loft(st,Vector3(.05+toe,-.68,.23),Vector3(.047,.048,.21),COPPER)
	talon=Facets.finish(st)
