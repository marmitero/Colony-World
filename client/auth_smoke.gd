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
	push_error("P11_SMOKE_FAIL "+message)
	quit(1)

func run() -> void:
	root.size=Vector2i(1100,650)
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
	app.remember_checkbox.set_pressed_no_signal(true)
	app.password.text="incorrect-password"
	app.submit_auth()
	if not await wait_for_idle(app) or app.feedback.text!="E-mail ou senha inválidos.":
		fail("bad login");return
	if not app.remembered_login.is_empty():fail("invalid credentials remembered");return
	app.password.text="test-only-password-123"
	app.submit_auth()
	if not await wait_for_idle(app) or app.session_token=="" or not app.signed_in.visible:
		fail("login and me");return
	if app.remembered_login.get("email")!="ui-fixture@example.test":fail("remember successful login");return
	if OS.get_name()=="Windows":
		var saved:=FileAccess.get_file_as_string("user://remember-login.dat")
		if saved.is_empty() or saved.contains("test-only-password-123") or saved.contains("ui-fixture@example.test"):
			fail("unprotected or missing remembered credentials");return
		if app.RememberLogin.load_saved(app.config).get("password")!="test-only-password-123":
			fail("cannot recover protected credentials");return
	elif app.remembered_login.has("password") or FileAccess.get_file_as_string("user://settings.cfg").contains("test-only-password-123"):
		fail("remembered password on unsupported platform");return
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
	if not is_instance_valid(world) or world.village.layout["exits"].size()!=2:
		fail("world exits");return
	for id in ["oren","baixio_guarda","forja_cartografo"]:
		if not world.village.anchors.has(id):fail("missing NPC "+id);return
	if world.village.instances!=world.village.layout["placements"].size() or world.village.collision_count<=0:
		fail("world instances");return
	await process_frame
	await process_frame
	var view_size:Vector2=world.size
	var loc_rect:Rect2=world.location_hud.get_global_rect()
	var action_rect:Rect2=world.action_hud.get_global_rect()
	print("CW_HUD_RECTS viewport=",view_size," location=",loc_rect," action=",action_rect)
	if loc_rect.size.x>420 or loc_rect.size.y>80 or action_rect.size.y>130 or action_rect.size.x>780:
		fail("HUD not compact");return
	for rect in [loc_rect,action_rect]:
		if not Rect2(Vector2.ZERO,view_size).encloses(rect):fail("HUD outside viewport "+str(rect));return
	var left:Rect2=world.hp_bar.get_global_rect()
	var right:Rect2=world.mana_orb.get_global_rect()
	var xp:Rect2=world.xp_bar.get_global_rect()
	var skills:Rect2=world.combat_row.get_global_rect()
	if left.end.x>xp.position.x or right.position.x<xp.end.x or xp.end.y>skills.position.y or not action_rect.encloses(left) or not action_rect.encloses(right):
		fail("orb HUD layout");return
	if world.hp_bar.fill_mode!=TextureProgressBar.FILL_BOTTOM_TO_TOP or world.mana_orb.fill_mode!=TextureProgressBar.FILL_BOTTOM_TO_TOP:
		fail("orb fill");return
	var energy:Rect2=world.energy_bar.get_global_rect()
	if xp.end.y>energy.position.y or energy.end.y>skills.position.y or not xp.encloses(world.xp_text.get_global_rect()) or not energy.encloses(world.energy_text.get_global_rect()):
		fail("centered meters");return
	if world.hotbar_slots.size()!=10 or world.combat_row.get_child_count()!=10 or world.hotbar_bindings[0]!="skill:basic":fail("ten slots");return
	if world.village.player_marker.text.contains(".0") or not world.village.player_marker.text.contains("Nv. "):fail("integer nameplate");return
	world.assign_hotbar(0,"skill:cut")
	if world.hotbar_bindings[0]!="skill:basic":fail("locked slot");return
	world.assign_hotbar(9,"skill:cut")
	if world.hotbar_bindings[9]!="skill:cut":fail("slot 0 binding");return
	world.drop_hotbar(8,"skill:cut",9)
	if world.hotbar_bindings[8]!="skill:cut" or world.hotbar_bindings[9]!="":fail("slot swap");return
	world.assign_hotbar(8,"")
	world.configure_hotbar(9)
	if not world.hotbar_menu_bindings.has("skill:cut") or not world.hotbar_menu_bindings.has("item:potion_health"):fail("hotbar catalogue");return
	world.hotbar_menu.hide()
	if app.config.get_value(world.hotbar_section(),"bindings",[])[0]!="skill:basic":fail("hotbar persisted");return
	print("CW_P176_HOTBAR_OK")
	print("CW_P174_ORB_HUD_OK")
	if world.settings_panel.visible or world.status.visible:
		fail("city HUD clutter");return
	if world.is_hud_point(view_size*.5) or not world.is_hud_point(left.get_center()):
		fail("HUD click exclusion");return
	var region:Rect2=world.region_title.get_global_rect()
	var zone:Rect2=world.zone_label.get_global_rect()
	if region.end.x>zone.position.x or absf(region.get_center().y-zone.get_center().y)>1 or not loc_rect.encloses(region) or not loc_rect.encloses(zone) or absf((region.position.x+zone.end.x)*.5-loc_rect.get_center().x)>2:
		fail("location bar alignment");return
	if not world.location_hud.find_children("*","Button",true,false).is_empty():fail("visible menu button");return
	var menu_esc:=InputEventKey.new()
	menu_esc.keycode=KEY_ESCAPE
	menu_esc.pressed=true
	world._input(menu_esc)
	await process_frame
	if not world.settings_panel.visible:fail("menu");return
	world._input(menu_esc)
	if world.settings_panel.visible:fail("menu close");return
	world.toggle_inventory()
	world._input(menu_esc)
	if world.inventory_panel.visible or world.settings_panel.visible:fail("escape inventory priority");return
	world.toggle_attributes()
	world._input(menu_esc)
	if world.attribute_panel.visible or world.settings_panel.visible:fail("escape attributes priority");return
	world.toggle_journal()
	world._input(menu_esc)
	if world.journal_panel.visible or world.settings_panel.visible:fail("escape journal priority");return
	print("CW_LOCATION_ESC_OK")
	world.notify_hud("Teste de aviso",80)
	await create_timer(.2).timeout
	if world.combat_feedback.visible:fail("notice expiration");return
	print("CW_P09_CLEAN_HUD_OK")
	if world.activity_panel.visible or world.world_audio.region!="bravamar" or world.world_audio.voices.size()!=5:fail("polish initial state");return
	if not world.world_audio.channels[world.world_audio.active].playing:fail("regional soundtrack");return
	world.toggle_activity()
	await process_frame
	if not world.activity_panel.visible or not world.activity_text.text.contains("Bravamar"):fail("activity history");return
	world.toggle_activity()
	for i in range(20):world.record_activity("fixture "+str(i))
	if world.activity.size()!=16:fail("activity bound");return
	world.world_audio.configure(0.0,.5,.5,.5)
	if world.world_audio.master_gain!=0.0:fail("audio mute");return
	world.configure_audio()
	print("CW_P14_HUD_AUDIO_OK")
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
	if not is_instance_valid(player) or not is_instance_valid(player.weapon) or player.weapon.visible or not player.walkable(Vector2(0,13.8)) or player.walkable(Vector2(0,50)):
		fail("collision geometry");return
	# Open the actual inventory panel, verify 40 slots, and equip through its action.
	world.toggle_inventory()
	if not world.inventory_panel.visible or world.inventory_grid.get_child_count()!=40 or world.item_quantity("potion_health")!=2:
		fail("inventory starter");return
	world.inventory_selection="weapon_wood_sword"
	world.refresh_inventory()
	world.inventory_equip.pressed.emit()
	for i in range(40):
		await create_timer(.1).timeout
		if world.village.inventory["equipment"]["weapon"]=="":break
	if world.village.inventory["equipment"]["weapon"]!="":fail("unequip");return
	world.inventory_equip.pressed.emit()
	for i in range(40):
		await create_timer(.1).timeout
		if world.village.inventory["equipment"]["weapon"]=="weapon_wood_sword":break
	if world.village.inventory["equipment"]["weapon"]!="weapon_wood_sword":fail("equip");return
	world.toggle_inventory()
	var map_hud:Rect2=world.minimap_panel.get_global_rect()
	if not world.minimap_panel.visible or map_hud.position.y<loc_rect.end.y or not Rect2(Vector2.ZERO,view_size).encloses(map_hud):
		fail("minimap geometry");return
	var map_key:=InputEventKey.new()
	map_key.keycode=KEY_M
	map_key.pressed=true
	world._input(map_key)
	await process_frame
	if not world.map_panel.visible or not world.village.map_open:fail("M map");return
	var map:Control=world.big_map
	var zoom_event:=InputEventMouseButton.new()
	zoom_event.button_index=MOUSE_BUTTON_WHEEL_UP
	zoom_event.pressed=true
	zoom_event.position=map.size*.4
	var under_mouse:Vector2=map.world_of(zoom_event.position)
	map._gui_input(zoom_event)
	if map.zoom<=1 or map.world_of(zoom_event.position).distance_to(under_mouse)>.01:
		fail("cursor zoom");return
	var drag:=InputEventMouseButton.new()
	drag.button_index=MOUSE_BUTTON_RIGHT
	drag.pressed=true
	map._gui_input(drag)
	var move_map:=InputEventMouseMotion.new()
	move_map.relative=Vector2(30,15)
	var old_center:Vector2=map.center
	map._gui_input(move_map)
	drag.pressed=false
	map._gui_input(drag)
	if map.center.is_equal_approx(old_center):fail("map drag");return
	var map_start:Vector2=player.authority
	var goal:=Vector2(0,-7.0)
	var click:=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	click.position=map.screen_of(goal)
	map._gui_input(click)
	await process_frame
	if world.map_panel.visible or not player.auto_run or not player.target is Vector2:
		fail("click on map and automatic run");return
	await create_timer(.6).timeout
	if not player.running or player.authority.distance_to(map_start)<1.0:fail("running to map pin");return
	player.test_direction=Vector2(0,1)
	await create_timer(.25).timeout
	player.test_direction=Vector2.ZERO
	if player.target is Vector2 or player.auto_run:fail("manual movement should cancel destination");return
	var obstacle_start:=Vector2(-14,6)
	var obstacle_goal:=Vector2(-8,6)
	var path:PackedVector2Array=await player.ClickRoute.find(player,obstacle_start,obstacle_goal,player.route_request)
	if player.route_clear(obstacle_start,obstacle_goal) or path.size()<2 or not path[-1].is_equal_approx(obstacle_goal):
		fail("route around well "+str(path));return
	for point in path:
		if not player.route_clear(obstacle_start,point):fail("route intersects well");return
		obstacle_start=point
	print("CW_CLICK_MAP_OK")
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
	var collision:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://world/collision.json"))
	var well:Dictionary={}
	for box in collision["boxes"]:
		if box["id"]=="well":
			well=box
			break
	if well.is_empty():fail("camera fixture well missing");return
	world.village.focus=Vector3(well["x"],0,float(well["z"])-float(well["hz"])-2)
	world.village.azimuth=0
	world.village.update_camera()
	if world.village.camera.position.distance_to(world.village.focus+Vector3(0,1.35,0))>=5.4:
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
	# Walk to Maia using real movement ticks.
	var maia:Dictionary=world.village.npc_catalog["maia"]
	var maia_approach:=Vector2(maia["x"],float(maia["z"])+1.5)
	for i in range(65):
		if world.village.nearest_npc()=="maia":break
		player.test_direction=(maia_approach-player.authority).normalized()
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
	# Walk the same continuous world, without travel calls or scene replacement.
	var original_world=world
	var original_camera=world.village.camera
	var original_player=player
	for waypoint in [Vector2(0,-8),Vector2(-18,-3),Vector2(-31,-3),Vector2(-43,-3),Vector2(-60,-3),Vector2(-43,-3)]:
		var prev:Vector2=player.authority
		for i in range(140):
			if player.authority.distance_to(waypoint)<.55:break
			player.test_direction=(waypoint-player.authority).normalized()
			await create_timer(.1).timeout
			if player.authority.distance_to(prev)>1.6:
				fail("discontinuous movement");return
			prev=player.authority
			if app.world_preview!=original_world or world.village.camera!=original_camera or world.village.player!=original_player:
				fail("scene changed");return
		player.test_direction=Vector2.ZERO
		if player.authority.distance_to(waypoint)>1:
			fail("route "+str(player.authority));return
		if waypoint.x==-43 and (world.village.map_id!="bravamar" or not world.region_title.text.begins_with("BRAVAMAR")):
			fail("city region");return
		if waypoint.x==-60:
			if world.village.map_id!="bosque" or not world.region_title.text.begins_with("BOSQUE") or player.zone!="safe" or player.walkable(Vector2(-117.5,19)):
				fail("forest region");return
			for mode in [1,2,0]:
				world.village.set_camera_mode(mode)
				await process_frame
				if not original_camera.is_current():fail("camera");return
	# Re-enter forest and engage from outside melee. One key press drives movement/hits.
	for waypoint in [Vector2(-60,-3)]:
		for i in range(100):
			if player.authority.distance_to(waypoint)<.6:break
			player.test_direction=(waypoint-player.authority).normalized()
			await create_timer(.1).timeout
		player.test_direction=Vector2.ZERO
		if player.authority.distance_to(waypoint)>1.2:fail("combat approach");return
	var saw_patrol:=false
	for m in world.village.mob_states.values():
		if m["state"]=="patrol":saw_patrol=true
	for i in range(30):
		if saw_patrol:break
		await create_timer(.1).timeout
		for m in world.village.mob_states.values():
			if m["state"]=="patrol":saw_patrol=true
	if not saw_patrol:fail("no creature routine");return
	# Cancel approach through normal movement, then restart the same target.
	world.village.select_mob("creature_004")
	var start:Vector2=player.authority
	var attack_key:=InputEventKey.new()
	attack_key.keycode=KEY_1
	attack_key.pressed=true
	world._input(attack_key)
	await create_timer(.75).timeout
	if player.auto_target=="" or player.authority.distance_to(start)<.3:fail("automatic approach");return
	player.test_direction=Vector2(1,0)
	await create_timer(.25).timeout
	player.test_direction=Vector2.ZERO
	if player.auto_target!="":fail("manual cancellation");return
	world.activate_hotbar(0)
	await create_timer(.25).timeout
	var esc:=InputEventKey.new()
	esc.keycode=KEY_ESCAPE
	esc.pressed=true
	Input.parse_input_event(esc)
	await process_frame
	if player.auto_target!="" or world.settings_panel.visible:fail("explicit cancellation");return
	for mob_id in ["creature_004","creature_005","creature_006"]:
		world.village.select_mob(mob_id)
		var attacks:int=world.village.combat["attack_event"]
		world.activate_hotbar(1 if mob_id=="creature_004" else 0)
		for i in range(180):
			await create_timer(.1).timeout
			if int(world.village.mob_states[mob_id]["hp"])<=0:break
			if player.dead:fail("unexpected defeat");return
			if player.auto_target=="":fail("auto interrupted "+mob_id);return
		if int(world.village.mob_states[mob_id]["hp"])>0 or int(world.village.combat["attack_event"])<attacks+2:fail("auto attack failed "+mob_id);return
		if player.auto_target!="":fail("auto should stop on kill");return
		if mob_id=="creature_004":
			if world.item_quantity("slime_essence")<1:fail("loot");return
			if int(world.village.combat["hp"])>=int(world.village.combat["max_hp"]):
				fail("potion fixture has no damage");return
			var old_heal:int=world.village.combat["heal_event"]
			world.activate_hotbar(2)
			for j in range(40):
				await create_timer(.1).timeout
				if int(world.village.combat["heal_event"])>old_heal:break
			if world.item_quantity("potion_health")!=1 or int(world.village.inventory["potion_cd_ms"])<=0 or int(world.village.combat["heal_event"])<=old_heal:
				fail("potion use");return
			world.activate_hotbar(2)
			await create_timer(.4).timeout
			if world.item_quantity("potion_health")!=1:fail("potion cooldown");return

	print("CW_P08_AUTO_COMBAT_OK")
	if int(world.village.combat["level"])<2 or int(world.village.combat["points"])<5:
		fail("level up "+str(world.village.combat));return
	world.toggle_attributes()
	if not world.attribute_panel.visible:fail("attributes panel");return
	world.attribute_buttons["strength"].pressed.emit()
	for i in range(30):
		await create_timer(.1).timeout
		if int(world.village.combat["attributes"]["strength"])==11:break
	if int(world.village.combat["attributes"]["strength"])!=11 or int(world.village.combat["points"])!=4:
		fail("attribute allocation");return
	world.toggle_attributes()
	print("CW_P08_COMBAT_LEVELUP_OK")
	if world.item_quantity("slime_essence")<3:fail("loot totals");return
	print("CW_P09_ITEMS_OK")
	# Approach an existing pine in the continuous world; no teleport.
	for waypoint in [Vector2(-68,5),Vector2(-60,-3),Vector2(-59.4,5)]:
		for i in range(120):
			if player.authority.distance_to(waypoint)<.55:break
			player.test_direction=(waypoint-player.authority).normalized()
			await create_timer(.1).timeout
		player.test_direction=Vector2.ZERO
		if player.authority.distance_to(waypoint)>1:fail("resource approach "+str(player.authority));return
	if world.village.nearest_resource()!="resource_023":fail("resource proximity "+world.village.nearest_resource());return
	var before:int=world.item_quantity("pine_log")
	world.start_gather(false)
	for i in range(100):
		await create_timer(.1).timeout
		if world.item_quantity("pine_log")>before:break
	if world.item_quantity("pine_log")<=before or int(world.village.gathering["xp"])!=8 or world.village.gathering["active"]!="":
		fail("manual gather");return
	before=world.item_quantity("pine_log")
	world.start_gather(true)
	for i in range(100):
		await create_timer(.1).timeout
		if world.item_quantity("pine_log")>before:break
	if world.item_quantity("pine_log")<=before or int(world.village.gathering["xp"])!=14 or world.village.gathering["active"]=="":
		fail("continuous gather");return
	player.cancel_gather()
	for i in range(30):
		await create_timer(.1).timeout
		if world.village.gathering["active"]=="":break
	if world.village.gathering["active"]!="" or int(world.village.resource_states["resource_023"]["charges"])!=4 or int(world.village.combat["level"])!=2:
		fail("gather cancellation/accounting");return
	print("CW_P10_GATHER_OK")
	if world.world_audio.region!="bosque" or world.world_audio.event_count<4:fail("regional audio and confirmed events");return
	print("CW_P14_BOSQUE_AUDIO_OK")
	# Walk from the Bosque through Bravamar to the new eastern region.
	for waypoint in [Vector2(-18,-2),Vector2(20,-3),Vector2(56,-4)]:
		for i in range(200):
			if player.authority.distance_to(waypoint)<.55:break
			player.test_direction=(waypoint-player.authority).normalized()
			await create_timer(.1).timeout
		player.test_direction=Vector2.ZERO
		if player.authority.distance_to(waypoint)>1.2:fail("east route "+str(player.authority));return
		if app.world_preview!=original_world or world.village.camera!=original_camera or world.village.player!=original_player:fail("east scene changed");return
	if world.village.map_id!="recanto" or not world.region_title.text.begins_with("RECANTO") or player.zone!="safe" or not world.village.anchors.has("recanto_prospectora"):
		fail("east region");return
	if world.world_audio.region!="recanto":fail("Recanto music");return
	for mode in [1,2,0]:
		world.village.set_camera_mode(mode)
		await process_frame
		if not original_camera.is_current():fail("east camera");return
	# return across the same seamless border
	for i in range(70):
		if player.authority.x<46:break
		player.test_direction=Vector2(-1,0)
		await create_timer(.12).timeout
	player.test_direction=Vector2.ZERO
	if world.village.map_id!="bravamar":fail("east return");return
	print("CW_P21_RECANTO_WORLD_OK")
	if world.world_audio.region!="bravamar":fail("return music");return
	print("CW_P14_REGION_AUDIO_OK")


	print("CW_P07_CONTINUOUS_WORLD_OK")
	world.village.toggle_markers()
	app.close_world_preview()
	if not await wait_for_idle(app):fail("leave timeout");return
	await process_frame
	if not screen.visible or app.world_preview!=null or int(screen.slots[2]["level"])!=2:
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
	if app.email.text!="ui-fixture@example.test":fail("remembered email after logout");return
	app.remember_checkbox.button_pressed=false
	if not app.remembered_login.is_empty() or FileAccess.file_exists("user://remember-login.dat") or app.config.has_section_key("login","email"):
		fail("forget login");return
	print("CW_REMEMBER_LOGIN_OK")
	print("CW_P11_UI_WORLD_OK")
	app.sound.stop()
	app.ambience.stop()
	app.click_sound.stop()
	await create_timer(.2).timeout
	app.queue_free()
	await process_frame
	await process_frame
	quit(0)
