extends RefCounted

# Generate local joint tracks once per imported library. Coordinates are metres
# in avatar space, +Z forward. The right hand leads, the left anchors the butt.
const STEP_COUNT:=162
const LENGTH:=1.35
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
		# Start raised, load the back leg, lead with the torso, then pull
		# free on a lower, narrower arc before returning to the first pose.
		var load_back:=smoothstep(0.,.21,t)
		# Accelerate the handle under torque, brake over the final 19–35 ms.
		# Keep the contact time and the entire extraction and lift unchanged.
		var u:=clampf((t-.265)/.20,0.,1.)
		var brake:=.93 if mine else .87
		var drive:=u*u/brake if u<brake else 1.-(1.-u)*(1.-u)/(1.-brake)
		# The diagonal arc travels farther per degree near the end.
		if not mine:drive+=.45*drive*(1.-drive)
		var body:=smoothstep(.215,.46,t)
		var extract:=smoothstep(.49,.65,t)
		var return_up:=smoothstep(.575,1.,t)
		var hit:=body-smoothstep(.505,.92,t)
		var tension:=load_back-body
		var recoil:=extract-return_up
		var lift:=1.-drive+return_up
		var effort:=load_back-drive
		var lean:=-.055-.06*tension+.795*hit if mine else .005-.055*tension+.285*hit
		var yaw:=-.16-.08*tension+.21*hit if mine else -.68-.28*tension+1.03*hit-.28*recoil
		var crouch:=.14-.11*tension+.82*hit if mine else .25-.11*tension+.44*hit
		var center:Vector3
		var pitch:float
		var sweep:float
		var arc:=4.*drive*(1.-drive)
		if mine:
			center=Vector3(-.075,1.54,.23).lerp(Vector3(0,.72,.61),drive-return_up)
			center+=Vector3(-.015,.075,-.05)*effort+Vector3(0,.02,-.07)*recoil
			center.z+=.105*arc+.08*sin(PI*return_up)
			pitch=1.75+.39*effort-2.23*(drive-return_up)+.14*recoil
			sweep=-.1
		else:
			center=Vector3(-.24,1.455,.205).lerp(Vector3(.095,.91,.44),drive-return_up)
			center+=Vector3(-.05,.085,-.07)*effort+Vector3(-.15,.035,-.095)*recoil
			center+=Vector3(-.165,-.018,.055)*arc
			pitch=1.43+.39*effort-1.49*(drive-return_up)-.15*arc+.16*recoil
			sweep=-.87-.36*effort+1.26*(drive-return_up)-.61*arc-.19*recoil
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
				local.basis=base.basis.inverse()*torso*Basis(UP,-side*.35)*Basis(Vector3.BACK,side*.32*lift)*rest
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
