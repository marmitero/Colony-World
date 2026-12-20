extends RefCounted

# Generate local joint tracks once per imported library. Coordinates are metres
# in avatar space, +Z forward. The right hand leads, the left anchors the butt.
const PROFILES=preload("res://craft_curves.gd").CURVES
const JOBS={"Gather":1.,"Forage":1.15,"Harvest":1.25,"Haul":1.6,"Plant":47./30.,"Hammer":1.12,"Split":1.45,"Sow":1.18}
const CONTACT={"Chop":26,"Mine":31}
const FRAMES={"Chop":42,"Mine":48}
const TARGET={"Chop":Vector3(0,1.,1.33),"Mine":Vector3(0,.45,.9)}
const RIGHT:=Vector3.RIGHT
const UP:=Vector3.UP
const FRONT:=Vector3.BACK
const TILT:=.42
const BASE:=Vector3(.006,.002,.003)
const MIRROR:=Vector3(-1,1,1)
var chopping:=false
var elbow_lift:=0.
var rig:Skeleton3D
var scale:float
var poses:Dictionary={}
var tracks:Dictionary={}
var path:String
var result:Animation

var upright:Array[Transform3D]
var bent:Array[Transform3D]
var free_hands:=false

func setup(model:Node3D,library:AnimationLibrary)->void:
	rig=model.find_children("*","Skeleton3D",true,false)[0]
	scale=rig.scale.x
	if rig.get_parent() is Node3D:scale*=rig.get_parent().scale.x
	var idle:=library.get_animation("Idle")
	var strike:=library.get_animation("Attack")
	path=String(idle.track_get_path(0)).get_slice(":",0)
	upright=sample(idle,.05)
	bent=sample(strike,.05)
	result=Animation.new()

# Cubic interpolation of normalized right/left effort and trunk travel.
func profile(clip:String,t:float)->Vector3:
	var x:=clampf(t,0.,1.)*16.
	var i:=mini(int(x),15)
	var out:=Vector3.ZERO
	for axis in 3:
		var c:Array=PROFILES[clip][axis]
		out[axis]=clampf(cubic_interpolate(c[i],c[i+1],c[maxi(0,i-1)],c[mini(16,i+2)],x-i)*.01,0.,1.)
	return out

func make(model:Node3D,library:AnimationLibrary,mine:bool)->Animation:
	chopping=not mine
	setup(model,library)
	var clip:="Mine" if mine else "Chop"
	var count:int=FRAMES[clip]
	var impact:float=CONTACT[clip]
	result.length=count/30.
	# Bake at 240 Hz through the snap, 120 Hz elsewhere.
	for tick in count*8+1:
		var f:=tick/8.
		var d:=f-impact
		if tick%2!=0 and (d < -9. or d>5.):continue
		if chopping:
			chop_pose(f,d)
			continue
		var ready:=8.
		var top:=20.
		var load_back:=smoothstep(ready,top,f)
		# Map the one-handed source to our anticipation and recovery windows.
		# Lock contact and keep both palms on the two-handed shaft.
		var apex:=.19
		var raised:=profile(clip,load_back*apex).x
		var baseline:=profile(clip,0.).x
		load_back=lerpf(load_back,clampf((raised-baseline)/(1.-baseline),0.,1.),.46)
		if f>=top:load_back=1.
		var rest:=smoothstep(4.,count-impact-1.,d)
		var return_pose:=profile(clip,.58+.42*rest)
		rest=lerpf(rest,1.-smoothstep(profile(clip,1.).z,1.,return_pose.z),.32)
		var wind:=load_back-rest
		var start:=-8.
		var push:=smoothstep(start,start+4.,d)
		var hips:=smoothstep(start+.55,-1.8,d)
		var body:=smoothstep(start+1.1,-.9,d)
		var shoulder:=smoothstep(start+1.5,-.45,d)
		var swing:=smoothstep(start+1.8,0.,d)
		var u:=clampf((d-start-2.)/(-start-2.),0.,1.)
		var snap:=u*u*(1.3-.3*u)
		var release:=smoothstep(4.,count-impact-2.,d)
		var hit:=body-rest
		var tension:=load_back-push
		var shock:=smoothstep(.6,3.,d)-smoothstep(3.,8.,d)
		var bounce:=smoothstep(.7,1.8,d)-smoothstep(1.8,3.5,d)
		var pull:=smoothstep(3.5,6.,d)-smoothstep(6.,count-impact-2.,d)
		var breath:=sin(PI*clampf(f/ready,0.,1.))
		var lift:=load_back-swing
		var reach:=swing-release
		var wrist:=snap-release
		var lean:=.19*(1.-wind)-.09*wind+.77*hit+.07*shock+.025*pull
		var yaw:=(-.12-.35*wind+.54*(shoulder-rest))
		var turn:=(-.1-.21*wind+.38*(hips-rest))
		var transfer:=push-rest
		var height:=.66-.055*tension+.005*breath
		height+=.043*(push-body)-.065*hit-.038*shock
		var pelvis:=Vector3(-.065*tension+.052*transfer,height,-.05-.085*tension+.108*transfer-.04*pull)
		var heel:=.23*(push-smoothstep(3.,9.,d))
		var center:Vector3
		var pitch:float
		var sweep:float
		var arc:=4.*swing*(1.-swing)
		center=Vector3(-.06,.98,.38)+Vector3(-.03,.64,-.205)*lift+Vector3(.06,-.195,.004)*reach
		center+=Vector3(-.04,.06,.327)*arc+Vector3(0,.035,-.09)*pull
		pitch=.49+1.68*wind-2.14*wrist+.045*bounce+.018*pull
		sweep=-.12+.12*wrist
		center.y+=.006*breath+.012*bounce
		var shaft:=Basis(UP,sweep)*Basis(RIGHT,-pitch)*FRONT
		var across:=(Basis(UP,sweep)*RIGHT)
		var time:=f/30.
		stance(time,mine,pelvis,turn,yaw,lean,.37*lift-.14*shock-.10*(shoulder-rest),heel,TARGET[clip])
		handle(center,shaft,across,time)
	return result

# Distance from the fixed lower hand. The upper hand slides down on delivery.
static func grip_span(f:float)->float:
	return .20+.112*(smoothstep(5.,16.,f)-smoothstep(20.,26.,f))

func chop_pose(f:float,d:float)->void:
	var t:=f/30.
	var load_up:=smoothstep(4.,16.,f)
	var unwind:=smoothstep(31.,41.,f)
	var legs:=smoothstep(18.5,22.5,f)-unwind
	var hips:=smoothstep(19.,24.,f)-unwind
	var chest:=smoothstep(19.8,25.8,f)-unwind
	var shoulders:=smoothstep(20.4,26.,f)-unwind
	var drive:=smoothstep(19.7,26.,f)
	var release:=smoothstep(32.,41.,f)
	var wind:=load_up-unwind
	var lift:=load_up-drive
	var reach:=drive-release
	var u:=clampf((f-21.)/5.,0.,1.)
	var snap:=u*u*(1.24-.24*u)-release
	var shock:=smoothstep(.55,3.,d)-smoothstep(3.,7.,d)
	var pull:=smoothstep(3.,7.,d)-smoothstep(7.,14.,d)
	var recoil:=smoothstep(.9,2.2,d)-smoothstep(2.2,4.,d)
	var breath:=sin(PI*clampf(f/5.,0.,1.))
	var bend:=.16-.34*wind+.59*chest+.085*shock-.06*pull
	var turn:=-.19-.44*wind+.88*hips
	var yaw:=-.31-.76*wind+1.16*shoulders
	var pelvis:=Vector3(-.068*wind+.132*legs,.666-.018*wind+.064*legs-.104*chest-.037*shock+.007*breath,-.04-.096*wind+.183*legs-.055*pull)
	var heel:=.31*(smoothstep(19.,25.,f)-smoothstep(29.,36.,f))
	elbow_lift=lift
	stance(t,false,pelvis,turn,yaw,bend,.41*lift-.12*shock-.10*shoulders,heel,TARGET.Chop)
	# Carry the head past the right shoulder, then sweep outside the torso.
	var arc:=4.*drive*(1.-drive)
	var center:=Vector3(-.14,1.0,.49)+Vector3(-.18,.74,-.33)*lift+Vector3(.265,.06,.089)*reach
	center+=Vector3(-.10,.058,.087)*arc+Vector3(-.15,-.11,-.055)*pull
	center.y+=.008*breath+.008*recoil
	center.z-=.012*recoil+.01*shock+.14*snap*(1.-snap)
	var pitch:=.42+1.65*wind+.54*lift-1.87*snap+.034*recoil+.17*pull
	# Keep the edge in the sagittal plane through the lift. Ease yaw and roll
	# together during delivery, retaining the calibrated contact orientation.
	var curve:=smoothstep(19.7,26.,f)-smoothstep(30.,41.,f)
	var sweep:=-.286*curve
	var shaft:=Basis(UP,sweep)*Basis(RIGHT,-pitch)*FRONT
	var across:=(Basis(UP,sweep)*RIGHT).rotated(shaft,-PI*.5+(PI*.5-1.12)*curve)
	handle(center,shaft,across,t,grip_span(f))

func stance(time:float,mine:bool,pelvis:Vector3,turn:float,yaw:float,lean:float,roll:float,heel:float,target:Vector3,one_hand:=false)->void:
	var torso:=Basis(UP,yaw)*Basis(RIGHT,lean)
	# Keep the root from Idle. Pelvis movement is local to the planted stance.
	for j in rig.get_bone_count():
		var name:=String(rig.get_bone_name(j))
		var parent:=rig.get_bone_parent(j)
		var local:Transform3D=upright[j]
		var base:Transform3D=poses[parent] if parent>=0 else Transform3D.IDENTITY
		var rest_basis:=rig.get_bone_global_rest(j).basis
		if name=="pelvis":
			local.origin=base.affine_inverse()*(pelvis/scale)
			local.basis=base.basis.inverse()*Basis(UP,turn)*Basis(RIGHT,lean*.18)*rest_basis
		elif name.begins_with("spine_"):
			var weight:=float(name.get_slice("_",1).to_int())/3.
			local.basis=base.basis.inverse()*(Basis(UP,turn)*Basis(RIGHT,lean*.18)).slerp(torso,weight)*rest_basis
		elif name=="neck_01" or name=="Head":
			var aim:Vector3=target-(base*local.origin)*scale
			var look:=Basis.looking_at(aim,UP,true)
			local.basis=base.basis.inverse()*(torso.slerp(look,.52) if name=="neck_01" else look)*rest_basis
		elif name.begins_with("clavicle_"):
			var side:=1. if name.ends_with("_l") else -1.
			local.basis=base.basis.inverse()*torso*Basis(UP,-side*.35)*Basis(Vector3.BACK,side*roll)*rest_basis
		elif name.get_slice("_",0) in ["thumb","index","middle","ring","pinky"]:
			var source:=rig.find_bone(name.left(-1)+"r")
			if source>=0 and not free_hands and not (one_hand and name.ends_with("_l")):
				var q:Quaternion=bent[source].basis.get_rotation_quaternion()
				if name.contains("_02_") and not name.begins_with("thumb"):
					q=q*Quaternion(RIGHT,-.19 if mine else -.10)
				if name.ends_with("_l"):q=Quaternion(q.x,-q.y,-q.z,q.w)
				local.basis=Basis(q)
		poses[j]=base*local
		if name.get_slice("_",0) in ["upperarm","lowerarm","hand","thigh","calf","foot","ball"]:continue
		if time==0. or name.get_slice("_",0) in ["pelvis","spine","neck","Head","clavicle"]:
			key(name,time,local.basis)
			if name=="pelvis" or name=="root":position_key(name,time,local.origin)
	leg("l",mine,0.,time)
	leg("r",mine,heel,time)

func handle(center:Vector3,shaft:Vector3,across:Vector3,time:float,span:=.20)->void:
	if chopping:
		var socket:=rig.get_bone_rest(rig.find_bone("Weapon.R")).origin
		position_key("Weapon.R",time,socket+hold("r",shaft,across).inverse()*shaft*((.20-span)/scale))
	# Project the whole handle, never an individual hand, into reach.
	for _pass in 3:
		center=reachable("r",center,shaft,across)
		center=reachable("l",center-shaft*span,shaft,-across)+shaft*span
	arm("r",center,shaft,across,time)
	arm("l",center-shaft*span,shaft,-across,time)

# Fixed front sole and rear toe pivot. Bend each knee toward its own toes.
func leg(side:String,mine:bool,heel:float,time:float)->void:
	var front:=side=="l"
	var thigh:=rig.find_bone("thigh_"+side)
	var calf:=rig.find_bone("calf_"+side)
	var foot:=rig.find_bone("foot_"+side)
	var ball:=rig.find_bone("ball_"+side)
	var facing:=Basis(UP,.06 if front else -.62)
	var ankle:=Vector3((.235 if mine else .19)*(1. if front else -1.),.092,.142 if front else -.215)
	var pivot:=(rig.get_bone_global_rest(ball).origin-rig.get_bone_global_rest(foot).origin)*scale
	var tilt:=Basis(RIGHT,heel)
	ankle+=facing*(pivot-tilt*pivot)
	var hip:Vector3=poses[thigh].origin
	var delta:=ankle/scale-hip
	var axis:=delta.normalized()
	var a:=rig.get_bone_rest(calf).origin.length()
	var b:=rig.get_bone_rest(foot).origin.length()
	var dist:=minf(delta.length(),a+b-.0001)
	var along:=(a*a-b*b+dist*dist)/(2.*dist)
	var pole:=(facing*FRONT+RIGHT*(.22 if front else -.06)).slide(axis).normalized()
	var knee:=axis*along+pole*sqrt(maxf(0.,a*a-along*along))
	var parent:Basis=poses[rig.get_bone_parent(thigh)].basis
	for bone in [thigh,calf,foot,ball]:
		var basis:=facing*rig.get_bone_global_rest(bone).basis
		if bone==thigh or bone==calf:
			var dir:Vector3=knee if bone==thigh else delta-knee
			var child:=calf if bone==thigh else foot
			basis=Basis(Quaternion((basis*rig.get_bone_rest(child).origin).normalized(),dir.normalized()))*basis
		elif bone==foot:basis=facing*tilt*rig.get_bone_global_rest(foot).basis
		key(rig.get_bone_name(bone),time,parent.inverse()*basis)
		parent=basis

# Wrap diagonally across the palm rather than bending the wrist at a right angle.
func hold(side:String,shaft:Vector3,across:Vector3)->Basis:
	var tilt:=TILT if side=="r" else (.58 if chopping else .16)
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
	# Keep the elbow guides independent of the axe roll across the chest.
	if chopping:pole=Vector3(.43 if side=="l" else -.62,-.98+.54*elbow_lift,-.35 if side=="l" else .38).slide(direction).normalized()
	if free_hands:pole=Vector3(sign_x*.72,-.8,-.25).slide(direction).normalized()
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

func bare(side:String,goal:Vector3,time:float)->void:
	var sign_x:=1. if side=="l" else -1.
	var direction:=Vector3(-sign_x*.25,-.52,1.).normalized()
	var normal:=Vector3.RIGHT.cross(direction).normalized()*sign_x
	free_hands=true
	arm(side,reachable(side,goal,normal,direction),normal,direction,time)
	free_hands=false

func job(model:Node3D,library:AnimationLibrary,clip:String)->Animation:
	setup(model,library)
	result.length=JOBS[clip]
	var steps:=roundi(result.length*60.)
	for frame in steps+1:
		var t:=float(frame)/steps
		var time:=t*result.length
		var source:="Forage" if clip=="Sow" else "Plant" if clip=="Split" else clip
		var motion:=profile(source,t)
		if clip=="Haul":motion=motion.lerp(profile(source,0.),smoothstep(.82,1.,t))
		var bend:=motion.z
		if clip in ["Plant","Split"]:
			var split:=clip=="Split"
			var lift:=motion.x*.65+motion.y*.35
			var drag:=smoothstep(.46,.72,t)-smoothstep(.76,1.,t)
			var hip:=Vector3(-.035*lift,.704-.103*bend,.055*bend-.058*drag)
			stance(time,false,hip,-.14,-.22-.11*lift,.69*bend-.085*lift,.32*lift,0.,Vector3(0,.12 if not split else .52,1.))
			var pitch:=lerpf(-.62 if not split else -.32,1.78,lift)
			var forward:=.59-.34*lift+.18*sin(PI*lift)-.14*drag
			var center:=Vector3(-.075-.06*lift,(.60 if not split else .82)+(.97 if not split else .75)*lift,forward)
			var shaft:=Basis(UP,.10)*Basis(RIGHT,-pitch)*FRONT
			var across:=(Basis(UP,.10)*RIGHT).rotated(shaft,-1.5+.45*lift)
			handle(center,shaft,across,time)
		elif clip=="Hammer":
			var lift:=motion.x
			stance(time,false,Vector3(0,.53-.06*bend,.015),-.08,.22-.53*lift,.32+.56*bend,.16*lift,0.,Vector3(-.19,.22,.66),true)
			var shaft:=Basis(RIGHT,-lerpf(-.34,1.75,lift))*FRONT
			var across:=RIGHT.rotated(shaft,-1.46)
			var goal:=Vector3(-.22-.11*lift,.395+.79*lift,.61-.42*lift)
			arm("r",reachable("r",goal,shaft,across),shaft,across,time)
			bare("l",Vector3(.22,.46+.06*motion.y,.39),time)
		else:
			var low:=clip!="Gather"
			var depth:=.44 if low else .704
			var altitude:=.19 if clip=="Sow" else .26 if clip=="Forage" else .42 if low else .93
			var tilt:=(.67 if low else .18)+bend*.12
			var shift:=motion.x-motion.y
			free_hands=true
			stance(time,false,Vector3(.02*shift,depth+.018*bend,-.04),.08*shift,.30*shift,tilt,-.07,0.,Vector3(0,altitude,.68))
			for side in ["r","l"]:
				var effort:=motion.x if side=="r" else motion.y
				var x:=(-1. if side=="r" else 1.)*(.22-.11*effort)
				var goal:=Vector3(x,altitude+(.19 if clip!="Sow" else -.11)*effort,.34+.31*effort)
				if clip=="Haul":goal=Vector3(x,.23+.5*effort,.64-.29*effort)
				bare(side,goal,time)
	return result
