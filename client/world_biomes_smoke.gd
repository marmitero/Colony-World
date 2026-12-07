extends SceneTree

const World = preload("res://world/bravamar.gd")
const Player = preload("res://world/player.gd")
const Biomes = preload("res://world/visual/world_biomes.gd")
const Surf = preload("res://world/visual/coastal_surf.gd")
const ROUTES := ["bravamar-bosque", "baixio-forjaponte", "varzea-charco", "junco-costa",
	"ferrugem-mata", "farol-ancoradouro", "jardim-falesias", "vale-ponta"]

func _initialize()->void:
	call_deferred("run")

func run()->void:
	var world:=World.new()
	root.add_child(world)
	world.set_process(false)
	var player:=Player.new()
	world.add_child(player)
	world.player=player
	player.setup(world,{},{"x":-12.5,"z":-2},"")
	player.set_physics_process(false)
	var ok:bool=Biomes.PROFILES.size()==world.region_geometry["districts"].size()+5
	for district in world.region_geometry["districts"]:
		ok=Biomes.PROFILES.has(district["id"]) and ok
	var args:=OS.get_cmdline_user_args()
	var capture:=not args.is_empty() and DisplayServer.get_name()!="headless"
	if capture:ok=DirAccess.make_dir_recursive_absolute(args[0])==OK and ok
	var max_step:=0.0
	for join in Biomes.JOINS:
		var at:=Vector2(join[1],join[2])
		var axis:=Vector2(join[3],join[4])
		var a:=at-axis
		var b:=at+axis
		var step:=absf(world.ground_at(a)-world.ground_at(b))
		max_step=maxf(max_step,step)
		var passable:=player.walkable(a) and player.walkable(b) and world.region_at(a.x,a.y)!=world.region_at(b.x,b.y)
		var grade:=world.palette.biomes.grade_at(at)
		if not passable or step>.42 or grade.a<.9:
			push_error("E07 passagem %s: %s, altura %.2f, degradê %.2f" % [join[0],passable,step,grade.a])
			ok=false
		if capture and join[0] in ROUTES:
			for low in [false,true]:
				ok=await photo(world,at,axis,join[0],low,args[0]) and ok
	world.map_id="bravamar"
	world.update_daylight(15)
	var before:=world.region_env.fog_depth_end
	world.map_id="ancoradouro_nevoa"
	world.update_daylight(.25)
	ok=world.region_env.fog_depth_end<before and world.region_env.fog_depth_end>86.0 and ok
	world.update_daylight(15)
	ok=absf(world.region_env.fog_depth_end-86.0)<.01 and ok
	var flat:=func(_at:Vector2)->float:return 0.0
	var bluff:=func(at:Vector2)->float:return -at.x*.63
	ok=is_zero_approx(Surf.shore_hardness(Vector2.ZERO,Vector2.RIGHT,-.58,flat)) and ok
	ok=Surf.shore_hardness(Vector2.ZERO,Vector2.RIGHT,-.58,bluff)>.9 and ok
	var terrain_contacts:=0
	for site in world.surf.sites:
		if site.w<=.5 or is_equal_approx(site.w,.67):continue
		var point:=Vector2(site.x,site.y)
		var authored:=false
		for cliff in Surf.HARD_COAST:
			if point.distance_to(cliff)<38.0:authored=true
		if not authored:terrain_contacts+=1
	print("E07 regiões=%d travessias=%d desnível máximo=%.3f m novas quebras de onda=%d" %
		[Biomes.PROFILES.size()-1,Biomes.JOINS.size(),max_step,terrain_contacts])
	ok=terrain_contacts>0 and ok
	if ok:print("CW_WORLD_BIOMES_OK")
	else:push_error("E07 cobertura, passagem, intervalo de névoa ou quebra de onda")
	quit(0 if ok else 1)

func photo(world:Node3D,at:Vector2,axis:Vector2,label:String,low:bool,folder:String)->bool:
	var eye:=at-axis*(4.0 if label=="vale-ponta" else 13.0)+axis.orthogonal()*(0.0 if label=="vale-ponta" else 3.0)
	var target:=at+axis*11.0
	world.player.position=Vector3(eye.x,world.ground_at(eye),eye.y)
	world.map_id=world.region_at(eye.x,eye.y)
	world.set_low_effects(low)
	world.day_cycle.anchor=(17.0 if label in ["farol-ancoradouro","vale-ponta"] else 11.5)*150.0
	world.day_cycle.elapsed=1.0
	world.update_daylight(15.0)
	world.update_visual_cells(eye,true)
	world.shoreline.focus(eye)
	world.camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	world.camera.fov=69.0
	world.camera.look_at_from_position(world.player.position+Vector3.UP*(8.0 if label=="vale-ponta" else 2.8),
		Vector3(target.x,world.ground_at(target)+1.2,target.y))
	world.coastal_reflection.update_reflection(world.camera,1.0,not low)
	for i in 2:
		await process_frame
		await RenderingServer.frame_post_draw
	var file:=folder.path_join("%s-%s.jpg" % [label,"leve" if low else "normal"])
	return root.get_texture().get_image().save_jpg(file,.88)==OK
