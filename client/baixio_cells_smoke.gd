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
	world.update_visual_cells(bridge,true)
	ok=ok and world.visual_cell_roots.has(bridge_cell) and not world.visual_cell_roots.has(bank_cell)
	world.update_visual_cells(far_bank,true)
	ok=ok and world.visual_cell_roots.has(bank_cell) and world.visual_cell_roots.has(bridge_cell)
	world.update_visual_cells(Vector2.ZERO)
	ok=ok and world.visual_cell_roots.is_empty()
	for frame in range(240):
		world.finish_cell_asset_requests()
		world.update_visual_cells(bridge)
		if world.visual_cell_progress.get(bridge_cell,0)==world.visual_cells[bridge_cell]["surfaces"].size()+world.visual_cells[bridge_cell]["props"].size():
			break
		await create_timer(.004).timeout
	ok=ok and world.visual_cell_roots.has(bridge_cell)
	ok=ok and world.visual_cell_progress.get(bridge_cell,0)==world.visual_cells[bridge_cell]["surfaces"].size()+world.visual_cells[bridge_cell]["props"].size()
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
