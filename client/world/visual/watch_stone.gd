extends Node3D

const Facets = preload("res://world/visual/faceted_mesh.gd")
const SHALE := Color("#5f6567")
const SAND := Color("#af9d7c")
const INLAY := Color("#b6cbb4")
static var fragments: ArrayMesh
static var relief: ArrayMesh
var is_relief: bool

func _init(standing: bool) -> void:
	is_relief = standing

func _ready() -> void:
	if is_relief:
		if relief == null:
			var clay := SurfaceTool.new()
			clay.begin(Mesh.PRIMITIVE_TRIANGLES)
			Facets.loft(clay,Vector3(0,.13,0),Vector3(.71,.18,.48),SHALE)
			var outline := PackedVector2Array([
				Vector2(-.49,.17),Vector2(.49,.17),Vector2(.39,1.66),Vector2(.17,1.98),
				Vector2(-.25,1.95),Vector2(-.43,1.61)])
			tablet(clay,outline,0.23)
			relief = Facets.finish(clay)
		Facets.add_model(self,relief)
	else:
		if fragments == null:
			var clay := SurfaceTool.new()
			clay.begin(Mesh.PRIMITIVE_TRIANGLES)
			Facets.loft(clay,Vector3(-.27,.115,.1),Vector3(.41,.16,.31),SHALE)
			Facets.loft(clay,Vector3(.24,.11,.24),Vector3(.28,.13,.23),SHALE)
			var outline := PackedVector2Array([
				Vector2(-.32,.12),Vector2(.30,.12),Vector2(.43,.37),Vector2(.15,.57),Vector2(-.24,.54)])
			tablet(clay,outline,.16)
			fragments = Facets.finish(clay)
		Facets.add_model(self,fragments)

static func tablet(surface: SurfaceTool, points: PackedVector2Array, front: float) -> void:
	for i in range(points.size()):
		var a := points[i]
		var b := points[(i+1)%points.size()]
		Facets.face(surface,Vector3(a.x,a.y,front),Vector3(b.x,b.y,front),Vector3(b.x,b.y,-.26),SHALE)
		Facets.face(surface,Vector3(a.x,a.y,front),Vector3(b.x,b.y,-.26),Vector3(a.x,a.y,-.26),SHALE)
		if i>0 and i<points.size()-1:
			Facets.face(surface,Vector3(points[0].x,points[0].y,front),Vector3(a.x,a.y,front),Vector3(b.x,b.y,front),SAND)
			Facets.face(surface,Vector3(points[0].x,points[0].y,-.26),Vector3(b.x,b.y,-.26),Vector3(a.x,a.y,-.26),SHALE)
	var height := points[3].y
	for i in range(3):
		var y := .2 + (height-.31)*(i+1)/4.0
		var left := Vector3(-.18,y,front+.005)
		var right := Vector3(.18,y+.02,front+.005)
		var cut := Vector3(0,y+maxf(.046,height*.056),front+.005)
		Facets.face(surface,left,cut,right,INLAY)
		Facets.face(surface,right,cut,cut-Vector3(0,.035,0),INLAY)
