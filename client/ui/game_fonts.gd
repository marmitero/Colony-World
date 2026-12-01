extends RefCounted
# Fontfabric's free EULA allows in-app embedding but not redistribution of the
# raw font itself. A locally acquired/installed Colus takes precedence.
static var ui_font:Font
static var narrative_font:Font
static var colus_active:=false

static func narrative()->Font:
	if narrative_font==null:
		narrative_font=load("res://ui/fonts/BlackChancery.ttf")
		narrative_font.fallbacks=[ThemeDB.fallback_font]
	return narrative_font

static func ui()->Font:
	if ui_font!=null:return ui_font
	for file in ["Colus-Regular.otf","Colus-Regular.ttf","Colus.otf","Colus.ttf"]:
		var path:=ProjectSettings.globalize_path("res://../tools/fonts/"+file)
		if not FileAccess.file_exists(path):continue
		var f:=FontFile.new()
		if f.load_dynamic_font(path)==OK and f.get_font_name().to_lower().contains("colus"):
			ui_font=f
			colus_active=true
			break
	if ui_font==null:
		for name_ in OS.get_system_fonts():
			if name_.to_lower() in ["colus","colus regular"]:
				var f:=SystemFont.new()
				f.font_names=PackedStringArray([name_])
				ui_font=f
				colus_active=true
				break
	if ui_font==null:ui_font=load("res://ui/fonts/Cinzel.ttf")
	ui_font.fallbacks=[ThemeDB.fallback_font]
	print("CW_UI_FONT ", "Colus" if colus_active else "Cinzel (fallback; Colus not installed)")
	return ui_font

static func story(label:Label,size_:int=20)->void:
	label.add_theme_font_override("font",narrative())
	label.add_theme_font_size_override("font_size",size_)
