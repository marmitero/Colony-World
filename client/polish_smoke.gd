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
	if world.village.instances!=929 or world.village.instances!=world.village.layout["placements"].size() or world.village.collision_count!=395:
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
	world._input(menu_esc)
	await process_frame
	await process_frame
	var menu_rect:Rect2=world.settings_panel.get_global_rect()
	print("CW_P14_SETTINGS_RECT ",menu_rect)
	if not Rect2(Vector2.ZERO,view_size).encloses(menu_rect):fail("settings out of viewport");return
	world._input(menu_esc)
	var original:float=float(app.config.get_value("audio","music",.55))
	world.set_audio_option("music",.20)
	if not is_equal_approx(world.world_audio.music_gain,.20) or not is_equal_approx(float(app.config.get_value("audio","music",0)),.20):fail("audio settings");return
	world.set_audio_option("music",original)
	var effects:int=world.world_audio.event_count
	world.reset_event_baseline({"combat":world.village.combat,"gather":world.village.gathering})
	world.update_status()
	if world.world_audio.event_count!=effects:fail("replay of audio events");return
	print("CW_P14_POLISH_LAYOUT_OK")
	app.close_world_preview()
	await create_timer(.3).timeout
	if not app.sound.playing:fail("menu music not resumed");return
	print("CW_P14_MENU_AUDIO_OK")
	app.logout()
	if not await wait_for_idle(app):fail("logout");return
	app.sound.stop()
	app.ambience.stop()
	app.click_sound.stop()
	await create_timer(.4).timeout
	app.queue_free()
	await process_frame
	await create_timer(.3).timeout
	quit(0)
