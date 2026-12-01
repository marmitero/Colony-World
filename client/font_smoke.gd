extends SceneTree
func _initialize():
	call_deferred("run")
func run():
	var m=load("res://ui/game_fonts.gd")
	var a:Font=m.narrative()
	var b:Font=m.ui()
	if a.get_font_name()!="BlackChancery" or not (b.get_font_name().to_lower().contains("colus") or b.get_font_name().to_lower().contains("cinzel")):
		push_error("Unexpected font");quit(1);return
	for c in "Ação, coração, missão, poção, João, 0123456789":
		if not a.has_char(c.unicode_at(0)) or not b.has_char(c.unicode_at(0)):
			push_error("Missing char "+c);quit(1);return
	print("CW_FONT_OK ",a.get_font_name()," / ",b.get_font_name())
	quit()
