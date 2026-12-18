extends RefCounted
# One shared set per imported library. Only Sidekick players use these actions.
static var libraries:Dictionary={}
const Work=preload("res://work_motion.gd")
const TOOLS={"axe":"Chop","pickaxe":"Mine"}
# Handle centre in metres in the imported item's local axes at the grip.
const GRIPS={"wood":Vector3.ZERO,"iron":Vector3.ZERO,
	"axe":Vector3(.0765,.31,0),"pickaxe":Vector3(-.0085,.31,0)}

static func fit(item:Node3D,kind:String)->void:
	var grip:Vector3=GRIPS[kind]
	var palm:=Work.BASE
	if kind=="axe":item.rotation.y=PI
	if kind=="pickaxe":item.rotation.y=-PI/2
	if kind in TOOLS:item.basis=Basis(Vector3.BACK,-Work.TILT)*item.basis
	item.position=item.scale.x*palm-item.basis*grip

static func install(model:Node3D)->void:
	var ap:AnimationPlayer=model.find_children("*","AnimationPlayer",true,false)[0]
	var source:=ap.get_animation_library("")
	if not libraries.has(source):
		var lib:=AnimationLibrary.new()
		for name in source.get_animation_list():
			if name not in ["Attack","Attack2"]:
				lib.add_animation(name,source.get_animation(name))
		for name in ["Chop","Mine"]:
			lib.add_animation(name,Work.new().make(model,source,name=="Mine"))
		# Align sword reach to the original 120 Hz samples.
		for name in ["Attack","Attack2"]:
			var original:=source.get_animation("Attack2" if name=="Attack2" else "Attack")
			lib.add_animation(name,make_action(original,name))
		libraries[source]=lib
	ap.remove_animation_library("")
	ap.add_animation_library("",libraries[source])

static func make_action(source:Animation,clip:String)->Animation:
	var contact:=(53.0/120 if clip=="Attack2" else 56.0/120)
	var strike:=22.0/120 if clip=="Attack2" else .2
	var result:=Animation.new()
	result.length=.65
	for i in source.get_track_count():
		var path:=source.track_get_path(i)
		var bone:=String(path.get_subname(0)) if path.get_subname_count()>0 else ""
		var kind:=source.track_get_type(i)
		var track:=result.add_track(kind)
		result.track_set_path(track,path)
		for k in source.track_get_key_count(i):
			var t:=source.track_get_key_time(i,k)
			var u:=t/strike if t<=strike else (t-strike)/(source.length-strike)
			var time:=u*contact if t<=strike else lerpf(contact,result.length,u)
			var value=source.track_get_key_value(i,k)
			if kind==Animation.TYPE_ROTATION_3D and bone.ends_with("_02_r") and bone.get_slice("_",0) in ["index","middle","ring","pinky"]:
				value=value*Quaternion(Vector3.RIGHT,.045)
			result.track_insert_key(track,time,value)
	return result
