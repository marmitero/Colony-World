extends Node3D

const Facets = preload("res://world/visual/faceted_mesh.gd")
const FOSSIL := Color("#cb9f7e")
const REEF := Color("#b36b80")
const STILL := Color("#84776a")
const WOOD := Color("#69503b")
static var cached_meshes: Dictionary = {}
var form: String

func _init(kind: String) -> void:
	form = kind

func _ready() -> void:
	if not cached_meshes.has(form):
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		if form=="coral_lantern":
			lantern(surface)
		else:
			bed(surface,form=="coral_colony")
		cached_meshes[form]=Facets.finish(surface)
	Facets.add_model(self,cached_meshes[form])

static func bed(surface: SurfaceTool, living: bool) -> void:
	Facets.loft(surface,Vector3(-.13,.12,.02),Vector3(.46,.16,.39),STILL)
	Facets.loft(surface,Vector3(.28,.15,.03),Vector3(.37,.16,.32),STILL.darkened(.13))
	var tint := REEF if living else FOSSIL
	for i in range(4):
		var turn := i*TAU/4.0+.32
		var stem := Vector3(.26*cos(turn),.10,.30*sin(turn))
		var joint := stem+Vector3(.17*cos(turn),.28+.079*i,.10*sin(turn))
		var tip := joint+Vector3(.083*cos(turn),.23,.093*sin(turn))
		branch(surface,stem,joint,.128,.084,tint)
		branch(surface,joint,tip,.085,.041,tint.lightened(.09))
		var fork := joint+Vector3(.19*sin(turn),.17,-.17*cos(turn))
		branch(surface,joint,fork,.082,.039,tint.lightened(.20))
		if living:
			branch(surface,joint,joint+Vector3(.14*cos(turn-.51),.25,.135*sin(turn+.61)),.058,.025,tint.lightened(.25))
		else:
			Facets.loft(surface,Vector3(stem.x, .14, stem.z-.16),Vector3(.183,.085,.116),STILL.lightened(.1))

static func lantern(surface: SurfaceTool) -> void:
	Facets.loft(surface,Vector3(0,.14,0),Vector3(.54,.15,.42),STILL.darkened(.18))
	Facets.loft(surface,Vector3(0,.28,0),Vector3(.40,.11,.36),WOOD)
	var amber := Color("#e7b978")
	for i in range(6):
		var a := TAU*i/6.0
		var b := TAU*(i+1)/6.0
		var p := Vector3(.25*cos(a),.56,.25*sin(a))
		var q := Vector3(.25*cos(b),.56,.25*sin(b))
		var p_low := p+Vector3(0,-.27,0)
		var q_low := q+Vector3(0,-.27,0)
		Facets.face(surface,p_low,p,q,amber)
		Facets.face(surface,p_low,q,q_low,amber.darkened(.12))
		branch(surface,p_low,p,.026,.026,WOOD)
		branch(surface,p,Vector3(0,.81,0),.055,.028,FOSSIL)
		if i%2==0:
			var base := Vector3(.39*cos(a),.17,.37*sin(a))
			var stem := Vector3(.43*cos(a),.51,.41*sin(a))
			branch(surface,base,stem,.068,.038,FOSSIL)
			branch(surface,stem,stem+Vector3(.13*cos(a+.4),.14,.12*sin(a+.4)),.039,.023,FOSSIL.lightened(.12))

static func branch(surface: SurfaceTool, base: Vector3, top: Vector3, bottom: float, tip: float, color: Color) -> void:
	var direction:=(top-base).normalized()
	var side:=direction.cross(Vector3.FORWARD).normalized()
	var across:=direction.cross(side)
	for i in range(5):
		var a:=TAU*i/5
		var b:=TAU*(i+1)/5
		var u:=side*cos(a)+across*sin(a)
		var v:=side*cos(b)+across*sin(b)
		var shade:=color.darkened(.08*(i%3))
		Facets.face(surface,base+u*bottom,base+v*bottom,top+v*tip,shade)
		Facets.face(surface,base+u*bottom,top+v*tip,top+u*tip,shade)
		Facets.face(surface,top+u*tip,top+v*tip,top,shade.lightened(.16))
