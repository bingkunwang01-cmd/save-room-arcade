extends RefCounted

const CENTERS = {"fire":Vector2(1200,492),"reload":Vector2(1104,565),"equip":Vector2(1200,612),"crouch":Vector2(1000,621),"jump":Vector2(1000,520),"skill":Vector2(1190,375),"guard":Vector2(1076,395),"interact":Vector2(880,550),"stick":Vector2(150,590)}
const PATHS = {
	"fire":"M12 2v5m0 10v5M2 12h5m10 0h5 M12 5a7 7 0 1 0 .01 0",
	"reload":"M4 10a8 8 0 1 1 1 8M3 4v7h7",
	"equip":"M4 16l9-10 6 5-9 10z M14 5l2-2 6 5-2 2",
	"crouch":"M14 3a2 2 0 1 0 .01 0 M13 8l-5 5 7 2-4 6H5m6-11 5 3h5",
	"jump":"M12 19V5M6 11l6-6 6 6M7 20h10",
	"skill":"M14 2L4 14h7l-1 8 10-13h-7z",
	"guard":"M12 2l8 3v7q0 6-8 10-8-4-8-10V5z",
	"interact":"M4 14l4 2V7q1-2 3 0v5-8q1-2 3 0v8-6q1-2 3 0v7-4q2-2 3 1v7l-4 5H9z",
	"stick":"M12 2v20M2 12h20M8 6l4-4 4 4M8 18l4 4 4-4M6 8l-4 4 4 4m12-8 4 4-4 4"
}
var ui
var textures := {}
var handles := {}
var drag_key := ""
var grab := Vector2.ZERO

func _init(control):
	ui = control
	for key in PATHS:
		var image = Image.new()
		image.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 24 24"><path d="%s" fill="none" stroke="#f1deb5" stroke-width="1.7" stroke-linejoin="round" stroke-linecap="round"/></svg>' % PATHS[key])
		textures[key] = ImageTexture.create_from_image(image)

func center(key: String) -> Vector2:
	var saved = ui.game.touch_layout.get(key)
	if saved is Array and saved.size()==2:
		return Vector2(float(saved[0]),float(saved[1])) * ui.size
	var p: Vector2 = CENTERS[key]
	return Vector2(p.x if key=="stick" else ui.size.x-1280+p.x, ui.size.y-720+p.y)

func decorate(b: Button,key: String):
	b.set_meta("round_key", key)
	var diameter = 164 if key=="stick" else 86
	b.clip_text = true
	b.size = Vector2.ONE*diameter
	b.position = center(key)-b.size*.5
	for state in ["normal","hover","disabled","pressed","focus"]:
		var style = StyleBoxFlat.new()
		style.bg_color = Color("172521dc") if state!="disabled" else Color("18201dc0")
		style.border_color = Color("ab9774") if state!="disabled" else Color("565b51")
		style.set_border_width_all(2)
		style.set_corner_radius_all(diameter/2)
		b.add_theme_stylebox_override(state,style)
	for color in ["font_color","font_hover_color","font_pressed_color","font_disabled_color","font_focus_color"]:
		b.add_theme_color_override(color,Color.TRANSPARENT)
	b.draw.connect(func():
		var mid=b.size*.5
		var tint=Color(.55,.59,.53) if b.disabled else Color.WHITE
		b.draw_arc(mid,mid.x-5,0,TAU,64,Color("5f6252"),1,true)
		b.draw_texture_rect(textures[key],Rect2(mid-Vector2(15,23),Vector2(30,30)),false,tint)
		var label=b.text
		var fs=12
		while fs>8 and ui.font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>diameter-10:fs-=1
		b.draw_string(ui.font,Vector2(0,mid.y+22),label,HORIZONTAL_ALIGNMENT_CENTER,diameter,fs,tint)
	)

func editor():
	ui.clear_panels()
	handles.clear()
	drag_key=""
	ui.caption(ui.game.text("DRAG CONTROLS","拖动调整键位"),Vector2(36,22),24)
	ui.button(ui.game.text("RESET","重置"),Vector2(395,18),Vector2(150,48),func():ui.game.touch_layout.clear();ui.game.save_settings();editor(),true)
	ui.button(ui.game.text("DONE","完成"),Vector2(558,18),Vector2(150,48),func():ui.game.save_settings();ui.show_settings(),true)
	var names = ["射击","换弹","取枪","蹲下","跳跃","技能","格挡","互动","移动"]
	for key in CENTERS:
		var b = ui.button(ui.game.text(key.to_upper(),names[CENTERS.keys().find(key)]),Vector2.ZERO,Vector2.ONE,func():pass,true)
		decorate(b,key)
		handles[key]=b
		b.gui_input.connect(func(event):
			if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
				drag_key=key if event.pressed else ""
				grab=event.position
				if not event.pressed:ui.game.save_settings()
			if event is InputEventMouseMotion and drag_key==key:
				var pos = (b.position+event.position-grab).clamp(Vector2(0,80),ui.size-b.size)
				b.position=pos
				var relative=(pos+b.size*.5)/ui.size
				ui.game.touch_layout[key]=[relative.x,relative.y]
		)

