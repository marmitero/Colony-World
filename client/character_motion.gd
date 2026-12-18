extends RefCounted
# One shared set per imported library. Only Sidekick players use these actions.
static var libraries:Dictionary={}
const TOOLS={"axe":"Chop","pickaxe":"Mine"}
# Handle centre in metres in the imported item's local axes at the grip.
const GRIPS={"wood":Vector3.ZERO,"iron":Vector3.ZERO,
	"axe":Vector3(.084,.18,0),"pickaxe":Vector3(-.009,.21,0)}

static func fit(item:Node3D,kind:String)->void:
	var grip:Vector3=GRIPS[kind]
	var palm:=Vector3(.006,.002,.003)
	if kind=="axe":item.rotation.y=PI
	item.position=item.scale.x*palm-item.basis*grip

static func install(model:Node3D)->void:
	var ap:AnimationPlayer=model.find_children("*","AnimationPlayer",true,false)[0]
	var source:=ap.get_animation_library("")
	if not libraries.has(source):
		var lib:=AnimationLibrary.new()
		for name in source.get_animation_list():
			if name not in ["Attack","Attack2"]:
				lib.add_animation(name,source.get_animation(name))
		# Align maximum forward reach to the original 120 Hz samples.
		for name in ["Attack","Attack2","Chop","Mine"]:
			var original:=source.get_animation("Attack2" if name=="Attack2" else "Attack")
			lib.add_animation(name,make_action(original,name))
		libraries[source]=lib
	ap.remove_animation_library("")
	ap.add_animation_library("",libraries[source])

static func make_action(source:Animation,clip:String)->Animation:
	var work:=clip=="Chop" or clip=="Mine"
	var contact:=.54 if work else (53.0/120 if clip=="Attack2" else 56.0/120)
	var strike:=22.0/120 if clip=="Attack2" else .2
	var result:=Animation.new()
	result.length=.85 if work else .65
	for i in source.get_track_count():
		var path:=source.track_get_path(i)
		var bone:=String(path.get_subname(0)) if path.get_subname_count()>0 else ""
		var kind:=source.track_get_type(i)
		var track:=result.add_track(kind)
		result.track_set_path(track,path)
		# Tools recoil from the point of contact instead of following the
		# sword across the knees. Replay only the raised part on return.
		var stop:=strike
		var count:=source.track_get_key_count(i)
		for j in range(count*2 if work and count>2 else count):
			var k:=j if j<count else 2*count-1-j
			var t:=source.track_get_key_time(i,k)
			if work and count>2 and t>stop+.00001:continue
			var u:=t/strike if t<=strike else (t-strike)/(source.length-strike)
			var time:=u*contact if t<=strike else lerpf(contact,result.length,u)
			if work and count>2:
				time=lerpf(contact,result.length,1.-t/stop) if j>=count else contact*t/stop
			var value=source.track_get_key_value(i,k)
			if kind==Animation.TYPE_ROTATION_3D:
				var curl:=0.0
				if bone.ends_with("_02_r") and bone.get_slice("_",0) in ["index","middle","ring","pinky"]:
					curl=-.16 if clip=="Mine" else (-.10 if work else .045)
				if work and bone=="spine_02":
					curl=(.345 if clip=="Mine" else -.04)*smoothstep(.08,contact,time)*(1.-smoothstep(contact,result.length,time))
				if curl!=0.0:value=value*Quaternion(Vector3.RIGHT,curl)
			result.track_insert_key(track,time,value)
	return result
