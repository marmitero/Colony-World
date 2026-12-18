extends RefCounted

# Generate local joint tracks once per imported library. Coordinates are metres
# in avatar space, +Z forward. The right hand leads, the left anchors the butt.
const STEP_COUNT:=68
const LENGTH:=.85
const RIGHT:=Vector3.RIGHT
const UP:=Vector3.UP
const FRONT:=Vector3.BACK
const TILT:=.42
const BASE:=Vector3(.006,.002,.003)
const MIRROR:=Vector3(-1,1,1)
var rig:Skeleton3D
var scale:float
var poses:Dictionary={}
var tracks:Dictionary={}
var path:String
var result:Animation

func make(model:Node3D,library:AnimationLibrary,mine:bool)->Animation:
	rig=model.find_children("*","Skeleton3D",true,false)[0]
	scale=rig.scale.x
	if rig.get_parent() is Node3D:scale*=rig.get_parent().scale.x
	var idle:=library.get_animation("Idle")
	var strike:=library.get_animation("Attack")
	path=String(idle.track_get_path(0)).get_slice(":",0)
	var upright:=sample(idle,.05)
	var bent:=sample(strike,.05)
	result=Animation.new()
	result.length=LENGTH
	for frame in STEP_COUNT+1:
		var t:=float(frame)/STEP_COUNT
		var raise_tool:=smoothstep(0.,.42,t)
		var drive:=smoothstep(.40,.69,t)
		var recover:=smoothstep(.72,1.,t)
		var lift:=raise_tool-drive
		var hit:=drive-recover
		var lean:=.17-.26*lift+.57*hit if mine else .14-.07*lift+.15*hit
		var yaw:=-.10-.12*lift+.15*hit if mine else -.14-.79*lift+.49*hit
		var crouch:=.38-.35*lift+.58*hit if mine else .48+.14*lift+.21*hit
		var center:=Vector3(-.045,1.03,.29)
		var pitch:=.68
		var sweep:=-.1
		if mine:
			center+=Vector3(-.035,.49,-.065)*lift+Vector3(.045,-.31,.32)*hit
			pitch+=1.15*lift-1.16*hit
			# Keep the shaft outside the visor on both halves of the arc.
			center.z+=.115*sin(PI*(lift+hit))+.10*sin(PI*drive)
		else:
			center+=Vector3(-.295,.13,-.19)*lift+Vector3(.14,-.12,.15)*hit
			pitch+=.05*lift-.74*hit
			sweep+=-1.23*lift+.49*hit
			center.z+=.12*sin(PI*drive)
		var shaft:=Basis(UP,sweep)*Basis(RIGHT,-pitch)*FRONT
		var across:=Basis(UP,sweep)*RIGHT
		var torso:=Basis(UP,yaw)*Basis(RIGHT,lean)
		var time:=t*LENGTH
		# The original clips share a planted, staggered stance.
		for j in rig.get_bone_count():
			var name:=String(rig.get_bone_name(j))
			var parent:=rig.get_bone_parent(j)
			var local:Transform3D=upright[j].interpolate_with(bent[j],crouch)
			if name=="pelvis":
				# Compensation for the knee arc between planted UAL poses.
				local.origin+=poses[parent].basis.inverse()*UP*(.064*crouch*(1.-crouch)/scale)
			var base:Transform3D=poses[parent] if parent>=0 else Transform3D.IDENTITY
			var rest:=rig.get_bone_global_rest(j).basis
			if name.begins_with("spine_"):
				var weight:=float(name.right(1).to_int())/3.
				local.basis=base.basis.inverse()*Basis.IDENTITY.slerp(torso,weight)*rest
			elif name=="neck_01" or name=="Head":
				var follow:=.55 if name=="neck_01" else .2
				local.basis=base.basis.inverse()*Basis(UP,yaw*follow)*Basis(RIGHT,lean*follow+.1+.19*hit)*rest
			elif name.begins_with("clavicle_"):
				var side:=1. if name.ends_with("_l") else -1.
				local.basis=base.basis.inverse()*torso*Basis(UP,-side*.35)*Basis(Vector3.BACK,side*.32*lift if mine else 0.)*rest
			elif name.get_slice("_",0) in ["thumb","index","middle","ring","pinky"]:
				var source:=rig.find_bone(name.left(-1)+"r")
				if source>=0:
					var q:Quaternion=bent[source].basis.get_rotation_quaternion()
					if name.contains("_02_") and not name.begins_with("thumb"):
						q=q*Quaternion(RIGHT,-.19 if mine else -.10)
					if name.ends_with("_l"):q=Quaternion(q.x,-q.y,-q.z,q.w)
					local.basis=Basis(q)
			poses[j]=base*local
			if name.get_slice("_",0) in ["upperarm","lowerarm","hand"]:continue
			if frame==0 or name.get_slice("_",0) in ["pelvis","spine","neck","Head","clavicle","thigh","calf","foot","ball"]:
				key(name,time,local.basis)
				if name=="pelvis" or name=="root":position_key(name,time,local.origin)
		# Project the whole handle, never an individual hand, into reach.
		for _pass in 3:
			center=reachable("r",center,shaft,across)
			center=reachable("l",center-shaft*.20,shaft,-across)+shaft*.20
		arm("r",center,shaft,across,time)
		arm("l",center-shaft*.20,shaft,-across,time)
	return result

# Wrap diagonally across the palm rather than bending the wrist at a right angle.
func hold(side:String,shaft:Vector3,across:Vector3)->Basis:
	var tilt:=TILT if side=="r" else .16
	return Basis(across.cross(shaft),across,shaft)*Basis(RIGHT,tilt)

func reachable(side:String,point:Vector3,shaft:Vector3,across:Vector3)->Vector3:
	var upper:=rig.find_bone("upperarm_"+side)
	var a:=rig.get_bone_rest(rig.find_bone("lowerarm_"+side)).origin.length()
	var b:=rig.get_bone_rest(rig.find_bone("hand_"+side)).origin.length()
	var palm:=rig.get_bone_rest(rig.find_bone("Weapon.R")).origin*scale+Vector3(BASE.z,BASE.x,BASE.y)
	if side=="l":palm*=MIRROR
	var origin:Vector3=poses[upper].origin*scale+hold(side,shaft,across)*palm
	return origin+(point-origin).limit_length((a+b)*scale-.008)

func arm(side:String,point:Vector3,shaft:Vector3,across:Vector3,time:float)->void:
	var sign_x:=1. if side=="l" else -1.
	var upper:=rig.find_bone("upperarm_"+side)
	var lower:=rig.find_bone("lowerarm_"+side)
	var hand:=rig.find_bone("hand_"+side)
	var parent:Transform3D=poses[rig.get_bone_parent(upper)]
	var shoulder:Vector3=poses[upper].origin
	var wrist_basis:=hold(side,shaft,across)
	var palm:=rig.get_bone_rest(rig.find_bone("Weapon.R")).origin*scale+Vector3(BASE.z,BASE.x,BASE.y)
	if side=="l":palm*=MIRROR
	var wrist:=point/scale-wrist_basis*palm/scale
	var direction:=(wrist-shoulder).normalized()
	var a:=rig.get_bone_rest(lower).origin.length()
	var b:=rig.get_bone_rest(hand).origin.length()
	var dist:=minf(shoulder.distance_to(wrist),a+b-.0005)
	var along:=(a*a-b*b+dist*dist)/(2.*dist)
	var pole:=(Vector3(sign_x*.35,-.56,-.24)-across).slide(direction).normalized()
	var elbow:=shoulder+direction*along+pole*sqrt(maxf(0.,a*a-along*along))
	var y:=(elbow-shoulder).normalized()
	var fy:=(direction*dist+shoulder-elbow).normalized()
	var x:=y.cross(fy).normalized()
	var arm_basis:=Basis(x,y,x.cross(y))
	var lower_basis:=Basis(x,fy,x.cross(fy))
	key("upperarm_"+side,time,parent.basis.inverse()*arm_basis)
	key("lowerarm_"+side,time,arm_basis.inverse()*lower_basis)
	key("hand_"+side,time,lower_basis.inverse()*wrist_basis)

func sample(anim:Animation,time:float)->Array[Transform3D]:
	var out:Array[Transform3D]=[]
	for i in rig.get_bone_count():
		var tr:=rig.get_bone_rest(i)
		var node:=NodePath(path+":"+rig.get_bone_name(i))
		var r:=anim.find_track(node,Animation.TYPE_ROTATION_3D)
		var p:=anim.find_track(node,Animation.TYPE_POSITION_3D)
		if r>=0:tr.basis=Basis(anim.rotation_track_interpolate(r,time))
		if p>=0:tr.origin=anim.position_track_interpolate(p,time)
		out.append(tr)
	return out

func key(name:String,time:float,basis:Basis)->void:
	if not tracks.has(name):
		tracks[name]=result.add_track(Animation.TYPE_ROTATION_3D)
		result.track_set_path(tracks[name],NodePath(path+":"+name))
	result.rotation_track_insert_key(tracks[name],time,basis.orthonormalized().get_rotation_quaternion())

func position_key(name:String,time:float,point:Vector3)->void:
	var id:=name+"_position"
	if not tracks.has(id):
		tracks[id]=result.add_track(Animation.TYPE_POSITION_3D)
		result.track_set_path(tracks[id],NodePath(path+":"+name))
	result.position_track_insert_key(tracks[id],time,point)
