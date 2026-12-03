extends SceneTree

const Village=preload("res://world/bravamar.gd")
const ROUTE:Array[Vector2]=[
	Vector2(-285,-16),Vector2(-298,-25),Vector2(-298,-89),
	Vector2(-300,-120),Vector2(-321,-151),Vector2(-346,-184),
	Vector2(-381,-212),Vector2(-418,-249),Vector2(-430,-286),
]

func _initialize()->void:
	call_deferred("run")

func percentile(samples:Array[float],q:float)->float:
	return samples[clampi(ceili(samples.size()*q)-1,0,samples.size()-1)]

func run()->void:
	var args:=OS.get_cmdline_user_args()
	var qa:=args.has("--qa")
	var low:=args.has("--low")
	var scene_start:=Time.get_ticks_usec()
	var world:=Village.new()
	root.add_child(world)
	world.set_process(false)
	world.set_camera_mode(1)
	world.set_low_effects(low)
	world.azimuth=0
	var samples:Array[float]=[]
	var peak_cells:=0
	var peak_memory:=0.0
	var peak_video:=0.0
	var peak_draw_calls:=0.0
	var distance:=0.0
	var rendered:=DisplayServer.get_name()!="headless"
	var previous:=Time.get_ticks_usec()
	var scene_ms:=(previous-scene_start)/1000.0
	for i in range(1,ROUTE.size()):
		var from:=ROUTE[i-1]
		var to:=ROUTE[i]
		var leg:=from.distance_to(to)
		distance+=leg
		var progress:=0.0
		while progress<leg:
			var point:=from.lerp(to,progress/leg)
			world.focus=Vector3(point.x,world.ground_at(point),point.y)
			world.update_camera()
			world.finish_cell_asset_requests()
			world.update_visual_cells(point)
			await process_frame
			var now:=Time.get_ticks_usec()
			var elapsed_ms:=(now-previous)/1000.0
			previous=now
			samples.append(elapsed_ms)
			peak_cells=maxi(peak_cells,world.visual_cell_roots.size())
			peak_memory=maxf(peak_memory,Performance.get_monitor(Performance.MEMORY_STATIC))
			peak_video=maxf(peak_video,Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))
			peak_draw_calls=maxf(peak_draw_calls,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			progress+=4.0 if qa else maxf(.001,elapsed_ms*.006)
	samples.sort()
	var report:Dictionary={
		"mode":"rendered" if rendered else "headless",
		"qa":qa,"profile":"low" if low else "standard","distance_m":distance,
		"engine":Engine.get_version_info()["string"],"os":OS.get_name(),
		"adapter":RenderingServer.get_video_adapter_name(),
		"viewport":str(root.size),
		"scene_ms":scene_ms,"samples":samples.size(),"peak_cells":peak_cells,
		"p50_ms":percentile(samples,.5),"p95_ms":percentile(samples,.95),
		"p99_ms":percentile(samples,.99),"max_ms":samples[-1],
		"godot_static_bytes_peak":peak_memory,
		"video_bytes_peak":peak_video,"draw_calls_peak":peak_draw_calls,
	}
	print("CW_P113_PROFILE ",JSON.stringify(report))
	var last:=ROUTE[-1]
	var ok:=world.visual_cell_roots.has(world.visual_cell_key(last)) and peak_cells<world.visual_cells.size()
	world.queue_free()
	await process_frame
	quit(0 if ok else 1)
