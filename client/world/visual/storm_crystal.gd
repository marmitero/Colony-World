extends Node3D

const Facets = preload("res://world/visual/faceted_mesh.gd")
const BASALT := Color("#505359")
const QUARTZ := Color("#9ca4cf")
static var deposit: ArrayMesh

func _ready() -> void:
	if deposit == null:
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		Facets.loft(surface,Vector3(-.19,.15,0),Vector3(.44,.22,.48),BASALT)
		Facets.loft(surface,Vector3(.29,.17,.04),Vector3(.32,.25,.33),BASALT.lightened(.10))
		prism(surface,Vector3(-.26,.14,-.11),Vector3(-.43,.85,-.13),.17)
		prism(surface,Vector3(.08,.22,0),Vector3(.18,1.03,.01),.21)
		prism(surface,Vector3(.34,.19,.15),Vector3(.47,.69,.19),.13)
		prism(surface,Vector3(.01,.14,.19),Vector3(-.07,.52,.36),.11)
		deposit=Facets.finish(surface)
	Facets.add_model(self,deposit)

static func prism(surface:SurfaceTool, base:Vector3, tip:Vector3, radius:float) -> void:
	var rim:=base.lerp(tip,.71)
	for i in range(6):
		var a:=TAU*i/6.0
		var b:=TAU*(i+1)/6.0
		var p:=Vector3(cos(a),0,sin(a))*radius
		var q:=Vector3(cos(b),0,sin(b))*radius
		var stone:=QUARTZ.lerp(Color("#dad9e3"),.16*(i%4))
		Facets.face(surface,base+p*.84,base+q*.84,rim+q,stone.darkened(.17))
		Facets.face(surface,base+p*.84,rim+q,rim+p,stone)
		Facets.face(surface,rim+p,rim+q,tip,stone.lightened(.21))
