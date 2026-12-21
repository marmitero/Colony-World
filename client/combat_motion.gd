extends "res://work_motion.gd"

# Author new Sidekick poses from dimensionless timing curves, in avatar space.
const MOTION=preload("res://combat_curves.gd").MOTION
const THROWS={"ThrowBall":1.25,"ThrowWeapon":1.,"ThrowBoomerang":1.2,"ThrowSpear":1.4}
const CONTACT_TICKS={"Attack":56,"Attack2":53}

func channel(clip:String,axis:int,x:float)->float:
	var samples:Array=MOTION[clip][axis]
	var i:=clampi(int(x),0,23)
	return clampf(cubic_interpolate(samples[i],samples[i+1],samples[maxi(0,i-1)],samples[mini(24,i+2)],x-i)*.01,0.,1.)

func build(model:Node3D,source:AnimationLibrary,clip:String)->Animation:
	setup(model,source)
	var seconds:float=THROWS.get(clip,2. if clip=="Guard" else .35 if clip=="Flinch" else .65)
	result.length=seconds
	var ticks:=roundi(seconds*120.)
	for tick in ticks+1:
		var t:=float(tick)/ticks
		if clip in THROWS:
			throw_pose(clip,t,seconds*t)
		else:
			sword_pose(clip,tick,t,seconds*t)
	return result

func sword_pose(clip:String,tick:int,t:float,time:float)->void:
	var slash:=clip=="Attack2"
	var x:=24.*t
	var load:=0.
	var drive:=0.
	var follow:=0.
	if clip in CONTACT_TICKS:
		# The source wrist peaks at sample 8. Preserve Colony's reach frame.
		var hit:float=CONTACT_TICKS[clip]
		x=8.*tick/hit if tick<hit else 8.+16.*(tick-hit)/(78.-hit)
		load=smoothstep(0.,4.,x)-smoothstep(4.,8.,x)
		drive=smoothstep(4.,8.,x)-smoothstep(8.,24.,x)
		follow=smoothstep(8.,13.,x)-smoothstep(13.,24.,x)
	var reach:=drive*channel(clip,0,x)
	var turn:=drive*channel(clip,3,x)
	var bob:=.018*(channel(clip,4,x)-.5)
	var guard:=channel("Guard",0,x)-.91 if clip=="Guard" else 0.
	var hurt:=channel(clip,0,x) if clip=="Flinch" else 0.
	var yaw:=-.32-.54*load+1.04*turn+.24*follow-.32*hurt+.06*guard
	var hip:=Vector3(-.05*load+.04*drive,.66+bob-.044*drive-.05*hurt,-.055-.085*load+.15*reach-.09*hurt)
	stance(time,false,hip,yaw*.62,yaw,.12+.19*drive-.31*hurt,.13*load,.28*drive,Vector3(0,1.25,2.),true)
	var hand:=Vector3(-.26,.97,.36)
	hand+=Vector3(-.15,.32 if slash else .02,-.30)*load
	hand+=Vector3(.23,.12 if slash else .06,.45)*reach
	hand+=Vector3(.29,-.10,-.02)*follow*(1. if slash else .18)
	hand.y+=.04*guard-.15*hurt+.12*load*channel(clip,1,x)
	var sweep:=.22-.96*load+.86*follow if slash else .22-.16*load
	sweep+=.20*drive
	var pitch:=.79+.08*guard-.38*hurt+(.54 if slash else -.49)*load-.79*drive-.49*follow
	var frame:=Basis(UP,sweep)*Basis(RIGHT,-pitch)
	var axis:=frame*FRONT
	var across:=frame*RIGHT
	free_hands=true
	arm("r",reachable("r",hand,axis,across),axis,across,time)
	bare("l",Vector3(.26+.15*drive,1.08-.13*drive,.38-.46*turn+.08*load),time)
	free_hands=false

func throw_pose(clip:String,t:float,time:float)->void:
	var x:=24.*t
	var reach:=channel(clip,0,x)
	var rise:=channel(clip,1,x)
	var side:=channel(clip,2,x)
	var twist:=channel(clip,3,x)
	var height:=channel(clip,4,x)
	var hip:=Vector3(0,.60+.08*height,.15*reach-.09)
	var yaw:=lerpf(-.96,.84,twist)
	free_hands=true
	stance(time,false,hip,yaw*.55,yaw,.27*reach-.09*(1.-reach),.22*rise,.22*reach,Vector3(0,1.25,3.),true)
	var goal:=Vector3(-.52+.69*side,.86+.92*rise,-.48+1.32*reach)
	if clip=="ThrowBoomerang":
		goal.y-=.31*rise
		goal.x-=.13*(1.-reach)
	bare("r",goal,time)
	bare("l",Vector3(.24+.19*twist,.96+.26*rise,.51-.67*twist),time)
