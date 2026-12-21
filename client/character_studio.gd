extends SceneTree
const Visual=preload("res://avatar_visual.gd")
const CLIPS=["Idle","Walk","Run","Attack","Attack2","PickUp","RecieveHit","Death","Roll","Idle_Attacking","RecieveHit_Attacking","Chop","Mine","Gather","Forage","Harvest","Haul","Plant","Sow","Hammer","Split","ThrowBall","ThrowWeapon","ThrowBoomerang","ThrowSpear"]
var model:Node3D
var label:Label
var index:=0
var gear:Dictionary={}
var slow:=false
const ITEMS={"Idle_Attacking":"combat_assets/wood_sword","Plant":"gather_assets/cw_hoe","Hammer":"gather_assets/cw_hammer","Split":"gather_assets/axe","Attack":"combat_assets/wood_sword","Attack2":"combat_assets/iron_sword",
	"Chop":"gather_assets/axe","Mine":"gather_assets/pickaxe"}
const KINDS={"Idle_Attacking":"wood","Plant":"axe","Hammer":"axe","Split":"axe","Attack":"wood","Attack2":"iron","Chop":"axe","Mine":"pickaxe"}

func _initialize()->void:
	call_deferred("setup")

func setup()->void:
	var scene:=Node3D.new()
	root.add_child(scene)
	model=Visual.create({})
	scene.add_child(model)
	if model.has_meta("cs01"):
		var sk:Skeleton3D=model.find_children("*","Skeleton3D",true,false)[0]
		var socket:=BoneAttachment3D.new()
		socket.bone_idx=sk.find_bone("Weapon.R")
		sk.add_child(socket)
		for clip in ITEMS:
			var item:=load("res://world/"+ITEMS[clip]+".glb").instantiate() as Node3D
			socket.add_child(item)
			item.scale=Vector3.ONE/sk.global_basis.get_scale().x
			Visual.Motion.fit(item,KINDS[clip])
			gear[clip]=item
	var camera:=Camera3D.new()
	scene.add_child(camera)
	camera.position=Vector3(0,1.1,3.5)
	camera.look_at(Vector3(0,1.04,0))
	camera.fov=50
	var light:=DirectionalLight3D.new()
	scene.add_child(light)
	light.rotation_degrees=Vector3(-38,35,0)
	light.shadow_enabled=true
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#314753")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color.WHITE
	env.ambient_light_energy=.52
	camera.environment=env
	var floor_mesh:=MeshInstance3D.new()
	floor_mesh.mesh=PlaneMesh.new()
	floor_mesh.scale=Vector3.ONE*10
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("#506974")
	floor_mesh.material_override=mat
	scene.add_child(floor_mesh)
	label=Label.new()
	label.position=Vector2(16,16)
	root.add_child(label)
	play_clip()
	root.window_input.connect(input_event)
	if "--test-studio" in OS.get_cmdline_user_args():
		for i in CLIPS.size():
			index=i
			play_clip()
		print(label.text)
		quit()

func play_clip()->void:
	for clip in gear:gear[clip].visible=clip==CLIPS[index]
	Visual.play(model,CLIPS[index],0. if CLIPS[index] in ["Mine","Chop"] else .1)
	label.text=("CS02" if model.has_meta("cs01") else "Original")+"  /  "+CLIPS[index]+"     Espaço muda ação · ← → giram · P captura · L câmera lenta" + ("  0,25×" if slow else "")

func input_event(event:InputEvent)->void:
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_L:
				slow=not slow
				var ap:AnimationPlayer=model.find_children("*","AnimationPlayer",true,false)[0]
				ap.speed_scale=.25 if slow else 1.
				play_clip()
			KEY_SPACE:
				index=(index+1)%(CLIPS.size() if model.has_meta("cs01") else CLIPS.find("Chop"))
				play_clip()
			KEY_LEFT: model.rotate_y(-.18)
			KEY_RIGHT: model.rotate_y(.18)
			KEY_P:
				var path:="user://cs01_%s_%d.png"%[CLIPS[index],Time.get_ticks_msec()]
				var result:=root.get_texture().get_image().save_png(path)
				print(ProjectSettings.globalize_path(path)," ",error_string(result))
