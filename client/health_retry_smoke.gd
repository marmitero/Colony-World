extends SceneTree
func _initialize()->void:
	call_deferred("run")
func run()->void:
	var app=load("res://main.tscn").instantiate()
	root.add_child(app)
	for i in range(250):
		if app.online:break
		await create_timer(.1).timeout
	if not app.online or app.health_attempts<2 or app.retry_server.visible:
		push_error("CW_HEALTH_RETRY_FAIL");quit(1);return
	print("CW_HEALTH_RETRY_OK")
	app.mode="register"
	app.update_mode()
	app.email.text="health-retry@example.test"
	app.password.text="fixture-only-password-123"
	app.confirm_password.text=app.password.text
	app.submit_auth()
	for i in range(100):
		if app.pending=="":break
		await create_timer(.1).timeout
	if app.mode!="login":
		push_error("CW_HEALTH_REGISTER_FAIL");quit(1);return
	app.email.text="health-retry@example.test"
	app.password.text="fixture-only-password-123"
	app.submit_auth()
	for i in range(150):
		if is_instance_valid(app.character_screen):break
		await create_timer(.1).timeout
	if not is_instance_valid(app.character_screen):
		push_error("CW_HEALTH_LOGIN_FAIL");quit(1);return
	print("CW_HEALTH_LOGIN_OK")
	app.logout()
	for i in range(100):
		if app.pending=="":break
		await create_timer(.1).timeout
	app.sound.stop();app.ambience.stop();app.click_sound.stop()
	await create_timer(.2).timeout
	app.queue_free()
	await create_timer(.3).timeout
	quit()
