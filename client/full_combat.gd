extends RefCounted
# Local conversion only. Each compressed stream is independent of the others.
const FILE="res://cw_combat.bin"
const LIVE={
	"Walk":"Throwing_M_Walk01_Forward","Run":"Melee_M_Run01_Forward",
	"Idle":"Melee_M_Idle01","Death":"Melee_M_Death01",
	"Attack":"Melee_M_Attack1H01_R","Attack2":"Melee_M_Attack1H01_L",
	"Idle_Attacking":"Melee_M_CombatIdle1H01","RecieveHit":"Melee_M_CombatDamage01",
	"ThrowBall":"Throwing_M_ThrowBall01_R","ThrowSpear":"Throwing_M_ThrowSpear01_R",
	"ThrowWeapon":"Throwing_M_ThrowWeapon01_R","ThrowBoomerang":"Throwing_M_ThrowBoomerang01_R"
}
static var clips:Dictionary={}
static var bones:Array=[]
static var offset:=0
static var checked:=false

static func available()->bool:
	if not checked:
		checked=true
		if not FileAccess.file_exists(FILE):return false
		var file:=FileAccess.open(FILE,FileAccess.READ)
		if file==null or file.get_buffer(4).get_string_from_ascii()!="CWK1":return false
		var size:=file.get_32()
		if size>65536:return false
		var info=JSON.parse_string(file.get_buffer(size).get_string_from_utf8())
		if not info is Dictionary or info.get("clips",{}).size()!=197:return false
		offset=file.get_position()
		for row in info.clips.values():
			if row[0]+row[1]+offset>file.get_length():return false
		clips=info.clips
		bones=info.bones
	return not clips.is_empty()

static func vec(data:PackedByteArray,pos:int)->Vector3:
	return Vector3(data.decode_float(pos),data.decode_float(pos+4),data.decode_float(pos+8))

# Use the pilot's actual boot hull. Cache extreme vertices of each boot once.
static var hulls:Dictionary={}
static func boots(model:Node3D,sk:Skeleton3D)->Array:
	var mi:MeshInstance3D=model.find_children("*","MeshInstance3D",true,false)[0]
	if hulls.has(mi.mesh):return hulls[mi.mesh]
	var arrays:=mi.mesh.surface_get_arrays(0)
	var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var joints:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
	var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
	var selected:Dictionary={}
	var groups:Dictionary={}
	for i in points.size():
		if points[i].y>.18:continue
		var main:=i*4
		for k in range(1,4):
			if weights[i*4+k]>weights[main]:main=i*4+k
		var bucket:int=joints[main]
		if not groups.has(bucket):groups[bucket]=[]
		groups[bucket].append(i)
	for group in groups.values():
		for x in range(-1,2):
			for y in range(-1,2):
				for z in range(-1,2):
					var axis:=Vector3(x,y,z)
					var far:=-INF
					var chosen:=0
					for i in group:
						var score:=points[i].dot(axis)
						if score>far:
							far=score
							chosen=i
					selected[chosen]=true
	var hull:Array=[]
	for i in selected:
		var vertex:Array=[]
		for k in 4:
			var ix:int=i*4+k
			if weights[ix]<=0:continue
			var bind:=joints[ix]
			vertex.append([sk.find_bone(mi.skin.get_bind_name(bind)),mi.skin.get_bind_pose(bind)*points[i],weights[ix]])
		hull.append(vertex)
	hulls[mi.mesh]=hull
	return hull

static func convert(model:Node3D,id:String,action:="")->Animation:
	if not available() or not clips.has(id):return null
	var meta:Array=clips[id]
	var file:=FileAccess.open(FILE,FileAccess.READ)
	file.seek(offset+int(meta[0]))
	var data:=file.get_buffer(int(meta[1])).decompress(int(meta[2]),FileAccess.COMPRESSION_DEFLATE)
	var steps:=int(meta[4])
	if data.size()!=(steps+1)*(24+8*bones.size()):return null
	var sk:Skeleton3D=model.find_children("*","Skeleton3D",true,false)[0]
	var ap:AnimationPlayer=model.find_children("*","AnimationPlayer",true,false)[0]
	var path:=str(ap.get_node(ap.root_node).get_path_to(sk))+":"
	var anim:=Animation.new()
	var strike:=action in ["Attack","Attack2"]
	var mirror:=action=="Attack2"
	anim.length=.65 if strike else .35 if action=="RecieveHit" else float(meta[3])
	var ids:Array[int]=[]
	var rests:Array[Basis]=[]
	var transforms:Array[Transform3D]=[]
	var parents:Array[int]=[]
	var tracks:Array[int]=[]
	var basis:Array[Basis]=[]
	for i in sk.get_bone_count():
		basis.append(Basis.IDENTITY)
		transforms.append(Transform3D.IDENTITY)
	for name in bones:
		var target:String=name
		if mirror and name.right(2) in ["_l","_r"]:
			target=name.left(-1)+("l" if name.ends_with("_r") else "r")
		var j:=sk.find_bone(target)
		if j<0:return null
		ids.append(j)
		rests.append(sk.get_bone_global_rest(j).basis.orthonormalized())
		var track:=anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(track,NodePath(path+target))
		tracks.append(track)
	for j in sk.get_bone_count():parents.append(sk.get_bone_parent(j))
	for name in ["root","pelvis"]:
		anim.track_set_path(anim.add_track(Animation.TYPE_POSITION_3D),NodePath(path+name))
	# Unmatched spine segment inherits its parent's motion, not the last work pose.
	for name in ["spine_03","Weapon.R"]:
		var rest:=sk.get_bone_rest(sk.find_bone(name))
		var track:=anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(track,NodePath(path+name))
		anim.rotation_track_insert_key(track,0,rest.basis.get_rotation_quaternion())
		if name=="Weapon.R":
			track=anim.add_track(Animation.TYPE_POSITION_3D)
			anim.track_set_path(track,NodePath(path+name))
			anim.position_track_insert_key(track,0,rest.origin)
	var hull:=boots(model,sk)
	var cursor:=0
	var peak:=0
	var best:=-INF
	var floor_min:=INF
	var floors:Array[float]=[]
	var origins:Array[Vector3]=[]
	var root_motion:=id.ends_with("_RM") and action==""
	var scale:=sk.scale.x
	if sk.get_parent() is Node3D:scale*=sk.get_parent().scale.x
	for frame in steps+1:
		var root:=vec(data,cursor)/scale if root_motion else Vector3.ZERO
		var hip:=vec(data,cursor+12)
		if mirror:hip.x=-hip.x
		cursor+=24
		for i in ids.size():
			var q:=Quaternion(data.decode_s16(cursor),data.decode_s16(cursor+2),data.decode_s16(cursor+4),data.decode_s16(cursor+6)).normalized()
			cursor+=8
			if mirror:q=Quaternion(q.x,-q.y,-q.z,q.w)
			basis[ids[i]]=Basis(q)
		var t:=anim.length*frame/steps
		var floor_y:=INF
		for j in parents.size():
			var local:=sk.get_bone_rest(j)
			var parent:=parents[j]
			var base:=transforms[parent] if parent>=0 else Transform3D.IDENTITY
			var idx:=ids.find(j)
			if idx>=0:
				local.basis=base.basis.inverse()*basis[j]*rests[idx]
				anim.rotation_track_insert_key(tracks[idx],t,local.basis.orthonormalized().get_rotation_quaternion())
			if j==ids[1]:local.origin=base.basis.inverse()*hip
			transforms[j]=base*local
		for vertex in hull:
			var y:=0.
			for influence in vertex:
				var pt:Vector3=transforms[influence[0]]*influence[1]
				y+=pt.y*float(influence[2])
			floor_y=minf(floor_y,y)
		var socket:=transforms[sk.find_bone("Weapon.R")]
		var reach:=socket.origin.z*scale+socket.basis.y.z*.68
		if reach>best:
			best=reach
			peak=frame
		floors.append(floor_y)
		floor_min=minf(floor_min,floor_y)
		origins.append(hip)
		anim.position_track_insert_key(bones.size(),t,root)
	for frame in steps+1:
		var pos:=origins[frame]
		var airborne:=id.contains("Run01") or id.contains("Death")
		pos.y+=(.010 if id.contains("ThrowSpear") else .0028 if id.contains("Walk01") else .004)-(floor_min if airborne else floors[frame])
		anim.position_track_insert_key(bones.size()+1,anim.length*frame/steps,sk.get_bone_rest(ids[0]).basis.inverse()*pos)
	if strike and peak>0 and peak<steps:
		# Retime keys without dropping any samples. Keep the attack event contract.
		var hit:=(53. if mirror else 56.)/120.
		for track in anim.get_track_count():
			if anim.track_get_key_count(track)!=steps+1:continue
			var reverse:=hit>anim.length*peak/steps
			for k in steps-1:
				var i:=steps-1-k if reverse else k+1
				var time:=hit*i/peak if i<=peak else hit+(anim.length-hit)*(i-peak)/(steps-peak)
				anim.track_set_key_time(track,i,time)
	return anim
