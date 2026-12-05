extends Node3D

const Facets = preload("res://world/visual/faceted_mesh.gd")
static var relic: ArrayMesh

func _ready() -> void:
	if relic == null:
		var surface:=SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rows:=[Vector2(1.08,.13),Vector2(.91,.22),Vector2(.76,.49),
			Vector2(.62,1.01),Vector2(.47,1.26),Vector2(.24,1.34)]
		for i in range(17):
			var a:=TAU*(i+2)/20
			var b:=TAU*(i+3)/20
			for j in range(rows.size()-1):
				var p:Vector2=rows[j]
				var q:Vector2=rows[j+1]
				var color:=Color("#997340").lerp(Color("#5c765f"),.5+.45*sin(i*1.6+j*.71))
				if j==0:
					color=color.lightened(.13)
				var v:=bell_point(p,a)
				var w:=bell_point(p,b)
				var u:=bell_point(q,a)
				var t:=bell_point(q,b)
				Facets.face(surface,v,w,t,color)
				Facets.face(surface,v,t,u,color)
		Facets.loft(surface,Vector3(0,1.37,-.24),Vector3(.24,.14,.19),Color("#7b633f"))
		for side in [-1.0,1.0]:
			Facets.loft(surface,Vector3(side*.63,.10,0),Vector3(.24,.15,1.21),Color("#785439"))
		relic=Facets.finish(surface)
	Facets.add_model(self,relic)

static func bell_point(row:Vector2,angle:float)->Vector3:
	var offset:=.05*sin(angle*3.0)
	return Vector3(row.x*cos(angle),row.y+offset,row.x*sin(angle)-row.y*.17)
