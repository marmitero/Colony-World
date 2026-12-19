extends RefCounted
# One shared set per imported library. Only Sidekick players use these actions.
static var libraries:Dictionary={}
const Work=preload("res://work_motion.gd")
const TOOLS={"axe":"Chop","pickaxe":"Mine"}
# Handle centre in metres in the imported item's local axes at the grip.
const GRIPS={"wood":Vector3.ZERO,"iron":Vector3.ZERO,
	"axe":Vector3(.079,.225,0),"pickaxe":Vector3(-.0085,.31,0)}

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
	var mi:MeshInstance3D=model.find_children("*","MeshInstance3D",true,false)[0]
	detail_mesh(mi)
	if not libraries.has(source):
		var lib:=AnimationLibrary.new()
		for name in source.get_animation_list():
			if name not in ["Attack","Attack2"]:
				lib.add_animation(name,source.get_animation(name))
		for name in ["Chop","Mine"]:
			lib.add_animation(name,Work.new().make(model,source,name=="Mine"))
			if mi.mesh in detail_meshes.values():follow_through(lib.get_animation(name),ap.get_node(ap.root_node).get_path_to(mi),name)
		for clip in Work.JOBS:
			lib.add_animation(clip,Work.new().job(model,source,clip))
		# Align sword reach to the original 120 Hz samples.
		for name in ["Attack","Attack2"]:
			var original:=source.get_animation("Attack2" if name=="Attack2" else "Attack")
			lib.add_animation(name,make_action(original,name))
		if mi.mesh in detail_meshes.values():
			# Interruption can happen at any weight. Every exit clip blends back to zero.
			var node:=ap.get_node(ap.root_node).get_path_to(mi)
			for name in lib.get_animation_list():
				if name in Work.CONTACT:continue
				var anim:=lib.get_animation(name).duplicate() as Animation
				for detail in DETAILS:
					var index:=anim.add_track(Animation.TYPE_BLEND_SHAPE)
					anim.track_set_path(index,NodePath(str(node)+":"+detail))
					anim.blend_shape_track_insert_key(index,0.,0.)
				lib.remove_animation(name)
				lib.add_animation(name,anim)
		# A cancelled slide must never displace the sword or next tool.
		var rig:Skeleton3D=model.find_children("*","Skeleton3D",true,false)[0]
		var socket:=NodePath(str(ap.get_node(ap.root_node).get_path_to(rig))+":Weapon.R")
		var rest:=rig.get_bone_rest(rig.find_bone("Weapon.R")).origin
		for name in lib.get_animation_list():
			var anim:=lib.get_animation(name)
			if anim.find_track(socket,Animation.TYPE_POSITION_3D)>=0:continue
			if source.has_animation(name) and source.get_animation(name)==anim:
				anim=anim.duplicate()
				lib.remove_animation(name)
				lib.add_animation(name,anim)
			var index:=anim.add_track(Animation.TYPE_POSITION_3D)
			anim.track_set_path(index,socket)
			anim.position_track_insert_key(index,0.,rest)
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

# CS01 exports one skinned surface with no accessory bones. Share a relative
# morph mesh and keep its weights per instance. Never edit the imported GLB.
static var detail_meshes:Dictionary={}
const DETAILS=["Plume","Hem","Pauldron"]

static func detail_mesh(mi:MeshInstance3D)->void:
	var original:=mi.mesh as ArrayMesh
	if original==null or original.get_surface_count()!=1 or original.get_blend_shape_count()!=0:return
	if not detail_meshes.has(original):
		var mesh:=ArrayMesh.new()
		mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_RELATIVE
		var data:=original.surface_get_arrays(0)
		var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
		var shapes:Array[Array]=[]
		for name in DETAILS:
			mesh.add_blend_shape(name)
			var shape:=[]
			shape.resize(Mesh.ARRAY_MAX)
			var delta:=PackedVector3Array()
			for p in points:
				var side:=absf(p.x)
				var offset:=Vector3.ZERO
				match name:
					"Plume":
						var w:=smoothstep(1.48,1.66,p.y)*smoothstep(.095,.23,-p.z)
						offset=Vector3(.024,.008,.058)*w
					"Hem":
						var w:=smoothstep(.46,.56,p.y)*(1.-smoothstep(.57,.79,p.y))
						w*=smoothstep(.083,.15,absf(p.z))*(1.-smoothstep(.16,.24,side))
						offset=Vector3(.012,.006,.024)*w
					"Pauldron":
						var w:=smoothstep(1.22,1.32,p.y)*smoothstep(.13,.21,side)*(1.-smoothstep(.28,.34,side))
						offset=Vector3(0,-.012,.009)*w
				delta.append(offset)
			shape[Mesh.ARRAY_VERTEX]=delta
			for slot in [Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT]:
				if data[slot]!=null:
					var zero=data[slot].duplicate()
					zero.fill(Vector3.ZERO if slot==Mesh.ARRAY_NORMAL else 0.)
					shape[slot]=zero
			shapes.append(shape)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,shapes,{},original.surface_get_format(0) & ~Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		mesh.surface_set_material(0,original.surface_get_material(0))
		detail_meshes[original]=mesh
	mi.mesh=detail_meshes[original]

static func follow_through(anim:Animation,node:NodePath,clip:String)->void:
	var hit:float=Work.CONTACT[clip]
	for i in DETAILS.size():
		var track:=anim.add_track(Animation.TYPE_BLEND_SHAPE)
		anim.track_set_path(track,NodePath(str(node)+":"+DETAILS[i]))
		var lag:float=[1.5,2.2,.65][i]
		for sample in [[0.,0.],[hit-12.,0.],[hit-8.,-.22],[hit-5.,0.],[hit-1.,-.5],[hit+lag,1.],[hit+lag+3.,-.36],[hit+lag+6.,.14],[hit+11.,0.],[anim.length*30.,0.]]:
			anim.blend_shape_track_insert_key(track,sample[0]/30.,sample[1])
