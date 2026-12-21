extends SceneTree
const Visual=preload("res://avatar_visual.gd")
const CLIPS=["Idle","Walk","Run","Attack","Attack2","PickUp","RecieveHit","Death","Roll","Idle_Attacking","RecieveHit_Attacking","Chop","Mine","Gather","Forage","Harvest","Haul","Plant","Sow","Hammer","Split","ThrowBall","ThrowWeapon","ThrowBoomerang","ThrowSpear"]
var model:Node3D
var label:Label
var index:=0
var gear:Dictionary={}
var slow:=false
const Full=preload("res://full_combat.gd")
var selection:=OptionButton.new()
var entries:Array=CLIPS.duplicate()
var native:=AnimationLibrary.new()
var camera:=Camera3D.new()
var player:AnimationPlayer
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
	player=model.find_children("*","AnimationPlayer",true,false)[0]
	if not model.has_meta("cs01"):
		entries.resize(CLIPS.find("Chop"))
	elif Full.available():
		player.add_animation_library("Archive",native)
		var names:=Full.clips.keys()
		names.sort()
		entries.append_array(names)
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
	for entry in entries:selection.add_item(entry)
	selection.position=Vector2(14,10)
	selection.focus_mode=Control.FOCUS_NONE
	selection.item_selected.connect(select_clip)
	root.add_child(selection)
	label.position=Vector2(16,54)
	root.add_child(label)
	play_clip()
	root.window_input.connect(input_event)
	if "--test-studio" in OS.get_cmdline_user_args():
		for i in entries.size():
			index=i
			play_clip()
		print("STUDIO_OK ",entries.size())
		quit()

func select_clip(i:int)->void:
	index=wrapi(i,0,entries.size())
	play_clip()

func play_clip()->void:
	selection.select(index)
	var clip:String=entries[index]
	var archive:=index>=CLIPS.size()
	for item in gear:
		gear[item].visible=item==clip or (item=="Attack" and archive and (clip.ends_with("_Attack1H01_R") or clip.ends_with("_CombatIdle1H01")))
	camera.position=Vector3(0,1.1,6.4 if clip.ends_with("_RM") else 3.5)
	camera.look_at(Vector3(0,1.04,0))
	if native.has_animation("Sample"):
		player.stop()
		native.remove_animation("Sample")
	if archive:
		var anim:=Full.convert(model,clip)
		if not anim:
			push_error("Falha ao converter "+clip)
			quit(1)
			return
		native.add_animation("Sample",anim)
		Visual.play(model,"Archive/Sample",0.)
	else:
		Visual.play(model,clip,0.)
	player.advance(0)
	label.text="%d/%d   %s   %.3f s   %s"%[index+1,entries.size(),clip,player.current_animation_length,"0,25×" if slow else "1×"]
	label.text+="\nEspaço / Backspace · ← → girar · P captura · L velocidade"

func input_event(event:InputEvent)->void:
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_L:
				slow=not slow
				var ap:AnimationPlayer=model.find_children("*","AnimationPlayer",true,false)[0]
				ap.speed_scale=.25 if slow else 1.
				play_clip()
			KEY_BACKSPACE:select_clip(index-1)
			KEY_SPACE:
				select_clip(index+1)
			KEY_LEFT: model.rotate_y(-.18)
			KEY_RIGHT: model.rotate_y(.18)
			KEY_P:
				var path:="user://cs01_%s_%d.png"%[entries[index],Time.get_ticks_msec()]
				var result:=root.get_texture().get_image().save_png(path)
				print(ProjectSettings.globalize_path(path)," ",error_string(result))
