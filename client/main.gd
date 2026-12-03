extends Control
const RPGUI = preload("res://ui/rpg_ui.gd")
const BASE := "http://127.0.0.1:3000"
const Harbor = preload("res://harbor.gd")
const Characters = preload("res://character_screen.gd")
const WorldPreview = preload("res://world/world_screen.gd")
var world_preview:Control
var pending_world_character:Dictionary={}
var character_screen: Control
var login_margin: MarginContainer
var harbor: Node3D
var http: HTTPRequest
var sound: AudioStreamPlayer
var ambience: AudioStreamPlayer
var click_sound: AudioStreamPlayer
var email: LineEdit
const RememberLogin=preload("res://remember_login.gd")
var remember_checkbox:CheckBox
var remembered_login:Dictionary={}
var pending_login:Dictionary={}
var password: LineEdit
var confirm_password: LineEdit
var confirm_label: Label
var title: Label
var subtitle: Label
var feedback: Label
var status_label: Label
var submit: Button
var switch_mode: Button
var settings: Button
var auth_form: VBoxContainer
var signed_in: VBoxContainer
var account_label: Label
var settings_box: VBoxContainer
var volume: HSlider
var mode := "login"
var pending := ""
var session_token := ""
var online := false
var health_retry:Timer
var health_detail:=""
var health_attempts:=0
var retry_server:Button
var config := ConfigFile.new()
var camera_mode:=0
var camera_option:OptionButton
var reduced_motion := false

func _ready() -> void:
	theme=RPGUI.theme_default()
	Input.set_custom_mouse_cursor(RPGUI.tex("cursor"))
	harbor = Harbor.new()
	add_child(harbor)
	config.load("user://settings.cfg")
	remembered_login=RememberLogin.load_saved(config)
	camera_mode=clampi(int(config.get_value("gameplay","camera_mode",0)),0,2)
	reduced_motion = bool(config.get_value("menu","reduced_motion",false))
	harbor.drift_enabled = not reduced_motion
	sound = AudioStreamPlayer.new()
	var track: AudioStreamMP3 = preload("res://menu_assets/theme.mp3").duplicate()
	track.loop = true
	sound.stream = track
	add_child(sound)
	ambience = AudioStreamPlayer.new()
	var ambient: AudioStreamMP3 = preload("res://menu_assets/ambience.mp3").duplicate()
	ambient.loop = true
	ambience.stream = ambient
	add_child(ambience)
	click_sound = AudioStreamPlayer.new()
	click_sound.stream = preload("res://menu_assets/click.wav")
	add_child(click_sound)
	build_ui()
	set_volume(float(config.get_value("menu","volume",0.45)))
	sound.play()
	ambience.play()
	http = HTTPRequest.new()
	http.timeout = 10
	http.use_threads=true
	add_child(http)
	http.request_completed.connect(on_response)
	health_retry=Timer.new()
	health_retry.wait_time=3.0
	health_retry.timeout.connect(func():
		if not online and pending=="" and login_margin.visible and session_token=="":request("health","/healthz"))
	add_child(health_retry)
	health_retry.start()
	request("health","/healthz")

func label(text: String, size_: int, color: Color = Color("#e9e8db")) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size",size_)
	l.add_theme_color_override("font_color",color)
	return l
func button(text: String, primary: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(func(): click_sound.play())
	b.custom_minimum_size.y = 42
	b.add_theme_font_size_override("font_size",16)
	RPGUI.button(b,primary)
	return b
func field(placeholder: String, secret: bool = false) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = placeholder
	e.secret = secret
	e.max_length = 128 if secret else 254
	e.custom_minimum_size.y = 43
	e.add_theme_font_size_override("font_size",16)
	e.add_theme_stylebox_override("normal",RPGUI.skin("input",5,12,8))
	return e
func build_ui() -> void:
	var veil := ColorRect.new()
	veil.color = Color(0.04,0.08,0.09,.34)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	var margin := MarginContainer.new()
	login_margin=margin
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left",48)
	margin.add_theme_constant_override("margin_right",48)
	margin.add_theme_constant_override("margin_top",34)
	margin.add_theme_constant_override("margin_bottom",28)
	add_child(margin)
	var overall := VBoxContainer.new()
	margin.add_child(overall)
	var top := HBoxContainer.new()
	overall.add_child(top)
	top.add_child(label("COLONY   /   WORLD",22,Color("#e3c28a")))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	status_label = label("VERIFICANDO SERVIDOR...",14,Color("#e0c593"))
	top.add_child(status_label)
	retry_server=button("Reconectar")
	retry_server.custom_minimum_size.y=28
	retry_server.pressed.connect(func():request("health","/healthz"))
	top.add_child(retry_server)
	retry_server.hide()
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",30)
	overall.add_child(body)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.alignment = BoxContainer.ALIGNMENT_END
	body.add_child(left)
	left.add_child(label("NOVAS TERRAS, NOVOS CAMINHOS",14,Color("#e3c28a")))
	left.add_child(label("Bravamar",56))
	left.add_child(label("O primeiro porto de uma nova jornada.",18,Color("#e0ddcb")))
	var left_bottom := Control.new()
	left_bottom.custom_minimum_size.y = 50
	left.add_child(left_bottom)
	var center := CenterContainer.new()
	body.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 400
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.075,0.13,0.115,.96)
	style.border_color = Color("#aa905c")
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.content_margin_left=28
	style.content_margin_right=28
	style.content_margin_top=24
	style.content_margin_bottom=24
	panel.add_theme_stylebox_override("panel",RPGUI.panel(style))
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",10)
	panel.add_child(box)
	title = label("Boas-vindas",28)
	box.add_child(title)
	subtitle = label("Entre na sua conta local de desenvolvimento.",14,Color("#b8c9ba"))
	box.add_child(subtitle)
	auth_form = VBoxContainer.new()
	auth_form.add_theme_constant_override("separation",8)
	box.add_child(auth_form)
	auth_form.add_child(label("E-mail",14))
	email=field("voce@exemplo.com")
	auth_form.add_child(email)
	auth_form.add_child(label("Senha",14))
	password=field("Mínimo de 12 caracteres",true)
	auth_form.add_child(password)
	confirm_label=label("Confirmar senha",14)
	auth_form.add_child(confirm_label)
	confirm_password=field("Repita sua senha",true)
	auth_form.add_child(confirm_password)
	remember_checkbox=CheckBox.new()
	remember_checkbox.text="Salvar dados" if OS.get_name()=="Windows" else "Lembrar e-mail"
	remember_checkbox.tooltip_text="Use somente em computador pessoal."
	remember_checkbox.set_pressed_no_signal(not remembered_login.is_empty())
	remember_checkbox.toggled.connect(func(on:bool):
		if not on:
			remembered_login.clear()
			pending_login.clear()
			if not RememberLogin.forget(config):
				feedback.text="Não foi possível remover os dados salvos."
	)
	auth_form.add_child(remember_checkbox)
	submit=button("Entrar",true)
	submit.pressed.connect(submit_auth)
	auth_form.add_child(submit)
	switch_mode=button("Criar uma conta")
	switch_mode.pressed.connect(toggle_mode)
	auth_form.add_child(switch_mode)
	password.text_submitted.connect(func(_value): submit_auth())
	confirm_password.text_submitted.connect(func(_value): submit_auth())
	signed_in=VBoxContainer.new()
	signed_in.visible=false
	box.add_child(signed_in)
	account_label=label("",16,Color("#d8c9a2"))
	account_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	signed_in.add_child(account_label)
	var open_chars:=button("Meus personagens",true)
	open_chars.pressed.connect(func():request("characters","/v1/characters"))
	signed_in.add_child(open_chars)
	var exit_button:=button("Sair da conta")
	exit_button.pressed.connect(logout)
	signed_in.add_child(exit_button)
	feedback=label("",14,Color("#e2c796"))
	feedback.custom_minimum_size.y=28
	feedback.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	box.add_child(feedback)
	settings=button("Configurações")
	settings.pressed.connect(func(): settings_box.visible=not settings_box.visible)
	box.add_child(settings)
	settings_box=VBoxContainer.new()
	settings_box.visible=false
	box.add_child(settings_box)
	settings_box.add_child(label("Volume geral",14))
	volume=HSlider.new()
	volume.min_value=0
	volume.max_value=1
	volume.step=.05
	volume.value=float(config.get_value("menu","volume",.45))
	volume.value_changed.connect(set_volume)
	settings_box.add_child(volume)
	var motion:=CheckButton.new()
	motion.text="Reduzir movimento da câmera"
	motion.button_pressed=reduced_motion
	motion.toggled.connect(func(v): reduced_motion=v;harbor.drift_enabled=not v;config.set_value("menu","reduced_motion",v);config.save("user://settings.cfg"))
	settings_box.add_child(motion)
	settings_box.add_child(label("Visão do jogo",14))
	camera_option=OptionButton.new()
	for name_ in ["Visão superior","Terceira pessoa","Primeira pessoa"]:camera_option.add_item(name_)
	camera_option.select(camera_mode)
	camera_option.item_selected.connect(set_camera_preference)
	settings_box.add_child(camera_option)
	var refresh:=button("Verificar servidor")
	refresh.pressed.connect(func(): request("health","/healthz"))
	settings_box.add_child(refresh)
	var gallery:=button("Interface RPG · créditos")
	gallery.pressed.connect(func():RPGUI.show_gallery(self))
	settings_box.add_child(gallery)
	overall.add_child(label("P3.2.2  •  Ambiente local de desenvolvimento  •  Contas de teste",13,Color("#e0ddcb")))
	update_mode()
func enter_world_audio()->void:
	sound.stop()
	ambience.stop()

func restore_menu_audio()->void:
	if not sound.playing:sound.play()
	if not ambience.playing:ambience.play()

func set_volume(v: float) -> void:
	sound.volume_db=linear_to_db(maxf(v,.0001))
	ambience.volume_db=linear_to_db(maxf(v*.28,.0001))
	click_sound.volume_db=linear_to_db(maxf(v*.2,.0001))
	config.set_value("menu","volume",v)
	config.save("user://settings.cfg")
	if is_instance_valid(world_preview):world_preview.configure_audio()
func update_mode() -> void:
	var is_register:=mode=="register"
	title.text="Criar conta" if is_register else "Boas-vindas"
	subtitle.text="Crie uma conta local para seguir a jornada." if is_register else "Entre na sua conta local de desenvolvimento."
	confirm_label.visible=is_register
	confirm_password.visible=is_register
	submit.text="Criar conta" if is_register else "Entrar"
	switch_mode.text="Já tenho uma conta" if is_register else "Criar uma conta"
	remember_checkbox.visible=not is_register
	password.clear()
	confirm_password.clear()
	if not is_register and remember_checkbox.button_pressed and not remembered_login.is_empty():
		email.text=String(remembered_login.get("email",""))
		password.text=String(remembered_login.get("password",""))
func toggle_mode() -> void:
	if pending!="":return
	mode="register" if mode=="login" else "login"
	feedback.text=""
	update_mode()
func submit_auth() -> void:
	if pending!="":return
	if not online:
		feedback.text="Servidor indisponível. Verifique a conexão."
		return
	if email.text.strip_edges()=="" or password.text.to_utf8_buffer().size()<12:
		feedback.text="Preencha o e-mail e uma senha com 12 caracteres ou mais."
		return
	if mode=="register" and password.text!=confirm_password.text:
		feedback.text="As senhas não coincidem."
		return
	var credentials:Dictionary={"email":email.text.strip_edges(),"password":password.text}
	pending_login=credentials if mode=="login" and remember_checkbox.button_pressed else {}
	var body:=JSON.stringify(credentials)
	password.clear()
	confirm_password.clear()
	request(mode,"/v1/auth/"+mode,HTTPClient.METHOD_POST,body)
func request(kind: String,path: String,method: HTTPClient.Method=HTTPClient.METHOD_GET,body: String="") -> void:
	if pending!="":return
	pending=kind
	if kind=="health":
		health_attempts+=1
		status_label.text="VERIFICANDO SERVIDOR..."
		retry_server.disabled=true
	submit.disabled=true
	switch_mode.disabled=true
	var headers:=PackedStringArray(["Content-Type: application/json"])
	if session_token!="":headers.append("Authorization: Bearer "+session_token)
	var err:=http.request(BASE+path,headers,method,body)
	if err!=OK:
		if kind=="login":pending_login.clear()
		pending=""
		submit.disabled=false
		switch_mode.disabled=false
		if kind=="health":
			apply_health(-int(err),0,null)
		else:
			feedback.text="Não foi possível enviar a solicitação."
			if kind in ["login","register"]:apply_health(-int(err),0,null)
func on_response(result: int,code: int,_headers: PackedStringArray,body: PackedByteArray) -> void:
	var kind:=pending
	var submitted_login:=pending_login
	pending_login={}
	pending=""
	submit.disabled=false
	switch_mode.disabled=false
	var data: Variant=null
	if result==HTTPRequest.RESULT_SUCCESS and body.size()>0:
		data=JSON.parse_string(body.get_string_from_utf8())
	if kind=="health":
		apply_health(result,code,data)
		return
	if kind in ["login","register"] and result!=HTTPRequest.RESULT_SUCCESS:
		apply_health(result,code,null)
		feedback.text="Conexão interrompida. Tentando reconectar ao servidor local."
		return
	if kind=="logout":
		close_character_screen()
		session_token=""
		auth_form.visible=true
		signed_in.visible=false
		mode="login"
		feedback.text="Sessão encerrada."
		update_mode()
		return
	if kind=="register" and code==201:
		mode="login"
		update_mode()
		feedback.text="Conta criada. Entre com sua senha."
		return
	if kind=="login" and code==200 and data is Dictionary and data.has("token"):
		if remember_checkbox.button_pressed and not submitted_login.is_empty():
			if RememberLogin.save(submitted_login["email"],submitted_login["password"],config):
				remembered_login=submitted_login if OS.get_name()=="Windows" else {"email":submitted_login["email"]}
		session_token=String(data["token"])
		request("me","/v1/auth/me")
		return
	if kind=="me" and code==200 and data is Dictionary and data.has("email"):
		auth_form.visible=false
		signed_in.visible=true
		title.text="Conta conectada"
		subtitle.text="Você está autenticado no servidor local."
		account_label.text=String(data["email"])
		feedback.text=""
		request("characters","/v1/characters")
		return
	if kind=="world_leave":return
	if kind=="world_state":
		if code==200 and data is Dictionary and data.get("character_id")==pending_world_character.get("id"):
			character_screen.hide()
			world_preview=WorldPreview.new()
			add_child(world_preview)
			world_preview.setup(self,pending_world_character,data)
			enter_world_audio()
			return
		if is_instance_valid(character_screen):character_screen.feedback.text="Não foi possível entrar em Bravamar. Selecione novamente."
		return
	if kind=="characters" or kind.begins_with("char_"):
		if (code==200 or code==201) and data is Dictionary and data.has("slots"):
			if not is_instance_valid(character_screen):
				character_screen=Characters.new()
				add_child(character_screen)
				character_screen.setup(self)
				login_margin.hide()
				harbor.hide()
				harbor.drift_enabled=false
			character_screen.set_roster(data,kind)
			return
		if code==401:
			close_character_screen()
			session_token=""
			auth_form.show()
			signed_in.hide()
			mode="login"
			update_mode()
			feedback.text="Sessão expirada. Entre novamente."
			return
		if is_instance_valid(character_screen):
			var err_code:=String(data.get("error","")) if data is Dictionary else ""
			var messages:={"invalid_character":"Nome inválido: 3–20 caracteres, comece por uma letra.","name_taken":"Nome já utilizado.","slot_occupied":"Slot ocupado.","deletion_pending":"Exclusão pendente.","character_missing":"Personagem indisponível."}
			character_screen.feedback.text=messages.get(err_code,"Não foi possível concluir. Tente novamente.")
			return
	if kind=="me":session_token=""
	var error_code:=String(data.get("error","")) if data is Dictionary else ""
	match error_code:
		"invalid_credentials": feedback.text="E-mail ou senha inválidos."
		"account_unavailable": feedback.text="Não foi possível criar essa conta."
		"rate_limited": feedback.text="Muitas tentativas. Aguarde um minuto."
		"session_expired": feedback.text="Sessão inválida ou expirada."
		_: feedback.text="Não foi possível concluir. Tente novamente."
func logout() -> void:
	request("logout","/v1/auth/logout",HTTPClient.METHOD_POST)


func close_character_screen()->void:
	close_world_preview()
	if is_instance_valid(character_screen):
		character_screen.queue_free()
		character_screen=null
	login_margin.show()
	harbor.show()
	if is_instance_valid(harbor.camera):harbor.camera.make_current()
	harbor.drift_enabled=not reduced_motion

func open_world_preview(character:Dictionary)->void:
	if is_instance_valid(world_preview):return
	pending_world_character=character
	request("world_state","/v1/world/state")
func close_world_preview()->void:
	if is_instance_valid(world_preview):
		world_preview.village.enabled=false
		if is_instance_valid(world_preview.world_audio):world_preview.world_audio.stop_all()
		if is_instance_valid(world_preview.village.player):world_preview.village.player.set_physics_process(false)
		world_preview.queue_free()
		world_preview=null
		restore_menu_audio()
		if pending=="" and session_token!="":request("world_leave","/v1/world/leave",HTTPClient.METHOD_POST)
	if is_instance_valid(character_screen):
		character_screen.show()
		character_screen.refresh()

func set_camera_preference(mode:int)->void:
	camera_mode=clampi(mode,0,2)
	config.set_value("gameplay","camera_mode",camera_mode)
	config.save("user://settings.cfg")
	if is_instance_valid(camera_option):camera_option.select(camera_mode)
	if is_instance_valid(world_preview) and world_preview.village.camera_mode!=camera_mode:
		world_preview.village.set_camera_mode(camera_mode)



func session_expired()->void:
	session_token=""
	close_character_screen()
	auth_form.visible=true
	signed_in.visible=false
	mode="login"
	update_mode()
	feedback.text="Sessão expirada. Entre novamente para continuar."


func apply_health(result:int,code:int,data:Variant)->void:
	var was_online:=online
	online=result==HTTPRequest.RESULT_SUCCESS and code==200 and data is Dictionary and data.get("service")=="colony-world" and data.get("phase")=="P3.2.2" and data.get("protocol_version")==1 and data.get("status")=="ok"
	if online:
		health_detail=""
		status_label.text="● SERVIDOR LOCAL"
		status_label.add_theme_color_override("font_color",Color("#a9d7a8"))
		status_label.tooltip_text="Conectado a "+BASE
		retry_server.hide()
		print("CW_P17_CONNECTED")
		if not was_online and health_attempts>1:print("CW_HEALTH_RECOVERED attempts=",health_attempts)
		if feedback.text.begins_with("Servidor indisponível.") or feedback.text.begins_with("Conexão interrompida."):feedback.text=""
	else:
		var phase:=str(data.get("phase","desconhecida")) if data is Dictionary else "sem resposta"
		if result==HTTPRequest.RESULT_SUCCESS and code==200 and data is Dictionary:
			health_detail="Resposta incompatível: fase "+phase+" (esperado P3.2.2)."
		elif code>0:health_detail="Servidor respondeu HTTP %d."%code
		else:health_detail="Sem conexão com "+BASE+" (resultado %d)."%result
		status_label.text="● SERVIDOR OFFLINE"
		status_label.add_theme_color_override("font_color",Color("#e5a589"))
		status_label.tooltip_text=health_detail+" Nova tentativa automática em 3 s."
		retry_server.show()
		print("CW_P17_OFFLINE CW_HEALTH_FAIL url=",BASE," result=",result," http=",code," phase=",phase)
	retry_server.disabled=false
