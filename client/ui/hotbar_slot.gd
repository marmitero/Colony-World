extends Button
var owner_ui:Control
var index:=0
var key_label:Label
var count_label:Label
func setup(world:Control,i:int)->void:
	owner_ui=world
	index=i
	custom_minimum_size=Vector2(43,43)
	focus_mode=FOCUS_NONE
	expand_icon=true
	icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
	for state in ["normal","hover","pressed","disabled"]:
		add_theme_stylebox_override(state,preload("res://ui/orb_hud.gd").slot())
	key_label=overlay(str((i+1)%10),HORIZONTAL_ALIGNMENT_LEFT,VERTICAL_ALIGNMENT_TOP)
	count_label=overlay("",HORIZONTAL_ALIGNMENT_RIGHT,VERTICAL_ALIGNMENT_BOTTOM)
	pressed.connect(func():owner_ui.activate_hotbar(index))
	gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_RIGHT:
			owner_ui.configure_hotbar(index)
			accept_event())
func overlay(text_:String,h:int,v:int)->Label:
	var l:=Label.new()
	l.text=text_
	l.horizontal_alignment=h
	l.vertical_alignment=v
	l.add_theme_font_size_override("font_size",15)
	l.add_theme_color_override("font_color",Color.WHITE)
	l.add_theme_color_override("font_outline_color",Color("#090609"))
	l.add_theme_constant_override("outline_size",5)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.offset_left=3
	l.offset_right=-3
	l.offset_top=1
	l.offset_bottom=-1
	return l
func _get_drag_data(_at:Vector2)->Variant:
	if index==0 or owner_ui.hotbar_bindings[index]=="":return null
	var preview:=TextureRect.new()
	preview.texture=icon
	preview.custom_minimum_size=Vector2(40,40)
	preview.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	set_drag_preview(preview)
	return {"cw_hotbar":owner_ui.hotbar_bindings[index],"source_slot":index}
func _can_drop_data(_at:Vector2,data:Variant)->bool:
	return data is Dictionary and index>0 and owner_ui.can_assign_hotbar(str(data.get("cw_hotbar",""))) and not owner_ui.market_panel.visible
func _drop_data(_at:Vector2,data:Variant)->void:
	owner_ui.drop_hotbar(index,str(data["cw_hotbar"]),int(data.get("source_slot",-1)))
