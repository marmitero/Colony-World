extends SceneTree

class CameraWorld extends "res://world/bravamar.gd":
	func _ready()->void:
		set_process(false)
	func _exit_tree()->void:
		pass

class TestWorld extends Node3D:
	var map_open:=false
	var refining:Dictionary={}
	var peer_nodes:Dictionary={}
	func crew_seat(_seat:int,_point:Vector3)->Vector3:
		return Vector3(4,2,6)
	var instance_id := "studio"
	var gathering := {"active":"tree"}
	var resource_states := {"tree":{"x":1,"z":0,"tool":"axe"}}
	var inventory := {"equipment":{"weapon":"weapon_wood_sword"}}
	func residence_walkable(_point:Vector2)->bool:return true
	func ground_at(_point:Vector2)->float:
		return 0.0

func _initialize()->void:
	call_deferred("run")

func run()->void:
	var world := TestWorld.new()
	root.add_child(world)
	var p = preload("res://world/player.gd").new()
	world.add_child(p)
	p.set_physics_process(false)
	p.setup(world,{},{"x":0,"z":0},"")
	var expected := "--expect-pilot" in OS.get_cmdline_user_args()
	assert(p.visual.has_meta("cs01")==expected)
	var ap:AnimationPlayer=p.visual.find_children("*","AnimationPlayer",true,false)[0]
	print(ap.get_animation_list())
	for clip in ["Idle","Walk","Run","Attack","Attack2","Roll","RecieveHit","PickUp","Death","Idle_Attacking","RecieveHit_Attacking"]:
		assert(ap.has_animation(clip))
		p.play_action(clip,500)
		ap.advance(ap.current_animation_length*.45)
		assert(ap.current_animation==clip)
	assert(p.weapon and p.iron_weapon and p.pickaxe_tool and p.axe_tool)
	assert(not p.weapon.visible)
	if expected:
		var grip:Node3D=p.weapon.get_parent()
		for kind in ["wood","iron","axe","pickaxe"]:
			var gear:Node3D={"wood":p.weapon,"iron":p.iron_weapon,"axe":p.axe_tool,"pickaxe":p.pickaxe_tool}[kind]
			var handle:Vector3=gear.global_transform*p.AvatarVisual.Motion.GRIPS[kind]
			assert(handle.distance_to(grip.global_position)<.01)
			assert(absf(gear.global_basis.get_scale().x-1.)<.002)
	p.show_equipped_weapon()
	assert(p.weapon.visible and not p.iron_weapon.visible)
	world.inventory.equipment.weapon="weapon_iron_sword"
	p.show_equipped_weapon()
	assert(p.iron_weapon.visible and not p.weapon.visible)
	var audio:=preload("res://world/world_audio.gd").new()
	root.add_child(audio)
	p.tool_impact.connect(audio.play_effect)
	var effects:=[]
	p.tool_impact.connect(func(effect:String):effects.append(effect))
	for tool in ["axe","pickaxe","hand"]:
		world.resource_states.tree.tool=tool
		p.action_until=0
		p.work_at=0
		p.play_work()
		if expected:
			assert(not p.axe_tool.visible and not p.pickaxe_tool.visible)
			ap.advance(.13)
			p.work_at-=130
			p.play_work()
		assert(not p.iron_weapon.visible and not p.weapon.visible)
		assert(p.axe_tool.visible==(tool=="axe") and p.pickaxe_tool.visible==(tool=="pickaxe"))
		var wanted:={"axe":"Chop","pickaxe":"Mine","hand":"PickUp"}
		assert(ap.current_animation==(wanted[tool] if expected else ("PickUp" if tool=="hand" else "Attack")))
		if expected and tool!="hand":
			for cycle in 2:
				ap.advance(ap.current_animation_length)
				var phase:=ap.current_animation_position
				p.play_work()
				assert(phase>0 and phase<.14 and is_equal_approx(ap.current_animation_position,phase))
				assert(ap.current_animation==wanted[tool] and (p.axe_tool.visible or p.pickaxe_tool.visible))
			var ms:=6000 if tool=="axe" else 7000
			var hit:float=p.Work.CONTACT[wanted[tool]]/30.
			p.schedule_work(ms,false)
			var count:int=p.work_left
			var before:=effects.size()
			ap.speed_scale=0.
			for t in range(0,ms+101,16):
				p.drive_work(p.work_start+t)
			assert(effects.size()==before+count)
			assert(is_equal_approx(ap.current_animation_position,hit-1./240.))
			var award:={"event":before+1,"active":"tree","remaining_ms":ms}
			p.confirm_work(award)
			p.confirm_work(award)
			assert(effects.size()==before+count+1 and is_equal_approx(ap.current_animation_position,hit))
			assert(effects.back()==("wood" if tool=="axe" else "stone"))
			assert(audio.event_count==effects.size() and audio.last_effect==effects.back())
			var bursts:Array=p.find_children("*","CPUParticles3D",true,false)
			assert(bursts.size()==effects.size() and bursts.back().emitting)
			assert(bursts.back().global_position.distance_to(p.visual.to_global(p.Work.TARGET[wanted[tool]]))<.001)
			p.drive_work(p.work_start+200)
			assert(is_equal_approx(ap.current_animation_position,hit+.2))
			p.hide_tools()
			assert(ap.speed_scale==1. and not p.work_recovery)
			print("Confirmed ",tool," at ",hit," after ",count," intermediate strokes")
		elif expected:
			p.action_until=0
			p.play_work()
			assert(not p.axe_tool.visible and not p.pickaxe_tool.visible and ap.current_animation=="Idle")
	if expected:
		for item in p.GATHER_JOBS:
			world.resource_states.tree.item=item
			p.play_work()
			assert(ap.current_animation==p.GATHER_JOBS[item])
		world.gathering.active=""
		for job in ["Plant","Sow","Split","Hammer"]:
			p.play_job(job,job in ["Split","Hammer"])
			p.show_job_tool()
			assert(ap.current_animation==job)
			assert(p.axe_tool.visible==(job=="Split"))
			for prop in p.job_tools:assert(p.job_tools[prop].visible==(prop==job))
		p.show_equipped_weapon()
		p.play_action("RecieveHit",350)
		assert(not p.iron_weapon.visible and not p.job_tools.Hammer.visible)
		p.show_equipped_weapon()
		p.busy=true
		p.sent_at=Time.get_ticks_msec()
		for attack in ["Attack","Attack2"]:
			p.play_action(attack,650)
			p.action_until=0
			p._physics_process(.016)
			assert(ap.current_animation=="Idle_Attacking" and p.iron_weapon.visible)
			p.guard_until=0
			p._physics_process(.016)
			assert(ap.current_animation=="Idle" and not p.iron_weapon.visible)
		for clip in preload("res://combat_motion.gd").THROWS:
			assert(ap.has_animation(clip))
			ap.play(clip)
			ap.seek(.5*ap.current_animation_length,true)
			assert(ap.current_animation==clip)
		p.play_action("Attack",650)
		p.show_equipped_weapon()
		print("COMBAT guard, timeout, throwing previews OK")
		p.boat_id="boat"
		p.busy=true
		p.sent_at=Time.get_ticks_msec()
		p._physics_process(.016)
		assert(p.position==Vector3(4,2,6) and not p.iron_weapon.visible and ap.current_animation=="Idle")
		p.boat_id=""
		var camera_world:=CameraWorld.new()
		root.add_child(camera_world)
		camera_world.player=p
		camera_world.set_camera_mode(0)
		var key:=InputEventKey.new()
		key.keycode=KEY_F5
		key.pressed=true
		for mode in [1,2,0]:
			camera_world._input(key)
			assert(camera_world.camera_mode==mode and p.visual.visible==(mode!=2))
		camera_world.free()
		p.AvatarVisual.play(p.visual,"Walk",0)
		ap.seek(.4*ap.current_animation_length,true)
		p.AvatarVisual.play(p.visual,"Run")
		assert(is_equal_approx(ap.current_animation_position/ap.current_animation_length,.4))
		print("CS02 PASS equipment, boat, F5, phase")
	var capsule:CapsuleShape3D=p.find_children("*","CollisionShape3D",true,false)[0].shape
	assert(is_equal_approx(capsule.height,1.7) and is_equal_approx(capsule.radius,.32))
	var remote = preload("res://world/remote_avatar.gd").new()
	world.add_child(remote)
	remote.setup({"x":0,"z":0})
	assert(remote.visual.has_meta("cs01")==expected)
	var ra:AnimationPlayer=remote.visual.find_children("*","AnimationPlayer",true,false)[0]
	remote.apply({"x":2,"z":0,"motion":"run"})
	remote._process(.04)
	assert(remote.position.x>0 and remote.position.x<2 and ra.current_animation=="Run")
	var events := [{"attack_event":1},{"hurt_event":1},{"dead":true},{"dead":false}]
	var clips := ["Attack","RecieveHit","Death","Idle"]
	for i in events.size():
		var event:Dictionary=events[i]
		event.merge({"x":2,"z":0})
		remote.apply(event)
		print("remote ",ra.current_animation)
		assert(ra.current_animation==clips[i])
	remote.seat_position=func(_seat:int,_point:Vector3)->Vector3:return Vector3(7,1,8)
	remote.apply({"boat_id":"test","boat_seat":1,"x":2,"z":0})
	remote._process(.04)
	assert(remote.position==Vector3(7,1,8) and ra.current_animation=="Idle")
	print("CS02 PASS pilot=",expected)
	world.free()
	await create_timer(.55).timeout
	audio.stop_all()
	await create_timer(.3).timeout
	audio.free()
	quit()
