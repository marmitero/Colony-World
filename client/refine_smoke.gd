extends SceneTree
func _initialize()->void:call_deferred("run")
func fail(msg:String)->void:
	push_error("CW_P1_2_REFINE_FAIL "+msg)
	quit(1)
func idle(app:Node)->bool:
	for i in range(100):
		if app.pending=="":return true
		await create_timer(.1).timeout
	return false
func open_station(world:Node,id:String)->bool:
	for i in range(50):
		if not world.quest_busy:break
		await create_timer(.1).timeout
	world.interact(id)
	for i in range(50):
		if not world.quest_busy:break
		await create_timer(.1).timeout
	return world.dialog_panel.visible
func wait_active(world:Node,id:String)->bool:
	for i in range(50):
		if world.village.refining.get("active","")==id:return true
		await create_timer(.1).timeout
	return false
func batch(world:Node,id:String,item:String,qty:int,seconds:int)->bool:
	var button:Button=world.craft_buttons[id]
	if button.disabled:return false
	button.pressed.emit()
	if not await wait_active(world,id):return false
	var before:int=world.item_quantity(item)
	await create_timer(1).timeout
	if world.item_quantity(item)!=before:return false
	for i in range((seconds+4)*10):
		if world.village.refining.get("active","")=="" and world.item_quantity(item)==before+qty:return true
		await create_timer(.1).timeout
	return false
func run()->void:
	var app=load("res://main.tscn").instantiate()
	root.add_child(app)
	if not await idle(app) or not app.online:fail("health");return
	app.email.text="craft-fixture@example.test"
	app.password.text="fixture-only-password-123"
	app.submit_auth()
	if not await idle(app) or not is_instance_valid(app.character_screen):fail("login");return
	app.open_world_preview(app.character_screen.slots[0])
	if not await idle(app) or not is_instance_valid(app.world_preview):fail("world");return
	var world=app.world_preview
	if not await open_station(world,"dara") or world.craft_buttons.size()!=2:fail("sawmill");return
	world.craft_buttons["pine_plank_t1"].pressed.emit()
	if not await wait_active(world,"pine_plank_t1"):fail("start");return
	await create_timer(1).timeout
	world.refine_cancel.pressed.emit()
	for i in range(50):
		if world.village.refining.get("active","")=="":break
		await create_timer(.1).timeout
	if world.item_quantity("pine_log")!=5 or world.item_quantity("pine_plank")!=0:fail("cancel");return
	if not await batch(world,"pine_plank_t1","pine_plank",2,12):fail("planks");return
	if world.item_quantity("pine_log")!=2 or int(world.village.careers["collector"]["level"])!=10:fail("wood/XP");return
	if not await batch(world,"charcoal_t1","charcoal",2,12):fail("charcoal");return
	if world.item_quantity("pine_log")!=0:fail("wood balance");return
	print("CW_P1_2_SAWMILL_OK")
	world.close_dialog()
	await create_timer(.3).timeout
	var player=world.village.player
	var npc:Dictionary=world.village.npc_catalog["tovan"]
	var target:=Vector2(npc["x"],npc["z"])
	var route:PackedVector2Array=PackedVector2Array([Vector2(28,-11.5),Vector2(28,-9),Vector2(23.5,-9)])
	for point in route:
		for i in range(50):
			if player.authority.distance_to(point)<.25:break
			player.test_direction=(point-player.authority).normalized()
			if player.authority.distance_to(point)<.5:player.test_direction*=.5
			await create_timer(.1).timeout
		if player.authority.distance_to(point)>.65:fail("path waypoint "+str(point));return
	player.test_direction=Vector2.ZERO
	await create_timer(.4).timeout
	if player.authority.distance_to(target)>2.8:fail("forge approach "+str(player.authority));return
	if not await open_station(world,"tovan") or world.craft_buttons.size()!=2:fail("forge menu");return
	print("CW_P1_2_FORGE_DIALOG_RECT ",world.dialog_panel.get_global_rect())
	if not await batch(world,"copper_ingot_t1","copper_ingot",2,20):fail("copper");return
	if not await batch(world,"iron_ingot_t2","iron_ingot",2,23):fail("iron");return
	if world.item_quantity("charcoal")!=0 or world.item_quantity("copper_ore")!=0 or world.item_quantity("iron_ore")!=0 or int(world.village.careers["hunter"]["level"])!=1 or int(world.village.careers["preparer"]["xp"])!=0:fail("conservation/careers");return
	print("CW_P1_2_FORGE_OK")
	world.close_dialog()
	app.close_world_preview()
	await idle(app)
	app.logout()
	await idle(app)
	app.sound.stop();app.ambience.stop();app.click_sound.stop()
	await create_timer(.4).timeout
	app.queue_free()
	await create_timer(.3).timeout
	quit(0)
