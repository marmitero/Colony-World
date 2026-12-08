extends SceneTree

const World := preload("res://world/bravamar.gd")
const Player := preload("res://world/player.gd")
const MapCanvas := preload("res://world/map_canvas.gd")
const ClickRoute := preload("res://world/click_route.gd")
const Clock := preload("res://world/visual/daylight.gd")

const Routes := [
	[Vector2(-302,-22), Vector2(-530,-40), Vector2(-900,-40)],
	[Vector2(1753,-737), Vector2(1753,-772)],
	[Vector2(2280,-752), Vector2(2280,-805)],
	[Vector2(2271,-909), Vector2(2231,-909)],
	[Vector2(2120,-901), Vector2(2113,-905), Vector2(2104,-907), Vector2(2095,-922), Vector2(2084,-936)],
]
const Stations := [
	["baixio", Vector2(-308,-56), Vector2(-.84,-.54), 13.0],
	["encosta", Vector2(-530,-54), Vector2(1,-.55), 11.0],
	["muralha", Vector2(-834.75,-31), Vector2(.35,.8), 15.0],
	["costa_cortante", Vector2(1777,-592), Vector2(-.15,-1), 17.77],
	["escarpa_vento", Vector2(1771.5,-777.25), Vector2(.8,.22), 10.0],
	["falesias_trovao", Vector2(2308.75,-841.75), Vector2(-.45,.8), 20.15],
	["vale_abismo", Vector2(2202.25,-901), Vector2(.58,-.84), 6.14],
	["ponta_tempestade", Vector2(2069.10,-940.15), Vector2(.3,.95), 22.5],
]
const Offshore := [Vector2(2380,-769), Vector2(2380,-875), Vector2(2380,-969)]

class TestHost extends Node3D:
	var public_map_bounds:Rect2

func _initialize()->void:
	call_deferred("run")

func run()->void:
	var host:=TestHost.new()
	root.add_child(host)
	var world:=World.new()
	host.add_child(world)
	world.set_process(false)
	var chart:=MapCanvas.new()
	host.add_child(chart)
	chart.setup(world,true)
	host.public_map_bounds=chart.bounds
	var player:=Player.new()
	world.add_child(player)
	world.player=player
	player.setup(world,{},{ "x":-302,"z":-22},"")
	player.set_physics_process(false)
	var args:=OS.get_cmdline_user_args()
	var rendered:=DisplayServer.get_name()!="headless"
	var folder:=args[0] if rendered and not args.is_empty() else ""
	if not folder.is_empty() and DirAccess.make_dir_recursive_absolute(folder)!=OK:
		push_error("N7 não foi possível criar a pasta de capturas")
		quit(1)
		return
	if rendered:
		Engine.max_fps=0
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	world.camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	world.camera.fov=66.0
	var ok:=check_catalog()
	for low in [false,true]:
		world.set_low_effects(low)
		ok=await check_routes(player) and ok
		ok=await check_boat(world,player) and ok
		ok=check_cycle(world,low) and ok
		ok=await survey(world,low,rendered,folder) and ok
	print("N7 pico de memória estática acumulado (bytes): ",OS.get_static_memory_peak_usage())
	if ok:print("CW_NAMAQUALAND_N7_OK")
	quit(0 if ok else 1)

func check_catalog()->bool:
	var docs:=ProjectSettings.globalize_path("res://../docs/embelezamento")
	var origins:=FileAccess.open(docs.path_join("namaqualand-origem.csv"),FileAccess.READ)
	var catalog:=FileAccess.open(docs.path_join("namaqualand-catalogo.csv"),FileAccess.READ)
	if origins==null or catalog==null:
		push_error("N7 catálogo ou manifesto ausente")
		return false
	var documented:Dictionary={}
	origins.get_csv_line()
	while not origins.eof_reached():
		var row:=origins.get_csv_line()
		if row.size()>=4 and row[3].length()==64 and row[3].is_valid_hex_number():
			documented[row[0]]=true
	var expected:={"N1":5,"N2":5,"N3":7,"N4":5,"N5":5,"N6":3}
	var assets:Dictionary={}
	var counts:Dictionary={}
	catalog.get_csv_line()
	while not catalog.eof_reached():
		var row:=catalog.get_csv_line()
		if row.size()<7:continue
		var batch:=row[6].get_slice(":",0)
		if not expected.has(batch):continue
		var id:=row[0]
		var model:=batch in ["N1","N2","N3","N4"]
		var runtime:="res://world/visual/namaqualand_assets/cw_nama_"+id+".glb"
		if assets.has(id) or row[5]!="CC0" or not documented.has(id) or (model and not ResourceLoader.exists(runtime)) or row[2]!=("modelo" if model else "HDRI"):
			push_error("N7 origem ou recurso inválido: "+id)
			return false
		assets[id]=true
		counts[batch]=int(counts.get(batch,0))+1
	for batch in expected:
		if counts.get(batch,0)!=expected[batch]:
			push_error("N7 total incorreto no lote "+batch)
			return false
	print("N7 catálogo: ",assets.size()," itens com origem registrada")
	return true

func check_routes(player:Node3D)->bool:
	for points in Routes:
		for i in range(1,points.size()):
			var start:Vector2=points[i-1]
			var finish:Vector2=points[i]
			var route:=await ClickRoute.find(player,start,finish,player.route_request)
			if route.is_empty() or not route[-1].is_equal_approx(finish):
				push_error("N7 rota por clique indisponível: %s → %s"%[start,finish])
				return false
			var previous:=start
			for point in route:
				if not player.route_clear(previous,point) or not player.route_clear(point,previous):
					push_error("N7 colisão no caminho: %s ↔ %s"%[previous,point])
					return false
				previous=point
	return true

func check_boat(world:Node3D,player:Node3D)->bool:
	for at:Vector2 in Offshore:
		if player.walkable(at):
			push_error("N7 passagem a pé indevida no mar: %s"%at)
			return false
		world.shoreline.focus(at)
		world.apply_naval({"boat":{"owner":"n7","x":at.x,"z":at.y,"heading":PI,"moored":false}})
		await process_frame
		var boat:Node3D=world.coastal_boat
		if Vector2(boat.position.x,boat.position.z).distance_to(at)>.04 or absf(boat.position.y-world.shoreline.level-.08)>.21:
			push_error("N7 casco fora da água: %s"%at)
			return false
	var dock:=Vector2(1970,-382.8)
	world.apply_naval({"boat":{"owner":"n7","x":dock.x,"z":dock.y,"heading":PI,
		"moored":true,"dock":"vigilia","expedition":true}})
	await process_frame
	var moored:Node3D=world.coastal_boat
	var dock_ok:=Vector2(moored.position.x,moored.position.z).distance_to(dock)<.04 \
		and absf(moored.position.y-world.shoreline.level-.08)<.04
	world.apply_naval({})
	await process_frame
	if not dock_ok:push_error("N7 atracação no Farol da Vigília")
	return dock_ok

func set_time(world:Node3D,seconds:float)->void:
	world.day_cycle.anchor=seconds
	world.day_cycle.target=seconds
	world.day_cycle.elapsed=Clock.LIGHT_INTERVAL
	world.outdoor_wind.update(0.0,seconds)
	world.update_daylight(8.0)

func check_cycle(world:Node3D,low:bool)->bool:
	var previous_fog:=Color()
	var previous_axis:=Vector3.ZERO
	var daylight_range:=Vector2(INF,-INF)
	var night_shadows:=0
	for second in range(0,3601,5):
		set_time(world,Clock.CYCLE_SECONDS+second)
		var fog:Color=world.region_env.fog_light_color
		var axis:Vector3=world.day_cycle.sun_direction
		var daylight:float=world.day_cycle.daylight
		daylight_range=Vector2(minf(daylight_range.x,daylight),maxf(daylight_range.y,daylight))
		night_shadows+=int(axis.y<-.35 and world.region_sun.shadow_enabled)
		if second>0 and (axis.distance_to(previous_axis)>.035 or absf(fog.get_luminance()-previous_fog.get_luminance())>.10):
			push_error("N7 descontinuidade no ciclo em %d s"%second)
			return false
		previous_fog=fog
		previous_axis=axis
	if daylight_range.x>.01 or daylight_range.y<.99 or (night_shadows==0)!=low:
		push_error("N7 fases de luz ou sombras lunares fora do esperado")
		return false
	return true

func survey(world:Node3D,low:bool,rendered:bool,folder:String)->bool:
	var mode:="leve" if low else "normal"
	var signatures:Dictionary={}
	for pass_index in 2:
		var load_steps:=PackedFloat64Array()
		var worst_step:=0.0
		var worst_station:=""
		var frame_times:=PackedFloat64Array()
		var outside:Vector2=Stations[-1][1]
		world.update_visual_cells(outside if pass_index==0 else Stations[0][1],true)
		for i in Stations.size():
			var station:Array=Stations[i if pass_index==0 else Stations.size()-1-i]
			var at:Vector2=station[1]
			var key:Vector2i=world.visual_cell_key(at)
			var previous_root:Node3D=world.visual_cell_roots.get(key)
			world.map_id=station[0]
			world.shoreline.focus(at)
			var data:Dictionary=world.visual_cells.get(key,{})
			if data.is_empty():
				push_error("N7 célula ausente em "+station[0])
				return false
			var expected:int=data["surfaces"].size()+data["props"].size()+4
			for frame in 300:
				var begin:=Time.get_ticks_usec()
				world.finish_cell_asset_requests()
				world.update_visual_cells(at)
				var step_ms:=(Time.get_ticks_usec()-begin)/1000.0
				load_steps.append(step_ms)
				if step_ms>worst_step:
					worst_step=step_ms
					worst_station=station[0]
				await process_frame
				if int(world.visual_cell_progress.get(key,0))==expected:break
			var cell:Node3D=world.visual_cell_roots.get(key)
			if cell==null or int(world.visual_cell_progress.get(key,0))!=expected or (i>0 and previous_root!=null):
				push_error("N7 célula indisponível ou não recarregada em "+station[0])
				return false
			var signature:=[world.visual_cell_progress[key],cell.get_child_count(),world.ground_at(at)]
			if pass_index==0:signatures[key]=signature
			elif signatures[key]!=signature:
				push_error("N7 célula mudou após recarga em "+station[0])
				return false
			if rendered:
				var eye:=Vector3(at.x,world.ground_at(at)+2.6,at.y)
				var forward:Vector2=station[2]
				world.camera.look_at_from_position(eye,eye+Vector3(forward.x,.05,forward.y))
				set_time(world,Clock.CYCLE_SECONDS+float(station[3])*150.0)
				for frame in 30:
					var frame_begin:=Time.get_ticks_usec()
					world.coastal_reflection.update_reflection(world.camera,1.0/60.0,not low)
					await process_frame
					await RenderingServer.frame_post_draw
					if frame>=6:frame_times.append((Time.get_ticks_usec()-frame_begin)/1000.0)
				if pass_index==0 and not folder.is_empty():
					var file:=folder.path_join("%s-%s.jpg"%[station[0],mode])
					if root.get_texture().get_image().save_jpg(file,.9)!=OK:return false
			else:
				await process_frame
		print("N7 %s percurso=%d streaming amostras=%d p95_ms=%.2f p99_ms=%.2f máximo_ms=%.2f região=%s memória_mib=%.1f"%[
			mode,pass_index+1,load_steps.size(),percentile(load_steps,.95),percentile(load_steps,.99),
			worst_step,worst_station,OS.get_static_memory_usage()/1048576.0])
		if rendered:
			print("N7 %s percurso=%d quadro p95_ms=%.2f p99_ms=%.2f"%[
				mode,pass_index+1,percentile(frame_times,.95),percentile(frame_times,.99)])
	return true

func percentile(values:PackedFloat64Array,fraction:float)->float:
	values.sort()
	return values[ceili(values.size()*fraction)-1]
