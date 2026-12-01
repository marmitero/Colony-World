extends RefCounted
const ART="res://ui/orb_hud/"
static func create(resource:String)->TextureProgressBar:
	var orb:=TextureProgressBar.new()
	orb.texture_under=load(ART+"empty.png")
	orb.texture_progress=load(ART+resource+".png")
	orb.texture_over=load(ART+"rim.png")
	orb.fill_mode=TextureProgressBar.FILL_BOTTOM_TO_TOP
	orb.custom_minimum_size=Vector2(96,96)
	orb.max_value=1
	orb.value=1
	orb.mouse_filter=Control.MOUSE_FILTER_STOP
	return orb

static func caption(orb:TextureProgressBar, caption_:String, color:Color)->Label:
	var l:=Label.new()
	l.text=caption_
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size",11)
	l.add_theme_color_override("font_color",color)
	l.add_theme_color_override("font_outline_color",Color("#100d0b"))
	l.add_theme_constant_override("outline_size",5)
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	orb.add_child(l)
	return l

static func slot()->StyleBoxTexture:
	var style:=StyleBoxTexture.new()
	style.texture=load(ART+"slot_rim.png")
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
		style.set_texture_margin(side,5)
		style.set_content_margin(side,7 if side in [SIDE_LEFT,SIDE_RIGHT] else 4)
	return style
