extends Node3D

const Facets = preload("res://world/visual/faceted_mesh.gd")
const MATRIX := Color("#655148")
const GLASS := Color("#403c51")
static var deposit: ArrayMesh

func _ready() -> void:
	if deposit==null:
		var surface:=SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		Facets.loft(surface,Vector3(-.16,.14,0),Vector3(.43,.20,.38),MATRIX)
		Facets.loft(surface,Vector3(.27,.17,.02),Vector3(.37,.24,.34),MATRIX.lightened(.06))
		chip(surface,Vector3(.05,.19,-.03),Vector3(.21,.92,-.10),.22)
		chip(surface,Vector3(-.23,.16,.08),Vector3(-.44,.65,.14),.16)
		chip(surface,Vector3(.32,.17,.12),Vector3(.51,.57,.24),.12)
		chip(surface,Vector3(0,.15,.22),Vector3(-.01,.49,.39),.12)
		deposit=Facets.finish(surface)
	Facets.add_model(self,deposit)

static func chip(surface:SurfaceTool,base:Vector3,tip:Vector3,radius:float)->void:
	var mid:=base.lerp(tip,.51)
	for i in range(5):
		var a:=TAU*i/5.0
		var b:=TAU*(i+1)/5.0
		var p:=Vector3(cos(a),.12*sin(2.0*a),sin(a))*radius
		var q:=Vector3(cos(b),.12*sin(2.0*b),sin(b))*radius
		var shade:=GLASS.lerp(Color("#8d859f"),.15*(i%4))
		Facets.face(surface,base+p*.56,base+q*.56,mid+q,shade.darkened(.21))
		Facets.face(surface,base+p*.56,mid+q,mid+p,shade)
		Facets.face(surface,mid+p,mid+q,tip,shade.lightened(.19))
