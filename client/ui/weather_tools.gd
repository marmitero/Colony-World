extends PanelContainer

signal close_requested

var clock: RefCounted
var wind: RefCounted
var status: Label
var rate_value: Label
var rate: HSlider
var automatic: CheckButton
var force: HSlider
var bearing: HSlider
var force_value: Label
var bearing_value: Label
var refresh := 0.0

func setup(day_clock:RefCounted,outdoor:RefCounted,style:StyleBox)->void:
	clock=day_clock
	wind=outdoor
	add_theme_stylebox_override("panel",style)
	var box:=VBoxContainer.new()
	box.add_theme_constant_override("separation",8)
	box.custom_minimum_size.x=298
	add_child(box)
	var title:=label("FERRAMENTAS · CÉU E VENTO")
	title.add_theme_color_override("font_color",Color("#ead2a3"))
	box.add_child(title)
	status=label("")
	box.add_child(status)
	rate_value=label("")
	box.add_child(rate_value)
	rate=slider(1,30,1)
	box.add_child(rate)
	rate.value_changed.connect(change_rate)
	var presets:=HBoxContainer.new()
	box.add_child(presets)
	for speed in [1,2,5,10,20,30]:
		var button:=Button.new()
		button.text="%d×"%speed
		button.pressed.connect(func():rate.value=speed)
		presets.add_child(button)
	automatic=CheckButton.new()
	automatic.text="Vento automático"
	automatic.button_pressed=true
	box.add_child(automatic)
	force_value=label("")
	box.add_child(force_value)
	force=slider(0,200,100)
	box.add_child(force)
	bearing_value=label("")
	box.add_child(bearing_value)
	bearing=slider(0,359,90)
	box.add_child(bearing)
	force.value_changed.connect(func(_value:float):apply_wind())
	bearing.value_changed.connect(func(_value:float):apply_wind())
	automatic.toggled.connect(func(_checked:bool):apply_wind())
	var compass:=label("Direção para onde sopra · 0° N / 90° L / 180° S / 270° O")
	compass.add_theme_font_size_override("font_size",12)
	box.add_child(compass)
	var footer:=HBoxContainer.new()
	box.add_child(footer)
	var reset:=Button.new()
	reset.text="Restaurar ambiente"
	reset.pressed.connect(restore)
	footer.add_child(reset)
	var close:=Button.new()
	close.text="Fechar (Esc)"
	close.pressed.connect(func():close_requested.emit())
	footer.add_child(close)
	change_rate(1.0)
	apply_wind()
	refresh_status()
	hide()

func label(value:String)->Label:
	var item:=Label.new()
	item.text=value
	return item

func slider(low:float,high:float,value:float)->HSlider:
	var item:=HSlider.new()
	item.min_value=low
	item.max_value=high
	item.step=1
	item.value=value
	return item

func change_rate(value:float)->void:
	clock.preview_rate=value
	rate_value.text="Velocidade do ciclo · %d×"%int(value)

func apply_wind()->void:
	wind.manual=not automatic.button_pressed
	force.editable=wind.manual
	bearing.editable=wind.manual
	wind.set_compass_wind(force.value*.01,bearing.value)
	force_value.text="Força manual · %d%%"%int(force.value)
	bearing_value.text="Direção manual · %d°"%int(bearing.value)

func restore()->void:
	rate.value=1
	clock.reset_preview()
	wind.cloud_bias=Vector2.ZERO
	automatic.button_pressed=true
	force.value=100
	bearing.value=90
	refresh_status()

func refresh_status()->void:
	var minutes:=int(fposmod(clock.visual_time(),3600.0)*.4)
	var bearing_now:=int(fposmod(rad_to_deg(atan2(wind.wind.x,-wind.wind.y)),360.0))
	status.text="%02d:%02d   ·   Vento %d%% / %d°"%[minutes/60,minutes%60,roundi(wind.wind.length()*100),bearing_now]

func _process(delta:float)->void:
	if not visible:return
	refresh+=delta
	if refresh<.15:return
	refresh=0
	refresh_status()
