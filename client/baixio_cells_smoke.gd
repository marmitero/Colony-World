extends SceneTree

const Bravamar=preload("res://world/bravamar.gd")

func _initialize()->void:
	call_deferred("run")

func run()->void:
	var world:=Bravamar.new()
	root.add_child(world)
	world.set_process(false)
	await process_frame
	var bridge:=Vector2(-312,-25)
	var far_bank:=Vector2(-322,-90)
	var bridge_cell:=world.visual_cell_key(bridge)
	var bank_cell:=world.visual_cell_key(far_bank)
	var ok:bool=world.visual_cells.size()>1 and world.visual_cell_roots.is_empty()
	var static_count:int=world.collision_count
	var distant_ground:=world.public_root.get_node_or_null("baixio_floor_distant") as MeshInstance3D
	var distant_creek:=world.public_root.get_node_or_null("baixio_riacho") as MeshInstance3D
	ok=ok and distant_ground!=null and distant_creek!=null
	ok=ok and world.region_env.fog_enabled and world.region_env.fog_light_color==world.region_env.background_color
	world.update_visual_cells(bridge,true)
	ok=ok and world.visual_cell_roots.has(bridge_cell) and not world.visual_cell_roots.has(bank_cell)
	world.update_visual_cells(far_bank,true)
	ok=ok and world.visual_cell_roots.has(bank_cell) and world.visual_cell_roots.has(bridge_cell)
	var north:=Vector2(-300,-430)
	var north_cell:=world.visual_cell_key(north)
	world.update_visual_cells(north,true)
	ok=ok and world.region_at(north.x,north.y)=="baixio"
	ok=ok and world.region_at(-410,-120)!="baixio" and world.region_at(-345,-31)=="forjaponte"
	ok=ok and world.visual_cell_roots.has(north_cell) and not world.visual_cell_roots.has(bridge_cell)
	ok=ok and world.visual_cell_roots.size()<world.visual_cells.size()
	world.update_visual_cells(Vector2.ZERO)
	ok=ok and not world.visual_cell_roots.has(north_cell) and not world.visual_cell_roots.has(bridge_cell)
	ok=ok and world.visual_cell_roots.has(world.visual_cell_key(Vector2.ZERO))
	ok=ok and is_instance_valid(distant_ground) and is_instance_valid(distant_creek)
	for floor_name in ["forest_forest_floor","prado_floor","rust_floor","corredor_floor","forjaponte_floor","encosta_0_floor","muralha_0_floor"]:
		ok=ok and world.public_root.has_node(floor_name+"_distant")
	world.update_visual_cells(Vector2(-48,-3),true)
	ok=ok and world.visual_cell_roots.has(world.visual_cell_key(Vector2(-58,-3)))
	ok=ok and world.visual_cell_roots.has(world.visual_cell_key(Vector2(-37,-3)))
	ok=ok and world.public_root.has_node("recanto_0_floor_distant") and world.anchors.has("recanto_prospectora")
	ok=ok and world.region_at(46,-3)=="bravamar" and world.region_at(48,-3)=="recanto"
	ok=ok and world.region_at(447.4,-3)=="recanto" and world.region_at(447.5,-3)=="ferrugem"
	world.update_visual_cells(Vector2(447,-3),true)
	ok=ok and world.visual_cell_roots.has(world.visual_cell_key(Vector2(450,-3)))
	ok=ok and world.visual_cell_roots.has(world.visual_cell_key(Vector2(437,-3)))
	ok=ok and world.anchors.has("encosta_inspetora") and world.anchors.has("encosta_vigia") and world.anchors.has("muralha_sentinela")
	ok=ok and world.region_at(-401,-40)=="forjaponte" and world.region_at(-403,-40)=="encosta"
	ok=ok and world.region_at(-801.9,-40)=="encosta" and world.region_at(-802.1,-40)=="muralha"
	world.update_visual_cells(Vector2(-801,-40),true)
	ok=ok and world.visual_cell_roots.has(world.visual_cell_key(Vector2(-780,-40)))
	ok=ok and world.visual_cell_roots.has(world.visual_cell_key(Vector2(-840,-40)))
	world.apply_combat({"mobs_complete":true,"mobs":[{"id":"creature_004","hp":10,"max_hp":10,"event":0,"state":"idle","x":-60,"z":-3,"species":"slime","name":"Teste","level":1}]})
	ok=ok and world.mob_states.has("creature_004") and world.mob_nodes["creature_004"].visible
	world.apply_combat({"hp":100})
	ok=ok and world.mob_states.has("creature_004")
	world.apply_combat({"mobs_complete":true})
	ok=ok and world.mob_states.is_empty() and not world.mob_nodes["creature_004"].visible
	world.apply_gather({"nodes_complete":true,"nodes":[{"id":"resource_023","name":"Teste","charges":0,"capacity":6,"remaining_ms":1000}]})
	ok=ok and world.resource_depleted["resource_023"].visible
	world.apply_gather({"event":1})
	ok=ok and world.resource_states.has("resource_023")
	world.apply_gather({"nodes_complete":true})
	ok=ok and world.resource_states.is_empty() and not world.resource_depleted["resource_023"].visible
	world.show_instance("test_horizon")
	ok=ok and world.region_env.fog_enabled and not world.public_root.visible and world.residence_root.visible
	world.show_instance("")
	ok=ok and world.region_env.fog_enabled and world.public_root.visible
	for frame in range(240):
		world.finish_cell_asset_requests()
		world.update_visual_cells(bridge)
		if world.visual_cell_progress.get(bridge_cell,0)==world.visual_cells[bridge_cell]["surfaces"].size()+world.visual_cells[bridge_cell]["props"].size()+4:
			break
		await create_timer(.004).timeout
	ok=ok and world.visual_cell_roots.has(bridge_cell)
	ok=ok and world.visual_cell_progress.get(bridge_cell,0)==world.visual_cells[bridge_cell]["surfaces"].size()+world.visual_cells[bridge_cell]["props"].size()+4
	ok=ok and world.collision_count==static_count and world.anchors.has("baixio_guarda")
	world.player=CharacterBody3D.new()
	world.add_child(world.player)
	world.setup_pilot_dust()
	world.set_low_effects(true)
	ok=ok and not world.pilot_dust.emitting and not world.pilot_dust.visible
	ok=ok and is_equal_approx(world.region_sun.directional_shadow_max_distance,35.0)
	world.set_low_effects(false)
	ok=ok and world.pilot_dust.visible and is_equal_approx(world.region_sun.directional_shadow_max_distance,85.0)
	world.queue_free()
	await process_frame
	if ok:print("CW_BAIXIO_CELLS_OK")
	else:push_error("CW_BAIXIO_CELLS_FAILED")
	quit(0 if ok else 1)
