extends SceneTree
## Headless integration test only. Run with --script res://auth_smoke.gd.
func _initialize() -> void:
	call_deferred("run")

func wait_for_idle(app: Node) -> bool:
	for i in range(100):
		await create_timer(.1).timeout
		if app.pending=="":return true
	return false

func fail(message: String) -> void:
	push_error("P07_SMOKE_FAIL "+message)
	quit(1)

func run() -> void:
	var app = load("res://main.tscn").instantiate()
	root.add_child(app)
	if not await wait_for_idle(app) or not app.online:
		fail("health");return
	app.toggle_mode()
	app.email.text="ui-fixture@example.test"
	app.password.text="test-only-password-123"
	app.confirm_password.text="different-password"
	app.submit_auth()
	if app.feedback.text!="As senhas não coincidem.":
		fail("confirmation");return
	app.confirm_password.text="test-only-password-123"
	app.submit_auth()
	if not await wait_for_idle(app) or app.mode!="login":
		fail("register");return
	app.password.text="incorrect-password"
	app.submit_auth()
	if not await wait_for_idle(app) or app.feedback.text!="E-mail ou senha inválidos.":
		fail("bad login");return
	app.password.text="test-only-password-123"
	app.submit_auth()
	if not await wait_for_idle(app) or app.session_token=="" or not app.signed_in.visible:
		fail("login and me");return
	var screen=app.character_screen
	if not is_instance_valid(screen) or screen.slots.size()!=5:
		fail("roster");return
	for slot in range(1,6):
		screen.focus(slot)
		screen.name_field.text="Viajante"+str(slot)
		screen.body_choice.select(slot%2)
		screen.outfit_choice.select(slot%3)
		screen.create_character()
		if not await wait_for_idle(app) or not screen.slots[slot-1] is Dictionary:
			fail("create slot "+str(slot));return
	screen.focus(3)
	screen.change("select")
	if not await wait_for_idle(app) or screen.selected_id!=screen.slots[2].get("id"):
		fail("select");return
	if not screen.enter_world.visible:
		fail("selected preview button");return
	screen.begin_edit()
	screen.hair_choice.select(2)
	screen.hair_color_choice.select(2)
	screen.skin_choice.select(1)
	screen.face_choice.select(1)
	screen.create_character()
	if not await wait_for_idle(app) or screen.slots[2]["appearance"].get("hair")!="swept":
		fail("appearance");return
	app.open_world_preview(screen.slots[2])
	if not await wait_for_idle(app):
		fail("world state");return
	await process_frame
	var world=app.world_preview
	var prior_mode:int=app.camera_mode
	app.set_camera_preference(0)
	if not is_instance_valid(world) or world.village.anchors.size()!=12 or world.village.layout["exits"].size()!=2:
		fail("world anchors and exits");return
	if world.village.instances!=world.village.layout["placements"].size()+1 or world.village.collision_count!=126:
		fail("world instances");return
	world.village.set_focus(Vector3(0,0,-1),24)
	var wheel:=InputEventMouseButton.new()
	wheel.button_index=MOUSE_BUTTON_WHEEL_UP
	wheel.pressed=true
	Input.parse_input_event(wheel)
	await process_frame
	if world.village.zoom!=22.0:
		fail("camera wheel");return
	var angle:float=world.village.azimuth
	var rotate:=InputEventKey.new()
	rotate.keycode=KEY_Q
	rotate.pressed=true
	Input.parse_input_event(rotate)
	await process_frame
	if world.village.azimuth!=angle-15:
		fail("camera rotate");return
	var player=world.village.player
	if not is_instance_valid(player) or not player.walkable(Vector2(0,13.8)) or player.walkable(Vector2(0,50)):
		fail("collision geometry");return
	var initial:Vector2=player.authority
	player.test_direction=Vector2(0,-1)
	await create_timer(1.2).timeout
	if player.received<3 or player.authority.distance_to(initial)<1.0 or player.walk_clip!="Walk":
		fail("server movement");return
	var shift:=InputEventKey.new()
	shift.physical_keycode=KEY_SHIFT
	shift.pressed=true
	Input.parse_input_event(shift)
	await create_timer(.4).timeout
	if player.walk_clip!="Run":
		fail("run animation");return
	shift.pressed=false
	Input.parse_input_event(shift)
	player.test_direction=Vector2.ZERO
	await create_timer(.35).timeout
	if player.walk_clip!="Idle" or Vector2(player.position.x,player.position.z).distance_to(player.authority)>.1:
		fail("idle reconciliation");return
	var f5:=InputEventKey.new()
	f5.keycode=KEY_F5
	f5.pressed=true
	Input.parse_input_event(f5)
	await process_frame
	if world.village.camera_mode!=1 or world.village.camera.projection!=Camera3D.PROJECTION_PERSPECTIVE or not player.visual.visible:
		fail("third person");return
	var stored_focus:Vector3=world.village.focus
	var stored_angle:float=world.village.azimuth
	world.village.focus=Vector3(0,0,-16)
	world.village.azimuth=180
	world.village.update_camera()
	if world.village.camera.position.distance_to(Vector3(0,1.35,-16))>=5.4:
		fail("third person obstruction");return
	world.village.focus=stored_focus
	world.village.azimuth=stored_angle
	var third_start:Vector2=player.authority
	player.test_direction=Vector2(1,0)
	await create_timer(.5).timeout
	player.test_direction=Vector2.ZERO
	if player.authority.distance_to(third_start)<.2:
		fail("third person movement");return
	Input.parse_input_event(f5)
	await process_frame
	if world.village.camera_mode!=2 or player.visual.visible or world.village.camera.position.distance_to(player.position+Vector3(0,1.55,0))>.1:
		fail("first person");return
	var first_start:Vector2=player.authority
	player.test_direction=Vector2(-1,0)
	await create_timer(.5).timeout
	player.test_direction=Vector2.ZERO
	if player.authority.distance_to(first_start)<.2:
		fail("first person movement");return
	if world.camera_choice.selected!=2 or app.camera_mode!=2:
		fail("camera preference");return
	var cfg:=ConfigFile.new()
	if cfg.load("user://settings.cfg")!=OK or cfg.get_value("gameplay","camera_mode")!=2:
		fail("camera persistence");return
	world.camera_choice.select(0)
	world.camera_choice.item_selected.emit(0)
	await process_frame
	if world.village.camera_mode!=0 or not player.visual.visible or world.village.camera.projection!=Camera3D.PROJECTION_ORTHOGONAL:
		fail("settings camera");return
	app.set_camera_preference(prior_mode)
	print("CW_CAMERA_MODES_OK")
	# Walk to Maia using real movement ticks; never teleport.
	for i in range(65):
		if world.village.nearest_npc()=="maia":break
		player.test_direction=(Vector2(0,-8.6)-player.authority).normalized()
		await create_timer(.2).timeout
	player.test_direction=Vector2.ZERO
	await create_timer(.2).timeout
	if world.village.nearest_npc()!="maia":
		fail("approach Maia "+str(player.authority));return
	var e:=InputEventKey.new()
	e.keycode=KEY_E
	e.pressed=true
	Input.parse_input_event(e)
	for i in range(50):
		await create_timer(.1).timeout
		if world.dialog_panel.visible:break
	if not world.dialog_panel.visible or world.quest["progress"]["phase"]!="not_started":
		fail("dialogue");return
	world.interact("maia","accept")
	for i in range(50):
		await create_timer(.1).timeout
		if not world.quest_busy:break
	if world.quest["progress"]["phase"]!="arrival_visit" or world.quest["targets"]!=["oren"]:
		fail("accept");return
	world.close_dialog()
	world.toggle_journal()
	if not world.journal_panel.visible or not player.interaction_locked:
		fail("journal");return
	world.toggle_journal()
	if player.interaction_locked:
		fail("journal release");return
	# Cross town on confirmed movement ticks and use both portal directions.
	for waypoint in [Vector2(0,-8),Vector2(-31,-4),Vector2(-42.8,-3)]:
		for i in range(100):
			if player.authority.distance_to(waypoint)<.55:break
			player.test_direction=(waypoint-player.authority).normalized()
			await create_timer(.12).timeout
		player.test_direction=Vector2.ZERO
		if player.authority.distance_to(waypoint)>1:
			fail("route "+str(player.authority));return
	if world.village.portal_distance("bosque")>4.1:
		fail("west gate");return
	# Move through the highlighted portal without using E.
	player.test_direction=Vector2(-1,0)
	for i in range(100):
		await create_timer(.1).timeout
		if is_instance_valid(app.world_preview) and app.world_preview.village.map_id=="bosque":break
	world=app.world_preview
	if not is_instance_valid(world) or world.village.map_id!="bosque":
		fail("enter forest");return
	player=world.village.player
	if not world.village.camera.is_current() or world.village.instances!=334 or world.village.collision_count!=156:
		fail("destination scene/camera");return
	var before:Vector2=player.authority
	player.test_direction=Vector2(-1,0)
	await create_timer(1.5).timeout
	player.test_direction=Vector2.ZERO
	await create_timer(.25).timeout
	if player.authority.x>=before.x-3:
		fail("forest inward traversal");return
	if player.zone!="safe" or world.village.anchors.size()!=0 or player.walkable(Vector2(-22.5,22)) or player.walkable(Vector2(0,46)):
		fail("forest bounds");return
	world.village.set_camera_mode(1)
	world.village.set_camera_mode(2)
	world.village.set_camera_mode(0)
	for i in range(100):
		if player.authority.x>=40.15:break
		player.test_direction=Vector2(1,0)
		await create_timer(.1).timeout
	player.test_direction=Vector2.ZERO
	await create_timer(.2).timeout
	if not is_instance_valid(world) or world.travel_pending or world.village.near_portal()!="bravamar":
		fail("forest gate");return
	# Return uses the explicit E action.
	var return_key:=InputEventKey.new()
	return_key.keycode=KEY_E
	return_key.pressed=true
	Input.parse_input_event(return_key)
	for i in range(100):
		await create_timer(.1).timeout
		if is_instance_valid(app.world_preview) and app.world_preview.village.map_id=="bravamar":break
	world=app.world_preview
	if not is_instance_valid(world) or world.village.map_id!="bravamar":
		fail("return city");return
	print("CW_P07_PORTALS_OK")
	world.village.toggle_markers()
	app.close_world_preview()
	await process_frame
	if not screen.visible or app.world_preview!=null:
		fail("return to selection");return
	screen.focus(5)
	screen.change("delete")
	if not await wait_for_idle(app) or not screen.slots[4].has("delete_at"):
		fail("delete schedule");return
	screen.change("cancel_delete")
	if not await wait_for_idle(app) or screen.slots[4].has("delete_at"):
		fail("cancel");return
	app.logout()
	if not await wait_for_idle(app) or app.session_token!="" or not app.auth_form.visible:
		fail("logout");return
	print("CW_P07_UI_EXPLORATION_OK")
	app.sound.stop()
	app.ambience.stop()
	app.click_sound.stop()
	await create_timer(.2).timeout
	app.queue_free()
	await process_frame
	await process_frame
	quit(0)
