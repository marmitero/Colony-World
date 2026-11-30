extends SceneTree
func _initialize()->void:call_deferred("run")
func fail(msg:String)->void:
	push_error("CW_P14_BUILD_FAIL "+msg)
	quit(1)
func idle(app:Node)->bool:
	for i in range(100):
		if app.pending=="":return true
		await create_timer(.1).timeout
	return false
func wait_build(w:Node)->bool:
	for i in range(100):
		if not w.build_pending:return true
		await create_timer(.1).timeout
	return false
func run()->void:
	var app=load("res://main.tscn").instantiate()
	root.add_child(app)
	if not await idle(app) or not app.online:fail("health");return
	app.email.text="builder-owner@example.test"
	app.password.text="fixture-only-password-123"
	app.submit_auth()
	if not await idle(app) or not is_instance_valid(app.character_screen):fail("login");return
	app.open_world_preview(app.character_screen.slots[0])
	if not await idle(app) or not is_instance_valid(app.world_preview):fail("world");return
	var w=app.world_preview
	w.open_residence()
	for i in range(100):
		if not w.residence_pending:break
		await create_timer(.1).timeout
	var enter:Button=w.residence_body.get_child(0).get_child(1)
	enter.pressed.emit()
	for i in range(100):
		if not w.residence_pending:break
		await create_timer(.1).timeout
	if w.village.map_id!="residence":fail("enter");return
	w.open_construction()
	if not w.build_panel.visible or not is_instance_valid(w.village.building_preview):fail("preview");return
	for i in range(w.build_ids.size()):
		w.build_recipe.select(i)
		w.refresh_construction(true)
		if not is_instance_valid(w.village.building_preview):fail("recipe model");return
	var before:Vector2=w.village.player.authority
	w.village.player.test_direction=Vector2(1,0)
	await create_timer(.8).timeout
	w.village.player.test_direction=Vector2.ZERO
	await create_timer(.3).timeout
	if w.village.player.authority.distance_to(before)<1:fail("movement with build panel");return
	var idx:int=w.build_ids.find("fence")
	w.build_recipe.select(idx)
	w.rotate_construction()
	w.build_x.value=-5
	w.build_z.value=0
	w.refresh_construction(true)
	if w.build_confirm.disabled:fail("valid preview");return
	w.build_confirm.pressed.emit()
	if not await wait_build(w) or w.village.buildings.size()!=1 or w.item_quantity("pine_log")!=8:fail("place");return
	if int(w.village.buildings[0]["rotation"])!=90 or w.village.building_root.get_child_count()!=1:fail("rotation/model");return
	if int(w.village.careers["builder"]["xp"])!=25 or not w.build_confirm.disabled:fail("xp/overlap");return
	w.build_x.value=0
	w.build_z.value=11
	w.refresh_construction(true)
	if not w.build_confirm.disabled:fail("entrance");return
	w.select_building(int(w.village.buildings[0]["id"]))
	w.build_remove.pressed.emit()
	w.build_delete_dialog.confirmed.emit()
	w.build_delete_dialog.hide()
	if not await wait_build(w) or not w.village.buildings.is_empty() or w.item_quantity("pine_log")!=9:fail("dismantle");return
	if int(w.village.careers["builder"]["xp"])!=25:fail("dismantle xp");return
	w.build_x.value=-5
	w.build_z.value=0
	w.refresh_construction(true)
	w.build_confirm.pressed.emit()
	if not await wait_build(w) or w.village.buildings.size()!=1 or w.item_quantity("pine_log")!=7:fail("second placement");return
	w.close_construction()
	# Simulate the normal HTTP response from a prior server lacking the command.
	for i in range(50):
		if not w.village.player.busy:break
		await create_timer(.05).timeout
	w.village.player.request_action="/v1/world/dev/creative"
	w.village.player.on_response(HTTPRequest.RESULT_SUCCESS,404,PackedStringArray(),PackedByteArray())
	if not w.village.player.online or not is_instance_valid(app.world_preview):fail("missing command ended session");return
	print("CW_P141_MISSING_COMMAND_SESSION_OK")
	w.open_command()
	w.submit_command("/creative")
	for i in range(50):
		if w.village.player.creative:break
		await create_timer(.1).timeout
	if not w.village.player.creative:fail("creative toggle");return
	w.open_construction()
	w.build_recipe.select(w.build_ids.find("reinforced_house"))
	w.build_x.value=6
	w.build_z.value=-6
	w.refresh_construction(true)
	if w.build_confirm.disabled:fail("creative tier");return
	w.build_confirm.pressed.emit()
	if not await wait_build(w) or w.village.buildings.size()!=2 or w.item_quantity("pine_log")!=7:fail("creative place");return
	var house_id:int=w.village.buildings[-1]["id"]
	var fence_id:int=w.village.buildings[0]["id"]
	var point:Vector2=w.village.camera.unproject_position(Vector3(1006,1,-6))
	var picked:int=w.village.building_at_screen(point)
	if picked!=house_id:fail("direct camera pick "+str(picked));return
	w.select_building(picked)
	if w.build_selected_id!=house_id or not is_instance_valid(w.village.building_selection):fail("highlight");return
	w.begin_build_edit()
	w.build_x.value=8
	w.build_z.value=-7
	w.rotate_construction()
	if w.build_confirm.disabled:fail("edit valid");return
	w.build_confirm.pressed.emit()
	if not await wait_build(w):fail("edit pending");return
	var edited:Dictionary=w.village.building_by_id(house_id)
	if int(edited.get("x",0))!=8 or int(edited.get("z",0))!=-7 or int(edited.get("rotation",0))!=180 or not edited.get("creative",false):fail("edit transform/identity "+str(edited));return
	if w.item_quantity("pine_log")!=7 or int(w.village.careers["builder"]["xp"])!=50:fail("edit economy");return
	w.select_building(house_id)
	w.build_remove.pressed.emit()
	if not w.build_delete_dialog.visible:fail("confirmation");return
	w.build_delete_dialog.confirmed.emit()
	w.build_delete_dialog.hide()

	if not await wait_build(w) or w.village.buildings.size()!=1 or w.item_quantity("pine_plank")!=0 or int(w.village.buildings[0]["id"])!=fence_id:fail("remove selected not oldest");return
	print("CW_P142_EDITOR_SELECTION_OK")
	w.close_construction()
	w.open_command()
	w.submit_command("/creative")
	for i in range(50):
		if not w.village.player.creative:break
		await create_timer(.1).timeout
	if w.village.player.creative:fail("creative off");return
	print("CW_P14_BUILD_UI_OK")
	w.close_construction()
	app.close_world_preview()
	await idle(app)
	app.logout()
	await idle(app)
	app.sound.stop();app.ambience.stop();app.click_sound.stop()
	await create_timer(.2).timeout
	app.queue_free()
	await create_timer(.3).timeout
	quit(0)
