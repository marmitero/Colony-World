extends SceneTree

class TestWorld extends Node3D:
	var instance_id := "studio"
	var gathering := {"active":"tree"}
	var resource_states := {"tree":{"x":1,"z":0,"tool":"axe"}}
	var inventory := {"equipment":{"weapon":"weapon_wood_sword"}}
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
	p.show_equipped_weapon()
	assert(p.weapon.visible and not p.iron_weapon.visible)
	world.inventory.equipment.weapon="weapon_iron_sword"
	p.show_equipped_weapon()
	assert(p.iron_weapon.visible and not p.weapon.visible)
	for tool in ["axe","pickaxe","hand"]:
		world.resource_states.tree.tool=tool
		p.work_at=0
		p.play_work()
		assert(not p.iron_weapon.visible and not p.weapon.visible)
		assert(p.axe_tool.visible==(tool=="axe") and p.pickaxe_tool.visible==(tool=="pickaxe"))
		assert(ap.current_animation==("PickUp" if tool=="hand" else "Attack"))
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
	print("CS01 PASS pilot=",expected)
	world.free()
	quit()
