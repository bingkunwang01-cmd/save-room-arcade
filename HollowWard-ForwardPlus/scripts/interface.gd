extends Control
var game
var local_map
var panel: Control
var font: Font
var vignette: ColorRect
var vignette_material: ShaderMaterial
# Blink: the vignette closes in 0.1s, reopens in 0.1s, once every 10s.
const BLINK_INTERVAL := 10.0
const BLINK_HALF := 0.1
var blink_wait := BLINK_INTERVAL
var blink_t := -1.0
var blink_k := 0.0
var joystick_id = -1
var look_id = -1
var joystick_origin := Vector2.ZERO
var joystick_pos := Vector2.ZERO
var engraved_material := ShaderMaterial.new()
var menu_background: Texture2D
var entrance_phase := 0.0
var soft_glow := GradientTexture2D.new()
var deck
var portraits: Dictionary = {}
var hands: Dictionary = {}
var monster_texture: AtlasTexture
var button_art: Texture2D
var button_arts: Dictionary = {}
var health_art: Texture2D
var icons: Dictionary={}
var show_touch_controls = OS.has_feature("mobile")
var weapon_sheets: Dictionary={}
var kick_sheets: Dictionary={}
var vault_sheets: Dictionary={}
var overlay_atlas := AtlasTexture.new()
var hud_buttons: Array=[]
var action_fingers: Dictionary={}
var fire_button: Button
var reload_button: Button
var equip_button: Button
var crouch_button: Button
var jump_button: Button
var interact_button: Button
var clock_button: Button
var clock_sheet: Texture2D
var push_button: Button
var mouse_action: Button
var last_touch_usec: int=-1000000
var touch_only=OS.has_feature("mobile")
var push_sheets: Dictionary={}
var grip_sheets: Dictionary={}
var hai_sheet: Texture2D
var run_sheet: Texture2D
var guard_sheet: Texture2D
var run_left: Texture2D
var run_right: Texture2D
var sprint_button: Button
var rewind_button: Button
var guard_button: Button
var stand_button: Button
var blink_button: Button
var blink_sheet: Texture2D
var arcade_view
var bandage_button: Button
var break_button: Button
var fire_tap_button: Button
var full_map_button: Button
var sword_throw_button: Button
var sword_guard_button: Button
var status_fx: ColorRect
var keypad_code=""
var keypad_display: Label
const BUTTON_REGION=Rect2(20,95,2132,587)
const HEALTH_REGION=Rect2(20,206,2128,369)
const HEALTH_SLOT=Rect2(0.03336466,0.19783198,0.93233083,0.41192412)
const ICON_REGIONS=[Rect2(163,132,309,373),Rect2(713,96,443,434),Rect2(94,741,440,408),Rect2(719,761,425,383)]

func _ready() -> void:
	local_map=preload("res://scripts/local_minimap.gd").new();local_map.game=game;add_child(local_map)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists("res://assets/font.ttf"):
		var weighted := FontVariation.new();weighted.base_font=load("res://assets/font.ttf");weighted.variation_opentype={"wght":500.0};weighted.variation_embolden=0.65;font=weighted
	else:font=ThemeDB.fallback_font
	engraved_material.shader=preload("res://scripts/engraved_letters.gdshader")
	menu_background=load("res://assets/hospital.png")
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.33),Color(1,1,1,0)])
	fade.offsets = PackedFloat32Array([0,.48,1])
	soft_glow.gradient=fade
	soft_glow.fill=GradientTexture2D.FILL_RADIAL
	soft_glow.fill_from=Vector2(.5,.5)
	soft_glow.fill_to=Vector2(1,.5)
	soft_glow.width=128
	soft_glow.height=128
	if ResourceLoader.exists("res://assets/clock_boundary.png"):clock_sheet=load("res://assets/clock_boundary.png")
	if ResourceLoader.exists("res://assets/clock_prop.png"):
		var clock_art: Texture2D=load("res://assets/clock_prop.png");var cell=clock_art.get_size()/2
		icons.clock=atlas_region(clock_art,Rect2(Vector2(cell.x*.3,cell.y*1.01),Vector2(cell.x*.4,cell.y*.97)))
	if ResourceLoader.exists("res://assets/ui_button.png"):button_art=atlas_region(load("res://assets/ui_button.png"),BUTTON_REGION)
	for key in ["compact","menu","wide"]:
		var path := "res://assets/ui_button_%s.png"%key
		if ResourceLoader.exists(path):button_arts[key]=load(path)
	if button_art:button_arts.short=button_art
	if ResourceLoader.exists("res://assets/ui_health_frame.png"):health_art=atlas_region(load("res://assets/ui_health_frame.png"),HEALTH_REGION)
	if ResourceLoader.exists("res://assets/ui_icons.png"):
		var atlas: Texture2D=load("res://assets/ui_icons.png")
		var names=["pause","settings","book","back"]
		for i in range(4):icons[names[i]]=atlas_region(atlas,ICON_REGIONS[i])
	for name in ["boundary","sayaka","teio","hai","sorcerer"]:
		if ResourceLoader.exists("res://assets/%s.png"%name):portraits[name]=load("res://assets/%s.png"%name)
		if ResourceLoader.exists("res://assets/hands_%s.png"%name):hands[name]=load("res://assets/hands_%s.png"%name)
		if ResourceLoader.exists("res://assets/weapon_%s.png"%name):weapon_sheets[name]=load("res://assets/weapon_%s.png"%name)
		if ResourceLoader.exists("res://assets/kick_%s.png"%name):kick_sheets[name]=load("res://assets/kick_%s.png"%name)
		if ResourceLoader.exists("res://assets/vault_%s.png"%name):vault_sheets[name]=load("res://assets/vault_%s.png"%name)
		if ResourceLoader.exists("res://assets/push_%s.png"%name):push_sheets[name]=load("res://assets/push_%s.png"%name)
		if ResourceLoader.exists("res://assets/hound_grip_%s.png"%name):grip_sheets[name]=load("res://assets/hound_grip_%s.png"%name)
	hai_sheet=load("res://assets/hai_actions.png");run_sheet=load("res://assets/run_teio.png");guard_sheet=load("res://assets/guard_hai_v010.png")
	var run_cell=run_sheet.get_size()/Vector2(2,2)
	run_left=atlas_region(run_sheet,Rect2(Vector2.ZERO,Vector2(run_cell.x*.5,run_cell.y)))
	run_right=atlas_region(run_sheet,Rect2(Vector2(run_cell.x*.5,run_cell.y),Vector2(run_cell.x*.5,run_cell.y)))
	blink_sheet=load("res://assets/blink_sorcerer.png")
	deck=preload("res://scripts/touch_deck.gd").new(self)
	arcade_view=preload("res://scripts/arcade_view.gd").new(self)
	status_fx=arcade_view.make_status_fx();add_child(status_fx)
	kick_sheets.teio=load("res://assets/kick_teio_v07.png")
	monster_texture=AtlasTexture.new();monster_texture.atlas=load("res://assets/monster.png");var sz=monster_texture.atlas.get_size()/2;monster_texture.region=Rect2(Vector2.ZERO,sz)
	vignette=ColorRect.new();vignette.set_anchors_and_offsets_preset(PRESET_FULL_RECT);vignette.mouse_filter=MOUSE_FILTER_IGNORE
	vignette.show_behind_parent=true
	var s := Shader.new();s.code="""shader_type canvas_item;
uniform float amount=0.8;
uniform float center_darkness=0.0;
uniform float poison_blindness=0.0;
uniform float gas_haze=0.0;
uniform float blink=0.0;
void fragment(){vec2 p=UV*2.0-1.0;float edge=mix(0.32,-0.05,blink);float v=smoothstep(edge,1.35,length(p*vec2(0.84,1.0)));float a=center_darkness+v*amount+poison_blindness*.98+gas_haze+blink*1.15;COLOR=vec4(mix(vec3(.005,.003,.006),vec3(.025,.04,.004),gas_haze*4.0),min(.997,a));}"""
	vignette_material = ShaderMaterial.new();vignette_material.shader=s;vignette.material=vignette_material;add_child(vignette)

func clear_panels() -> void:
	if game.hound:game.hound.pressing=false
	if game.skills:game.skills.recovering=false
	if game.arcade:game.arcade.clear_inputs()
	mouse_action=null
	joystick_id=-1;look_id=-1;game.player.move_stick=Vector2.ZERO
	hud_buttons.clear();action_fingers.clear()
	if is_instance_valid(panel):remove_child(panel);panel.queue_free()
	panel=Control.new();panel.set_anchors_and_offsets_preset(PRESET_FULL_RECT);panel.mouse_filter=MOUSE_FILTER_IGNORE;add_child(panel)

func atlas_region(texture: Texture2D,region: Rect2) -> Texture2D:
	var result := AtlasTexture.new();result.atlas=texture
	result.region=region
	return result

func add_icon(parent: Control,name: String,p: Vector2,s: Vector2) -> void:
	if not icons.has(name):return
	var image := TextureRect.new();image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;image.mouse_filter=MOUSE_FILTER_IGNORE;image.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST;image.texture=icons[name];parent.add_child(image);image.position=p;image.size=s

func write(value: String,p: Vector2,size_value: int,color: Color=Color("d9d6c6")) -> void:
	draw_string(font,p,value,HORIZONTAL_ALIGNMENT_LEFT,-1,size_value,color)

func caption(value: String,p: Vector2,size_value: int=18,color: Color=Color("9da99e")) -> Label:
	var l := Label.new();l.text=value;l.position=p;l.add_theme_font_override("font",font);l.add_theme_font_size_override("font_size",size_value);l.add_theme_color_override("font_color",color);panel.add_child(l);return l

func display_caption(value: String,p: Vector2,points: int,ink: Color=Color("d3c39e")) -> Label:
	var l=caption(value,p,points,ink)
	var face=FontVariation.new()
	face.base_font=font
	if value in ["HOLLOW","WARD"]:
		face.base_font=preload("res://assets/cinzel_title.ttf")
		face.variation_opentype={"wght":760}
	face.variation_embolden=1.0 if points>=25 else .35
	face.spacing_glyph=2 if points>=25 else 0
	l.add_theme_font_override("font",face)
	l.add_theme_constant_override("outline_size",4 if points>=25 else 2)
	l.add_theme_color_override("font_outline_color",Color("211615"))
	l.add_theme_constant_override("shadow_offset_x",2 if points>=25 else 1)
	l.add_theme_constant_override("shadow_offset_y",3 if points>=25 else 1)
	l.add_theme_color_override("font_shadow_color",Color("632f28") if points>=25 else Color("201717"))
	if points>=25:l.material=engraved_material
	return l

func pick_button_art(s: Vector2) -> Texture2D:
	if s.x<40 or s.y<20:return button_art
	var ratio: float=s.x/maxf(1.0,s.y)
	var key: String="wide"
	if ratio<2.9:key="compact"
	elif ratio<4.8:key="short"
	elif ratio<9.0:key="menu"
	return button_arts.get(key,button_art)

func button(value: String,p: Vector2,s: Vector2,callback: Callable,small: bool=false) -> Button:
	var b := Button.new();b.text=value;b.position=p;b.size=s;b.add_theme_font_override("font",font);b.add_theme_font_size_override("font_size",19 if small else 23);b.add_theme_color_override("font_color",Color("dedbcd"));b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	var normal := StyleBoxFlat.new();normal.bg_color=Color(0.035,0.06,0.055,0.86);normal.border_color=Color("38463f");normal.set_border_width_all(1);normal.border_width_left=4;normal.content_margin_left=20;normal.content_margin_right=14
	var hover=normal.duplicate();hover.bg_color=Color("26352f");hover.border_color=Color("a74c43")
	var down=normal.duplicate();down.bg_color=Color("542a27")
	b.add_theme_stylebox_override("normal",normal);b.add_theme_stylebox_override("hover",hover);b.add_theme_stylebox_override("focus",hover);b.add_theme_stylebox_override("pressed",down)
	var art: Texture2D=pick_button_art(s)
	if art:
		var skin := StyleBoxTexture.new();skin.texture=art;skin.content_margin_left=24;skin.content_margin_right=20;skin.content_margin_top=4;skin.content_margin_bottom=4
		var lit=skin.duplicate();lit.modulate_color=Color(1.25,1.14,1.07)
		var held=skin.duplicate();held.modulate_color=Color(0.72,0.62,0.60)
		var disabled=skin.duplicate();disabled.modulate_color=Color(0.45,0.45,0.45)
		b.add_theme_stylebox_override("normal",skin);b.add_theme_stylebox_override("hover",lit);b.add_theme_stylebox_override("focus",lit);b.add_theme_stylebox_override("pressed",held);b.add_theme_stylebox_override("disabled",disabled)
	b.pressed.connect(func():
		if game.state!="play":game.sound("ui_latch",-13)
		callback.call())
	panel.add_child(b)
	var icon_name="settings" if value in ["SETTINGS","设置"] else ("back" if value in ["BACK","返回"] else "")
	if icon_name!="" and icons.has(icon_name):
		add_icon(b,icon_name,Vector2(20,(s.y-22)*0.5),Vector2(22,22));b.add_theme_constant_override("outline_size",0)
		for key in ["normal","hover","pressed","focus","disabled"]:
			var style=b.get_theme_stylebox(key).duplicate();style.content_margin_left=50;b.add_theme_stylebox_override(key,style)
	return b

func show_menu() -> void:
	clear_panels()
	var x=86.0
	caption("A RETRO HOSPITAL NIGHTMARE",Vector2(x,109),15,Color("a5b6a4"))
	display_caption("HOLLOW",Vector2(x-4,138),76,Color("e0decf"))
	display_caption("WARD",Vector2(x-4,224),76,Color("b95346"))
	caption(game.text("150 books. Three floors. One way out.","150 本书。三层医院。唯一的出口。"),Vector2(x,330),18)
	button(game.text("ENTER THE HOSPITAL","进入医院"),Vector2(x,392),Vector2(350,54),func():
		if game.read_run()!=null:show_overwrite()
		else:show_modes())
	var b=button(game.text("CONTINUE","继续游戏"),Vector2(x,458),Vector2(350,54),func():game.continue_run())
	b.disabled=game.read_run()==null
	button(game.text("SETTINGS","设置"),Vector2(x,524),Vector2(350,54),func():game.previous_screen="menu";game.state="settings";show_settings())
	caption(game.text("Use headphones · Local save · No time limit","建议佩戴耳机 · 本地存档 · 无时间限制"),Vector2(x,622),14)
	caption("v0.19  /  GODOT EDITION",Vector2(x,665),12,Color("718174"))

func show_overwrite() -> void:
	game.state="confirm";clear_panels()
	caption(game.text("A RUN IS ALREADY IN PROGRESS","已有未完成的游戏"),Vector2(300,230),32)
	caption(game.text("Starting a new run replaces its saved progress.","开始新游戏将替换当前存档。"),Vector2(300,300),20)
	button(game.text("KEEP PLAYING","继续已有游戏"),Vector2(300,380),Vector2(640,58),func():game.continue_run())
	button(game.text("START A NEW RUN","开始新游戏"),Vector2(300,454),Vector2(640,58),func():show_modes())
	button(game.text("BACK","返回"),Vector2(300,528),Vector2(640,50),func():game.menu(),true)

func show_select() -> void:
	clear_panels()
	caption(game.text("WHO WILL ENTER?","选择进入医院的角色"),Vector2(56,42),34)
	var names=["boundary","sayaka","teio","hai","sorcerer"]
	var titles=[game.text("BOUNDARY","边界"),game.text("MIKI SAYAKA","美树沙耶香"),game.text("TOKAI TEIO","东海帝皇"),game.text("HAI","骇"),game.text("SORCERER","术师")]
	var stats=[game.text("3 LIVES · CAN CROUCH","三条命 · 可蹲下"),game.text("3 LIVES · CAN CROUCH","三条命 · 可蹲下"),game.text("2 LIVES · +20% SPEED · NO CROUCH","两条命 · 移速+20% · 无法蹲下"),game.text("1 LIFE · NO GUN · TWO SKILLS","一条命 · 无枪 · 双技能"),game.text("2 LIVES · GREATER PICKUP","两条命 · 更大拾取范围")]
	var abilities=[game.text("CLOCK · LURE 20s / CD 60s","闹钟 · 引怪20秒 / 冷却60秒"),game.text("THROW CD 10s · PARRY CD 30s","掷剑冷却10秒 · 格挡冷却30秒"),game.text("SPRINT 2x · 5s / CD 60s","奔跑双倍 · 5秒 / 冷却60秒"),game.text("REWIND 10s · GUARD 5s","回溯10秒 · 格挡5秒"),game.text("BLINK 3 TILES · CD 10s","瞬移约3格 · 冷却10秒")]
	for i in range(5):
		var name: String=names[i];var pos=Vector2(40+i*242,138)
		var back=Panel.new();back.position=pos;back.size=Vector2(232,452)
		var style=StyleBoxFlat.new();style.bg_color=Color(.035,.06,.055,.9);style.border_color=Color("b95e4e") if game.selected_character==name else Color("33483c");style.set_border_width_all(1);back.add_theme_stylebox_override("panel",style);panel.add_child(back)
		var border=TextureRect.new();border.texture=arcade_view.character_frame;border.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;border.stretch_mode=TextureRect.STRETCH_SCALE;border.size=back.size;border.mouse_filter=Control.MOUSE_FILTER_IGNORE;border.modulate=Color(1.15,.9,.8,1) if game.selected_character==name else Color.WHITE;back.add_child(border)
		if portraits.has(name):
			var art=TextureRect.new();art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;art.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST;art.texture=portraits[name];back.add_child(art);art.position=Vector2(10,6);art.size=Vector2(212,280)
			if name=="sorcerer":art.size.y=246;art.position.y=40
			art.pivot_offset=Vector2(art.size.x*.5,art.size.y)
			var breath=art.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			breath.tween_property(art,"scale",Vector2(1.003,1.012),1.65+i*.13)
			breath.parallel().tween_property(art,"rotation",deg_to_rad(.32 if i%2==0 else -.28),1.65+i*.13)
			breath.tween_property(art,"scale",Vector2.ONE,1.65+i*.13)
			breath.parallel().tween_property(art,"rotation",0.0,1.65+i*.13)
		caption(titles[i],pos+Vector2(12,294),19)
		caption(stats[i],pos+Vector2(12,329),11,Color("b8b99b"))
		caption(abilities[i],pos+Vector2(12,355),10,Color("9baf9d"))
		if name=="hai":caption(game.text("ECHO · GET UP AFTER FIRST HIT","击掌透视 · 首次受击后可起身"),pos+Vector2(12,377),10,Color("bba88f"))
		button(game.text("SELECTED","已选择") if game.selected_character==name else game.text("SELECT","选择"),pos+Vector2(12,401),Vector2(208,40),func():game.selected_character=name;show_select(),true)
	button(game.text("ENTER","进入医院"),Vector2(964,620),Vector2(268,60),func():game.start_new())
	button(game.text("BACK","返回"),Vector2(40,620),Vector2(220,60),func():show_modes())

func show_keypad() -> void:
	game.state="keypad";game.player.move_stick=Vector2.ZERO;Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;clear_panels();keypad_code=""
	caption(game.text("ARCHIVE ACCESS","档案室门禁"),Vector2(430,85),28)
	keypad_display=Label.new();keypad_display.position=Vector2(430,140);keypad_display.size=Vector2(420,60);keypad_display.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;keypad_display.add_theme_font_size_override("font_size",32);panel.add_child(keypad_display);keypad_display.text="_ _ _ _ _ _"
	for i in range(9):
		var digit=str(i+1);button(digit,Vector2(430+(i%3)*140,220+(i/3)*72),Vector2(128,60),func():keypad_digit(digit),true)
	button("0",Vector2(570,436),Vector2(128,60),func():keypad_digit("0"),true)
	button(game.text("CLEAR","清除"),Vector2(430,436),Vector2(128,60),func():keypad_code="";keypad_display.text="_ _ _ _ _ _",true)
	button(game.text("OPEN","开门"),Vector2(710,436),Vector2(128,60),submit_keypad,true)
	button(game.text("BACK","返回"),Vector2(430,530),Vector2(408,54),close_keypad,true)

func keypad_digit(digit: String) -> void:
	if keypad_code.length()<6:keypad_code+=digit
	keypad_display.text=keypad_code
func submit_keypad() -> void:
	if game.secret_room.enter_code(keypad_code):close_keypad()
	else:keypad_code="";keypad_display.text=game.text("WRONG CODE","密码错误")
func close_keypad() -> void:
	game.state="play";show_hud();game.capture_mouse()

func show_hud() -> void:
	clear_panels()
	var pause=button("" if icons.has("pause") else "Ⅱ",Vector2(28,24),Vector2(60,46),func():game.pause_run(),true)
	add_icon(pause,"pause",Vector2(20,10),Vector2(20,25))
	hud_buttons.append(pause)
	fire_button=button(game.text("FIRE","开枪"),Vector2(size.x-208,size.y-249),Vector2(180,56),func():game.survival.fire(),true)
	reload_button=button(game.text("RELOAD","上弹"),Vector2(size.x-208,size.y-180),Vector2(180,48),func():game.survival.reload_weapon(),true)
	equip_button=button(game.text("STOW","收枪"),Vector2(size.x-208,size.y-118),Vector2(180,48),func():game.survival.toggle_weapon(),true)
	crouch_button=button(game.text("CROUCH","蹲下"),Vector2(size.x-408,size.y-118),Vector2(180,48),func():game.survival.toggle_crouch(),true)
	jump_button=button(game.text("JUMP","跳跃"),Vector2(size.x-408,size.y-180),Vector2(180,48),func():
		if game.hazards and game.hazards.can_stand_up():
			game.hazards.begin_stand_up()
		elif not (game.hazards and game.hazards.is_slipping()) and not game.survival.is_hidden() and not game.skills.fallen and not game.party.tripped and not game.vault_system.active and not game.arcade.rooted and not game.hound.attached:
			game.player.jump(),true)
	interact_button=button(game.text("INTERACT","互动"),Vector2(size.x*0.5-100,size.y-144),Vector2(200,54),func():game.survival.interact(),true)
	clock_button=button(game.text("ALARM READY","闹钟就绪"),Vector2(size.x-208,size.y-320),Vector2(180,56),func():game.clock_skill.throw_clock(),true)
	push_button=button(game.text("HOLD TO PUSH","按住推开"),Vector2(size.x*.5-130,size.y-220),Vector2(260,58),func():pass,true)
	sprint_button=button(game.text("SPRINT READY","奔跑就绪"),Vector2(size.x-208,size.y-320),Vector2(180,56),func():game.skills.run_skill(),true)
	rewind_button=button(game.text("REWIND","回溯"),Vector2(size.x-208,size.y-320),Vector2(180,56),func():game.skills.rewind_position(),true)
	guard_button=button(game.text("GUARD","格挡"),Vector2(size.x-208,size.y-249),Vector2(180,56),func():game.skills.guard(),true)
	blink_button=button(game.text("BLINK READY","瞬移就绪"),Vector2(size.x-208,size.y-320),Vector2(180,56),func():game.sorcerer.blink(),true)
	bandage_button=button("",Vector2(size.x*.5-130,size.y-290),Vector2(260,54),func():pass,true)
	break_button=button("",Vector2(size.x*.5-130,size.y-354),Vector2(260,54),func():pass,true)
	fire_tap_button=button("",Vector2(size.x*.5-130,size.y-418),Vector2(260,54),func():game.arcade.tap_fire(),true)
	full_map_button=button(game.text("FULL ENEMY MAP","全楼敌情"),Vector2(size.x-190,266),Vector2(168,33),func():arcade_view.map_screen(),true)
	sword_throw_button=button(game.text("THROW SWORD","掷剑"),Vector2(size.x-208,size.y-320),Vector2(180,56),func():game.sword.cast("throw"),true)
	sword_guard_button=button(game.text("SWORD PARRY","剑格挡"),Vector2(size.x-408,size.y-320),Vector2(180,56),func():game.sword.cast("guard"),true)
	stand_button=button(game.text("HOLD GET UP","按住站起"),Vector2(size.x*.5-130,size.y-220),Vector2(260,58),func():pass,true)
	for entry in [[fire_button,"fire"],[reload_button,"reload"],[equip_button,"equip"],[crouch_button,"crouch"],[jump_button,"jump"],[interact_button,"interact"],[clock_button,"skill"],[sprint_button,"skill"],[rewind_button,"skill"],[blink_button,"skill"],[sword_throw_button,"skill"],[guard_button,"guard"],[sword_guard_button,"guard"]]:
		deck.decorate(entry[0],entry[1])
	for b in [fire_button,reload_button,equip_button,crouch_button,jump_button,interact_button,clock_button,push_button,sprint_button,rewind_button,guard_button,stand_button,blink_button,bandage_button,break_button,fire_tap_button,full_map_button]:hud_buttons.append(b)
	hud_buttons.append_array([sword_throw_button,sword_guard_button])
	# Gameplay buttons have one input path. Native GUI mouse emulation must not toggle them again.
	for b in hud_buttons:b.mouse_filter=Control.MOUSE_FILTER_IGNORE;b.focus_mode=Control.FOCUS_NONE
	update_hud_controls()

func update_hud_controls() -> void:
	if not is_instance_valid(fire_button) or not game.survival:return
	var s=game.survival
	var busy: bool=s.action!="idle"
	var hai: bool=game.selected_character=="hai"
	var down: bool=game.skills.fallen or game.party.tripped or (game.hazards and game.hazards.is_slipping())
	for b in [fire_button,reload_button,equip_button]:b.visible=not hai
	blink_button.visible=game.selected_character=="sorcerer";blink_button.disabled=not game.skills.available() or game.sorcerer.cooldown>0 or game.arcade.rooted
	blink_button.text=game.text("BLINK %ds","瞬移 %d秒")%ceili(game.sorcerer.cooldown) if game.sorcerer.cooldown>0 else game.text("BLINK READY","瞬移就绪")
	sprint_button.visible=game.selected_character=="teio";sprint_button.disabled=not game.skills.available() or game.skills.sprint_cd>0 or game.arcade.rooted
	sprint_button.text=game.text("SPRINT %ds","奔跑 %d秒")%ceili(game.skills.sprint_cd) if game.skills.sprint_cd>0 else game.text("SPRINT READY","奔跑就绪")
	rewind_button.visible=hai;guard_button.visible=hai
	rewind_button.disabled=not game.skills.available() or game.skills.rewind_cd>0 or not game.skills.rewind_ready() or game.arcade.rooted
	rewind_button.text=game.text("REWIND %ds","回溯 %d秒")%ceili(game.skills.rewind_cd) if game.skills.rewind_cd>0 else (game.text("REWIND 10s","回溯10秒") if game.skills.rewind_ready() else game.text("RECORDING...","正在记录…"))
	guard_button.disabled=not game.skills.available() or game.skills.block_cd>0;guard_button.text=game.text("GUARD %ds","格挡 %d秒")%ceili(game.skills.block_cd) if game.skills.block_cd>0 else game.text("GUARD READY","格挡就绪")
	stand_button.visible=down;stand_button.text=game.text("HOLD GET UP %.1f / %.0fs","按住站起 %.1f / %.0f秒")%[game.party.recovery if game.party.tripped else game.skills.recovery,3.0 if game.party.tripped else game.skills.recovery_duration()]
	bandage_button.visible=game.arcade.bleeding and not down;bandage_button.text=game.text("HOLD BANDAGE %.1f / 10s","按住包扎 %.1f / 10秒")%game.arcade.bandage_progress
	break_button.visible=game.arcade.rooted and not down;break_button.text=game.text("HOLD BREAK FREE %.1f / 3s","按住挣脱 %.1f / 3秒")%game.arcade.break_progress
	fire_tap_button.visible=game.arcade.burning and not down;fire_tap_button.text=game.text("TAP EXTINGUISH %.1f / 5s","连续点按灭火 %.1f / 5秒")%game.arcade.fire_progress
	full_map_button.visible=game.arcade.reveal_all()
	sword_throw_button.visible=game.selected_character=="sayaka";sword_throw_button.disabled=not game.sword.available("throw")
	sword_guard_button.visible=game.selected_character=="sayaka";sword_guard_button.disabled=not game.sword.available("guard")
	sword_throw_button.text=game.text("THROW %ds","掷剑 %d秒")%ceili(game.sword.throw_cooldown) if game.sword.throw_cooldown>0 else game.text("THROW SWORD","掷剑")
	sword_guard_button.text=game.text("PARRY %ds","格挡 %d秒")%ceili(game.sword.guard_cooldown) if game.sword.guard_cooldown>0 else game.text("SWORD PARRY","剑格挡")
	var bitten: bool=game.hound and game.hound.attached
	push_button.visible=bitten;push_button.text=game.text("HOLD TO PUSH  %.1f / 6s","按住推开  %.1f / 6秒")%game.hound.push_progress if bitten else game.text("HOLD TO PUSH","按住推开")
	clock_button.visible=game.selected_character=="boundary";clock_button.disabled=busy or s.is_hidden() or game.clock_skill.cooldown>0
	clock_button.text=game.text("ALARM %ds","闹钟 %d秒")%ceili(game.clock_skill.cooldown) if game.clock_skill.cooldown>0 else game.text("ALARM READY","闹钟就绪")
	fire_button.disabled=down or (busy and s.action not in ["push","hound_grab"]) or s.is_hidden() or not s.equipped
	fire_button.text=game.text("SHOOT HOUND","射击猎犬") if bitten else game.text("FIRE","开枪")
	reload_button.disabled=down or busy or s.is_hidden() or not s.equipped or s.loaded or s.reserve<=0
	equip_button.disabled=down or busy or s.is_hidden() or bitten;equip_button.text=game.text("STOW","收枪") if s.equipped else game.text("DRAW","取枪")
	crouch_button.disabled=down or s.action=="vault" or s.hidden_kind=="cabinet" or not game.player.can_crouch;crouch_button.text=game.text("NO CROUCH","无法蹲下") if not game.player.can_crouch else (game.text("STAND","站起") if game.player.crouched else game.text("CROUCH","蹲下"))
	var can_slip_rise: bool = game.hazards != null and game.hazards.can_stand_up()
	jump_button.disabled=false if can_slip_rise else (down or s.action=="vault" or s.is_hidden() or game.player.crouched or game.arcade.rooted or bitten)
	var item=s.interaction()
	interact_button.visible=item!=null
	if item!=null:interact_button.text=game.text("LEAVE","离开柜子") if item.kind=="exit" else (game.text("KICK BOARDS","踢开木板") if item.kind=="board" else game.text("HIDE","躲进柜子"))
	if item!=null and item.kind=="door":interact_button.text=game.text("CLOSE DOOR","关门") if game.director.door_open(item.id) else game.text("OPEN DOOR","开门")
	if item!=null and item.kind=="vault":interact_button.text=game.text("VAULT","翻越")
	if item!=null and item.kind=="arcade":interact_button.text=game.text("ARCADE MACHINE","摇摇乐")
	if item!=null and item.kind=="prize_balloon":interact_button.text=game.text("POP","戳破")
	if item!=null and item.kind=="keypad":interact_button.text=game.text("ENTER CODE","输入密码")
	if item!=null and item.kind=="light_switch":interact_button.text=game.text("LIGHTS OFF","关闭本层灯") if game.world.is_floor_lights_on(game.floor_index) else game.text("LIGHTS ON","打开本层灯")

func show_pause() -> void:
	clear_panels()
	display_caption(game.text("PAUSED","已暂停"),Vector2(430,150),46)
	caption(game.text("Your progress has been saved.","游戏进度已保存。"),Vector2(430,222),19)
	button(game.text("RESUME","继续"),Vector2(430,290),Vector2(420,60),func():game.resume_run())
	button(game.text("SETTINGS","设置"),Vector2(430,366),Vector2(420,60),func():game.previous_screen="pause";game.state="settings";show_settings())
	button(game.text("SAVE & MAIN MENU","保存并返回主菜单"),Vector2(430,442),Vector2(420,60),func():game.menu())

func show_settings() -> void:
	clear_panels()
	caption(game.text("SETTINGS","设置"),Vector2(300,36),34)
	caption("LANGUAGE / 语言",Vector2(300,92),18)
	button("ENGLISH" if game.language=="en" else "简体中文",Vector2(635,84),Vector2(345,42),func():game.language="zh" if game.language=="en" else "en";game.save_settings();show_settings(),true)
	add_slider(game.text("VOLUME","音量"),138,0,1,game.volume,func(v):game.volume=v;game.save_settings())
	add_slider(game.text("BGM VOLUME","背景音乐音量"),184,0,1,game.music_volume,func(v):game.music_volume=v;game.save_settings())
	add_slider(game.text("LOOK SENSITIVITY","视角灵敏度"),230,0.001,0.008,game.sensitivity,func(v):game.sensitivity=v;game.save_settings())
	add_slider(game.text("BRIGHTNESS","亮度"),276,0.7,1.65,game.brightness,func(v):game.brightness=v;game.save_settings())
	caption(game.text("QUALITY / FRAME LIMIT","画质 / 帧率上限"),Vector2(300,328),18)
	button([game.text("LOW · 30 FPS","低 · 30 帧"),game.text("BALANCED · 60 FPS","均衡 · 60 帧"),game.text("HIGH · 60 FPS","高 · 60 帧"),game.text("ULTRA · 120 FPS","极高 · 120 帧")][clampi(game.quality,0,3)],Vector2(635,320),Vector2(345,42),func():game.quality=(game.quality+1)%4;game.save_settings();show_settings(),true)
	caption(game.text("ANTI-ALIASING","抗锯齿"),Vector2(300,378),18)
	button([game.text("OFF","关闭"),game.text("ON","开启")][game.aa],Vector2(635,370),Vector2(345,42),func():game.aa=(game.aa+1)%2;game.save_settings();show_settings(),true)
	caption(game.text("RAY TRACING","光线追踪"),Vector2(300,428),18)
	button([game.text("OFF","关闭"),game.text("ON","开启")][game.rt],Vector2(635,420),Vector2(345,42),func():game.rt=(game.rt+1)%2;game.save_settings();show_settings(),true)
	caption(game.text("HEADLAMP (KEY L)","头灯（快捷键 L）"),Vector2(300,478),18)
	button([game.text("OFF","关闭"),game.text("ON","开启")][game.headlamp],Vector2(635,470),Vector2(345,42),func():game.headlamp=(game.headlamp+1)%2;game.save_settings();show_settings(),true)
	button(game.text("TOUCH LAYOUT","调整键位"),Vector2(300,532),Vector2(325,52),deck.editor)
	button(game.text("BACK","返回"),Vector2(655,532),Vector2(325,52),func():close_settings())
	caption("Music: Dark Carnival (extended) — Machine · CC BY 3.0",Vector2(300,645),11,Color("7d8982"))
	caption("opengameart.org/content/dark-carnival · Converted to OGG",Vector2(300,662),10,Color("7d8982"))
	caption("Arcade SFX: Slap Alert / jack126guy · CC0 · slapalert.com/sounds",Vector2(300,679),10,Color("7d8982"))

func add_slider(title: String,y: float,minimum: float,maximum: float,value: float,callback: Callable) -> void:
	caption(title,Vector2(300,y+4),19)
	var slider := HSlider.new();slider.position=Vector2(635,y);slider.size=Vector2(345,38);slider.min_value=minimum;slider.max_value=maximum;slider.step=(maximum-minimum)/100.0;slider.value=value;slider.value_changed.connect(callback);panel.add_child(slider)

func close_settings() -> void:
	game.save_settings()
	if game.previous_screen=="pause":game.state="pause";show_pause()
	else:game.state="menu";show_menu()

func show_result(won: bool) -> void:
	clear_panels();Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	display_caption(game.text("YOU FOUND THE WAY OUT","你逃出了医院") if won else game.text("THE WARD KEEPS YOU","你被留在了医院"),Vector2(290,185),44,Color("ddd5bf") if won else Color("ba594d"))
	var minutes=int(game.elapsed)/60;var seconds=int(game.elapsed)%60
	caption(game.text("BOOKS %d / 150    TIME %02d:%02d    CAUGHT %d", "书本 %d / 150    时间 %02d:%02d    被抓 %d 次")%[game.collected.size(),minutes,seconds,game.deaths],Vector2(290,282),21)
	button(game.text("TRY AGAIN","再试一次"),Vector2(290,390),Vector2(690,60),func():show_modes())
	button(game.text("MAIN MENU","主菜单"),Vector2(290,468),Vector2(690,60),func():game.menu())

func _input(event: InputEvent) -> void:
	if game.state!="play":return
	if event is InputEventMouse:
		if touch_only or event.device==InputEvent.DEVICE_ID_EMULATION or Time.get_ticks_usec()-last_touch_usec<800000:
			get_viewport().set_input_as_handled();return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		var point=get_global_transform_with_canvas().affine_inverse()*event.position
		if not event.pressed and is_instance_valid(mouse_action):
			hud_release(mouse_action)
			mouse_action=null;get_viewport().set_input_as_handled();return
		if event.pressed:
			for b in hud_buttons:
				if is_instance_valid(b) and b.visible and b.get_global_rect().has_point(point):
					mouse_action=b
					if not b.disabled:
						hud_press(b)
					get_viewport().set_input_as_handled();return
	if event is InputEventScreenTouch:
		last_touch_usec=Time.get_ticks_usec()
		var point: Vector2=get_global_transform_with_canvas().affine_inverse()*event.position
		if action_fingers.has(event.index):
			if not event.pressed:
				hud_release(action_fingers[event.index])
				action_fingers.erase(event.index)
			get_viewport().set_input_as_handled();return
		if event.pressed:
			for b in hud_buttons:
				if is_instance_valid(b) and b.visible and b.get_global_rect().has_point(point):
					action_fingers[event.index]=b
					if not b.disabled:
						hud_press(b)
					get_viewport().set_input_as_handled();return
		if event.pressed and point.y>100:
			if point.distance_to(joystick_center())<135 and joystick_id<0:
				joystick_id=event.index;joystick_origin=joystick_center();update_stick(point);get_viewport().set_input_as_handled()
			elif point.x>size.x*0.48 and look_id<0:
				look_id=event.index;get_viewport().set_input_as_handled()
		elif not event.pressed:
			if event.index==joystick_id:joystick_id=-1;game.player.move_stick=Vector2.ZERO
			if event.index==look_id:look_id=-1
	if event is InputEventScreenDrag:
		last_touch_usec=Time.get_ticks_usec()
		if action_fingers.has(event.index):get_viewport().set_input_as_handled();return
		if event.index==joystick_id:
			update_stick(get_global_transform_with_canvas().affine_inverse()*event.position);get_viewport().set_input_as_handled()
		elif event.index==look_id:game.player.look(event.relative,game.sensitivity);get_viewport().set_input_as_handled()

func hud_press(b: Button) -> void:
	if b==push_button:game.hound.set_pushing(true)
	elif b==stand_button:
		if game.party.tripped:game.party.set_recovering(true)
		else:game.skills.set_recovering(true)
	elif b==bandage_button:game.arcade.bandage_held=true
	elif b==break_button:game.arcade.break_held=true
	else:b.pressed.emit()

func hud_release(b: Button) -> void:
	if b==push_button:game.hound.set_pushing(false)
	elif b==stand_button:game.skills.set_recovering(false);game.party.set_recovering(false)
	elif b==bandage_button:game.arcade.bandage_held=false
	elif b==break_button:game.arcade.break_held=false

func show_modes() -> void:arcade_view.modes()
func show_machine() -> void:
	if game.arcade.enabled:arcade_view.machine()
func close_arcade() -> void:
	game.state="play";show_hud();game.capture_mouse()

func joystick_center() -> Vector2:
	return deck.center("stick")

func update_stick(point: Vector2) -> void:
	joystick_pos=point
	var offset: Vector2=(point-joystick_center())/75.0
	game.player.move_stick=Vector2.ZERO if offset.length()<0.08 else offset.limit_length()

# Blink once every BLINK_INTERVAL seconds while playing: 0.1s close, 0.1s open.
func _process(delta: float) -> void:
	if not vignette_material or not game:return
	if game.state!="play":
		if blink_t>=0.0:
			blink_t=-1.0;blink_wait=BLINK_INTERVAL;blink_k=0.0
			vignette_material.set_shader_parameter("blink",0.0)
		return
	if blink_t<0.0:
		blink_wait-=delta
		if blink_wait>0.0:return
		blink_t=-blink_wait;blink_wait=BLINK_INTERVAL
	else:
		blink_t+=delta
	var k: float
	if blink_t<BLINK_HALF:k=blink_t/BLINK_HALF
	else:k=1.0-(blink_t-BLINK_HALF)/BLINK_HALF
	if blink_t>=BLINK_HALF*2.0:
		blink_t=-1.0;blink_wait=BLINK_INTERVAL;k=0.0
	blink_k=clampf(k,0.0,1.0)
	vignette_material.set_shader_parameter("blink",blink_k);queue_redraw()

func _draw() -> void:
	if not game or not menu_background:return
	local_map.refresh()
	var screen := Rect2(Vector2.ZERO,size)
	var playing: bool=game.state in ["play","pause","death"] or (game.state=="settings" and game.previous_screen=="pause")
	vignette.visible=playing or game.state=="intro"
	if not playing and game.state!="intro":
		draw_texture_rect(menu_background,screen,false)
		if game.state=="menu":draw_entrance_weather()
		draw_rect(screen,Color(0.003,0.01,0.008,0.27 if game.state=="menu" else 0.84))
		for i in range(9):draw_rect(Rect2(0,0,680-i*62,size.y),Color(0.005,0.012,0.01,0.055))
	if game.state in ["play","pause","settings"] and playing:
		if game.director.alarm_left>0:draw_rect(screen,Color(.38,.004,.002,.1))
		if game.skills.rewind_flash>0:draw_rect(screen,Color(.12,.35,.4,game.skills.rewind_flash*.24))
		if game.skills.reveal_left>0:draw_echo()
		if game.sorcerer.flash>0:draw_rect(Rect2(Vector2.ZERO,size),Color(.66,.5,.2,game.sorcerer.flash*.25))
		draw_actor()
		if game.survival.hidden_kind=="cabinet":draw_cabinet_view()
		draw_hud()
	if game.state=="pause" or (game.state=="settings" and game.previous_screen=="pause"):
		draw_rect(screen,Color(0.005,0.012,0.009,0.84))
	if game.state=="intro":draw_intro()
	if game.state=="death":draw_death()
	if game.state=="arcade_machine":arcade_view.draw_machine()
	if game.state=="mode":arcade_view.draw_modes()
	if game.state=="arcade_map":arcade_view.draw_maps()
	arcade_view.update_fx(status_fx)
	if game.transition>0:draw_rect(screen,Color(0,0,0,minf(1,game.transition*1.6)))
	# Very faint raster lines tie the scene and UI together.
	for y in range(0,int(size.y),4):draw_line(Vector2(0,y),Vector2(size.x,y),Color(0,0,0,0.045),1)

func draw_entrance_weather() -> void:
	var phase := entrance_phase
	var wave := TAU*phase
	# Lock the lamp and its spill to the painted fixture above the doorway.
	var lamp := Vector2(.697,.436)*size
	var flicker := .5+.24*cos(wave*3)+.16*cos(wave*7)+.1*cos(wave*13)
	var halo := size*Vector2(.115,.16)
	draw_texture_rect(soft_glow,Rect2(lamp-halo*.5,halo),false,Color(.68,.88,.46,.12+.34*flicker))
	var spill := size*Vector2(.21,.3)
	draw_texture_rect(soft_glow,Rect2(lamp+Vector2(0,.11*size.y)-spill*.5,spill),false,Color(.56,.69,.38,.09*flicker))
	for i in range(7):
		var center := size*Vector2(.06+i*.16+.045*sin(wave+i),.82+.025*cos(wave+i*2))
		var extent := size*Vector2(.34,.15+.04*sin(wave+i))
		draw_texture_rect(soft_glow,Rect2(center-extent*.5,extent),false,Color(.43,.53,.52,.14))
	for i in range(85):
		var y := fposmod(i*.618034+phase*(3+i%3),1.0)
		var x := fposmod(i*.754878-.065*y,1.0)
		var p := Vector2(x,y)*size
		var alpha := .22*smoothstep(0,.06,y)*(1.0-smoothstep(.94,1,y))
		draw_line(p,p+size*Vector2(-.001,.011+i%3*.003),Color(.63,.72,.71,alpha),1)

func draw_hud() -> void:
	var ink=Color("d7d8bd")
	draw_rect(Rect2(105,22,278,82),Color(0.015,0.026,0.024,0.78))
	if icons.has("book"):draw_texture_rect(icons.book,Rect2(121,34,27,27),false)
	write("--- / ---" if game.arcade.cursed else "%03d / 150"%game.collected.size(),Vector2(160,59),27,ink)
	write(game.text("BOOKS ERASED","书本已消失") if game.arcade.cursed else game.text("BOOKS RECOVERED","已收集书本"),Vector2(124,87),13,Color("8fa597"))
	write(game.text("VITALS / LIVES","生命状态"),Vector2(410,31),13,Color("bdc6b1"))
	var max_lives: int=game.max_lives()
	write("∞" if game.arcade.jackpot else "%d / %d"%[game.lives,max_lives],Vector2(609,31),14,ink)
	var frame := Rect2(402,39,249,49)
	var slot := Rect2(frame.position+frame.size*HEALTH_SLOT.position,frame.size*HEALTH_SLOT.size)
	draw_rect(slot,Color("1b1110"))
	var fill=Rect2(slot.position,Vector2(slot.size.x*maxf(0,float(game.lives)-game.incidents.exposure/10)/float(max_lives),slot.size.y))
	draw_rect(fill,Color("8f3029"));draw_rect(Rect2(fill.position,Vector2(fill.size.x,5)),Color("bc5040"))
	for i in range(1,max_lives):draw_line(slot.position+Vector2(slot.size.x*i/float(max_lives),0),slot.position+Vector2(slot.size.x*i/float(max_lives),slot.size.y),Color("2a1513"),2)
	if health_art:draw_texture_rect(health_art,frame,false)
	var m=int(game.elapsed)/60;var s=int(game.elapsed)%60
	write("%02d:%02d"%[m,s],Vector2(32,size.y-28),18,Color("a2ae9d"))
	if not show_touch_controls:
		var hint: String
		match game.selected_character:
			"hai":hint=game.text("WASD · Space jump · T rewind · B guard · P get up / push · C crouch · E interact · L light","WASD 移动 · Space 跳跃 · T 回溯 · B 格挡 · P 站起/推开 · C 蹲下 · E 互动 · L 头灯")
			"sayaka":hint=game.text("WASD · Space jump · Mouse/F fire · R reload · Q stow · C crouch · E interact · H throw · J parry · L light","WASD 移动 · Space 跳跃 · 鼠标/F 开枪 · R 上弹 · Q 收枪 · C 蹲下 · E 互动 · H 掷剑 · J 剑格挡 · L 头灯")
			"teio":hint=game.text("WASD · Space jump · Mouse/F fire · R reload · Q stow · E interact · Shift sprint · L light","WASD 移动 · Space 跳跃 · 鼠标/F 开枪 · R 上弹 · Q 收枪 · E 互动 · Shift 奔跑 · L 头灯")
			"sorcerer":hint=game.text("WASD · Space jump · Mouse/F fire · R reload · Q stow · C crouch · E interact · V blink · L light","WASD 移动 · Space 跳跃 · 鼠标/F 开枪 · R 上弹 · Q 收枪 · C 蹲下 · E 互动 · V 瞬移 · L 头灯")
			_:hint=game.text("WASD · Space jump · Mouse/F fire · R reload · Q stow · C crouch · E interact · G clock · L light","WASD 移动 · Space 跳跃 · 鼠标/F 开枪 · R 上弹 · Q 收枪 · C 蹲下 · E 互动 · G 闹钟 · L 头灯")
		write(hint,Vector2(126,size.y-28),12,Color("89988a"))
	else:
		var origin=joystick_center()
		draw_circle(origin,99,Color(0.01,0.025,0.02,0.6))
		draw_texture_rect(arcade_view.joystick_ring,Rect2(origin-Vector2.ONE*110,Vector2.ONE*220),false)
		var knob=origin+game.player.move_stick*59
		draw_circle(knob,27,Color("253630"));draw_arc(knob,25,0,TAU,48,Color("9d997d"),3);draw_circle(knob-Vector2(5,5),15,Color(.4,.5,.43,.3))
		for direction in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
			var point: Vector2=origin+direction*80
			draw_colored_polygon(PackedVector2Array([point+direction*5,point-direction*4+direction.orthogonal()*4,point-direction*4-direction.orthogonal()*4]),Color(0.8,0.85,0.75,0.6))
		write(game.text("MOVE","移动"),origin+Vector2(-24,121),13,Color("bac6b0"))
		write(game.text("DRAG TO LOOK","滑动转向"),Vector2(size.x-285,size.y-46),13,Color(0.7,0.8,0.7,0.45))
	var effect_y=130
	if game.arcade.balloons.haste>0:write(game.text("SPEED x2 · %ds","双倍速度 · %d秒")%ceili(game.arcade.balloons.haste),Vector2(32,effect_y),17,ink);effect_y+=28
	if game.frozen>0:write(game.text("FROZEN  %02ds","冻结  %02d 秒")%ceili(game.frozen),Vector2(32,effect_y),18,Color("80c3e4"));effect_y+=28
	if game.revealed>0:write(game.text("REVEAL  %02ds","侦测  %02d 秒")%ceili(game.revealed),Vector2(32,effect_y),18,Color("e78d7c"));effect_y+=28
	if game.immunity>0:write(game.text("SAFE  %ds","安全  %d 秒")%ceili(game.immunity),Vector2(32,effect_y),15,Color("a5b9a2"))
	if game.selected_character=="hai":
		write(game.text("UNARMED · ECHO %.1f / 12s","无枪 · 击掌感知 %.1f / 12秒")%game.skills.walking_time,Vector2(32,211),16,Color("9dbdc5"))
	else:write(game.text("CHAMBER %d / 1  ·  SPARE %d","枪膛 %d / 1  ·  备用 %d")%[1 if game.survival.loaded else 0,game.survival.reserve],Vector2(32,211),17,Color("d2be93"))
	var skill_status: String
	match game.selected_character:
		"boundary":
			skill_status=game.text("G ALARM · %ds","G 闹钟 · 冷却 %d秒")%ceili(game.clock_skill.cooldown) if game.clock_skill.cooldown>0 else game.text("G ALARM · READY","G 闹钟 · 就绪")
		"sayaka":
			var th=game.text("%ds","%d秒")%ceili(game.sword.throw_cooldown) if game.sword.throw_cooldown>0 else game.text("READY","就绪")
			var gd=game.text("%ds","%d秒")%ceili(game.sword.guard_cooldown) if game.sword.guard_cooldown>0 else game.text("READY","就绪")
			skill_status=game.text("H THROW %s · J PARRY %s","H 掷剑 %s · J 格挡 %s")%[th,gd]
		"teio":
			skill_status=game.text("SHIFT SPRINT · %ds","Shift 奔跑 · 冷却 %d秒")%ceili(game.skills.sprint_cd) if game.skills.sprint_cd>0 else game.text("SHIFT SPRINT · READY","Shift 奔跑 · 就绪")
		"hai":
			var rw=game.text("%ds","%d秒")%ceili(game.skills.rewind_cd) if game.skills.rewind_cd>0 else (game.text("READY","就绪") if game.skills.rewind_ready() else game.text("REC","记录中"))
			var gd=game.text("%ds","%d秒")%ceili(game.skills.block_cd) if game.skills.block_cd>0 else game.text("READY","就绪")
			skill_status=game.text("T REWIND %s · B GUARD %s","T 回溯 %s · B 格挡 %s")%[rw,gd]
		"sorcerer":
			skill_status=game.text("V BLINK · %ds","V 瞬移 · 冷却 %d秒")%ceili(game.sorcerer.cooldown) if game.sorcerer.cooldown>0 else game.text("V BLINK · READY","V 瞬移 · 就绪")
	if skill_status!="":write(skill_status,Vector2(32,236),15,Color("b6c9b0"))
	if game.skills.sprint_left>0:write(game.text("SPRINT · 2x SPEED · %.1fs","奔跑 · 双倍速度 · %.1f秒")%game.skills.sprint_left,Vector2(size.x*.5-155,145),18,Color("d7c992"))
	if game.sword.guarding():write(game.text("SWORD GUARD · %.1fs","剑格挡 · %.1f秒")%maxf(0,3.35-game.sword.phase_time),Vector2(size.x*.5-115,145),18,Color("b8d9eb"))
	if game.skills.block_left>0:write(game.text("GUARD · %.1fs","格挡保护 · %.1f秒")%game.skills.block_left,Vector2(size.x*.5-90,145),18,Color("9cc9cd"))
	if game.skills.fallen:write(game.text("DOWNED · ANOTHER HIT IS FATAL","已倒地 · 再次受击将死亡"),Vector2(size.x*.5-180,145),18,Color("e6ad91"))
	if game.hazards.slow_left>0:write(game.text("WET FLOOR · SLOWED %.1fs","湿滑减速 · %.1f秒")%game.hazards.slow_left,Vector2(32,265),16,Color("8bb8c8"))
	if game.hazards.is_slipping():
		if game.hazards.can_stand_up():write(game.text("SLIPPED · PRESS SPACE TO GET UP","已滑倒 · 按空格起身"),Vector2(size.x*.5-155,145),19,Color("9ed7e6"))
		elif game.hazards.slip_state=="rising":write(game.text("GETTING UP...","正在起身…"),Vector2(size.x*.5-70,145),18,Color("b6dfc8"))
	if game.incidents.exposure>0:
		write(game.text("TOXIC EXPOSURE  %.1f / 10s","毒气暴露  %.1f / 10秒")%game.incidents.exposure,Vector2(32,295),17,Color("c5d67c"))
		write(game.text("LEAVE THE GREEN ZONE","立即离开绿色区域") if game.incidents.in_gas else game.text("CLEAR AIR · RECOVERING","安全空气 · 正在恢复"),Vector2(32,320),14,Color("a1b978"))
	if game.floor_index==0 and game.incidents.gas_left>0:write(game.text("GAS LEAK  %ds","毒气泄漏  %d秒")%ceili(game.incidents.gas_left),Vector2(32,265),15,Color("bfcc72"))
	if game.floor_index==2 and game.incidents.quake_left>0:write(game.text("QUAKE · DETOUR  %ds","地震 · 需绕路  %d秒")%ceili(game.incidents.quake_left),Vector2(32,265),16,Color("dfb17d"))
	if game.hound.attached:write(game.text("HOUND GRIP · HOLD PUSH","猎犬咬住 · 按住推开") if game.selected_character=="hai" else game.text("HOUND GRIP · HOLD PUSH OR SHOOT","猎犬咬住 · 按住推开或射击"),Vector2(size.x*.5-190,244),17,Color("d6b693"))
	if game.clock_skill.is_active():write(game.text("CLOCK LURE · %02ds · F%d","闹钟引怪 · %02d秒 · %d层")%[ceili(game.clock_skill.ringing_left),game.clock_skill.floor_index+1],Vector2(size.x*.5-140,210),17,Color("e3c080"))
	if game.director.alarm_left>0:
		draw_rect(Rect2(size.x*.5-205,90,410,29),Color(.18,.002,.002,.9))
		write(game.text("RED ALERT · SAME SPEED · %02ds","红色警报 · 怪物同速 · %02d 秒")%ceili(game.director.alarm_left),Vector2(size.x*.5-190,111),17,Color("f6b59b"))
	if game.survival.is_hidden():write(game.text("VENT · THE CLOWN CAN ENTER","通风管 · 小丑仍可追入") if game.survival.hidden_kind=="vent" else game.text("HIDDEN · TRACKING LOST","已躲藏 · 索敌丢失"),Vector2(size.x*0.5-155,150),17,Color("e1b28a") if game.survival.hidden_kind=="vent" else Color("a6d5bb"))
	elif game.survival.search_suppression>0:write(game.text("TRAIL LOST  %ds","失锁中  %d 秒")%ceili(game.survival.search_suppression),Vector2(size.x*0.5-88,132),17,Color("9bcbb0"))
	if game.notice_timer>0:
		var width=font.get_string_size(game.notice,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x
		draw_rect(Rect2((size.x-width)/2-20,size.y-66,width+40,42),Color(0.012,0.025,0.02,0.88))
		write(game.notice,Vector2((size.x-width)/2,size.y-36),19,ink)
	draw_minimap();arcade_view.draw_status()
	var aim_color=Color("e1a274") if game.survival.hit_flash>0 else Color(0.75,0.85,0.75,0.65)
	draw_line(size*0.5-Vector2(5,0),size*0.5+Vector2(5,0),aim_color)
	draw_line(size*0.5-Vector2(0,5),size*0.5+Vector2(0,5),aim_color)
	if game.threat>0.55 and game.frozen<=0:
		write(game.text("SOMETHING IS CLOSE","它就在附近"),Vector2(size.x/2-90,178),15,Color(0.8,0.35,0.27,0.4+sin(game.elapsed*5)*0.15))

func draw_minimap() -> void:
	local_map.position=Vector2(size.x-190,48);local_map.refresh()
	draw_rect(Rect2(local_map.position-Vector2(10,31),Vector2(188,232)),Color(.012,.025,.022,.93))
	draw_texture_rect(arcade_view.minimap_frame,Rect2(local_map.position-Vector2(14,35),Vector2(196,240)),false)
	write(game.text("F%d / NEARBY","%d 层 / 附近")%(game.floor_index+1),local_map.position+Vector2(0,-9),13,Color("a5b59e"))
	write(game.text("YOU ARE AT THE CENTRE","你位于地图中心"),local_map.position+Vector2(0,190),11,Color("a5b59e"))

func draw_actor() -> void:
	var s=game.survival
	if s.hidden_kind=="cabinet":return
	if game.hazards.is_slipping():return
	var character: String=game.selected_character
	var bob=sin(game.player.bob)*3.0 if game.player.walking and game.state=="play" else 0.0
	if game.party.tripped:
		if character=="hai":draw_frame(hai_sheet,3,3,7 if game.party.recovery<2.2 else 8,.92,size.y*.12)
		else:draw_frame(vault_sheets[character],3,2,4 if game.party.recovery<2.2 else 5,.92,size.y*.12)
		return
	if game.skills.fallen:
		if character!="hai":draw_frame(vault_sheets[character],3,2,4 if game.skills.recovery<game.skills.recovery_duration()*.7 else 5,.8,size.y*.25);return
		if game.skills.fall_time<.18:draw_frame(guard_sheet,2,2,1,.8,size.y*.25)
		else:draw_frame(hai_sheet,3,3,8 if game.skills.recovery>4.4 else 7,.8,size.y*.25)
		return
	if (game.hound.attached or game.hound.release_left>0) and grip_sheets.has(character) and s.action!="fire":
		var pose=hound_pose(character)
		var lunge=(1-smoothstep(0,.25,game.hound.pose_time))*size.y*.13 if game.hound.attached else 0.0
		var shake=sin(game.hound.pose_time*11)*2.0 if game.hound.attached else 0.0
		draw_frame(pose.sheet,3,2,pose.frame,.69,size.y*.32+lunge+shake);return
	if character=="sorcerer" and s.action=="blink":
		draw_frame(blink_sheet,2,2,1 if s.action_time<.1 else (2 if s.action_time<.32 else 3),.9,size.y*.1);return
	if character=="sayaka" and s.action in ["sword_throw","sword_guard"]:
		var sheet: Texture2D=game.sword.draw_sheet if s.action=="sword_throw" else game.sword.guard_sheet
		if s.action=="sword_guard":draw_frame(sheet,3,2,game.sword.frame(),1.02,-size.y*.02+8)
		else:draw_frame(sheet,3,2,game.sword.frame(),.94,size.y*.06)
		return
	if s.action=="run" and run_sheet:
		draw_running_arms();return
	if character=="hai" and s.action=="guard":
		var guard_frame=0 if s.action_time<.18 else (3 if game.skills.block_left<.18 else 1)
		draw_frame(guard_sheet,2,2,guard_frame,.88,size.y*.12+sin(game.elapsed*1.4)*1.2);return
	if character=="hai" and s.action in ["rewind","clap"]:
		var frame=(1 if s.action_time<.35 else 2) if s.action=="rewind" else (5 if s.action_time<.28 or s.action_time>.6 else 6)
		draw_frame(hai_sheet,3,3,frame,.9,size.y*.1+bob);return
	if s.action=="push" and push_sheets.has(character):
		var sheet: Texture2D=push_sheets[character];var progress: float=game.hound.push_progress
		var frame=clampi(int(progress/6*6),0,5)
		if progress>1.8 and progress<4.5:frame=2+int(game.hound.push_time*2)%2
		var cell=sheet.get_size()/Vector2(3,2);overlay_atlas.atlas=sheet;overlay_atlas.region=Rect2(Vector2(frame%3,frame/3)*cell,cell);var height=size.y*.72;var width=height*cell.x/cell.y
		draw_texture_rect(overlay_atlas,Rect2(Vector2((size.x-width)*.5,size.y*.36+sin(game.hound.push_time*9)*2),Vector2(width,height)),false,Color(.8,.82,.78,1));return
	if s.action=="vault" and vault_sheets.has(character):
		var sheet: Texture2D=vault_sheets[character];var frame=clampi(int(s.action_time/game.vault_system.duration*6),0,5)
		var cell=sheet.get_size()/Vector2(3,2);overlay_atlas.atlas=sheet;overlay_atlas.region=Rect2(Vector2(frame%3,frame/3)*cell,cell)
		var width=size.y*cell.x/cell.y
		draw_texture_rect(overlay_atlas,Rect2(Vector2((size.x-width)*.5,0),Vector2(width,size.y)),false,Color(.72,.76,.73,1));return
	if s.action=="clock" and clock_sheet:
		var frame=0
		for threshold in [.2,.45,.75,.95,1.25]:
			if s.action_time>=threshold:frame+=1
		var cell=clock_sheet.get_size()/Vector2(3,2);overlay_atlas.atlas=clock_sheet;overlay_atlas.region=Rect2(Vector2(frame%3,frame/3)*cell,cell)
		var width=size.y*cell.x/cell.y
		draw_texture_rect(overlay_atlas,Rect2(Vector2(size.x-width,bob),Vector2(width,size.y)),false,Color(.8,.82,.78,1));return
	if s.action=="kick" and kick_sheets.has(character):
		var sheet: Texture2D=kick_sheets[character]
		var frame: int=clampi(int(s.action_time/0.68*3),0,2)
		overlay_atlas.atlas=sheet;overlay_atlas.region=Rect2(Vector2(frame*sheet.get_width()/3.0,0),Vector2(sheet.get_width()/3.0,sheet.get_height()))
		var height=size.y*(.72 if frame==1 else .85) if character=="sorcerer" else size.y
		draw_texture_rect(overlay_atlas,Rect2(Vector2((size.x-height)*.5,size.y-height),Vector2.ONE*height),false,Color(0.8,0.82,0.78,1));return
	if (s.equipped or s.action=="draw") and weapon_sheets.has(character):
		var frame=0
		if s.action=="fire":frame=1 if s.action_time<0.11 else (2 if s.action_time<0.25 else 0)
		elif s.action=="reload":frame=3 if s.action_time<0.45 else (4 if s.action_time<1.12 else 5)
		elif s.action=="stow":frame=6 if s.action_time<0.29 else 7
		elif s.action=="draw":frame=8 if s.action_time<0.4 else 0
		var sheet: Texture2D=weapon_sheets[character]
		var cell: Vector2=sheet.get_size()/3.0
		overlay_atlas.atlas=sheet;overlay_atlas.region=Rect2(Vector2(frame%3,frame/3)*cell,cell)
		var viewmodel := Rect2(size*0.2+Vector2(0,bob),size*0.8)
		draw_texture_rect(overlay_atlas,viewmodel,false,Color(0.85,0.87,0.82,1.0-blink_k))
		if s.action=="fire" and s.action_time<0.095 and character!="sorcerer":
			var muzzle=viewmodel.position+viewmodel.size*Vector2(0.407,0.307)
			var rays := PackedVector2Array()
			for i in range(12):
				var radius=35.0 if i%2==0 else 10.0
				rays.append(muzzle+Vector2(cos(i*TAU/12),sin(i*TAU/12))*radius)
			draw_colored_polygon(rays,Color("eda34b"));draw_circle(muzzle,9,Color("fff3c4"))
		return
	if character=="sorcerer":draw_frame(blink_sheet,2,2,0,1,bob)
	elif character=="hai":draw_frame(hai_sheet,3,3,0,1,bob)
	elif hands.has(character):draw_texture_rect(hands[character],Rect2(Vector2(0,bob),size),false,Color(0.72,0.76,0.73,1.0-blink_k))

func hound_pose(character: String) -> Dictionary:
	var frame=1;var sheet: Texture2D=grip_sheets[character]
	if game.hound.release_left>0:frame=4 if game.hound.release_left>.32 else 5
	elif game.hound.pose_time<.25:frame=0
	elif character=="sorcerer" and game.hound.push_progress>0:
		sheet=push_sheets[character];frame=clampi(int(game.hound.push_progress),0,5)
	elif game.hound.push_progress>5:frame=3
	elif game.hound.push_progress>0:frame=2+int(game.hound.push_time*3)%2
	else:frame=1+int(game.hound.pose_time*1.8)%2
	return {"sheet":sheet,"frame":frame}

func draw_frame(sheet: Texture2D,columns: int,rows: int,frame: int,height_scale: float,y: float) -> void:
	var cell=sheet.get_size()/Vector2(columns,rows);overlay_atlas.atlas=sheet;overlay_atlas.region=Rect2(Vector2(frame%columns,frame/columns)*cell,cell)
	var height=size.y*height_scale;var width=height*cell.x/cell.y
	draw_texture_rect(overlay_atlas,Rect2(Vector2((size.x-width)*.5,y),Vector2(width,height)),false,Color(.8,.82,.78,1.0-blink_k))

func draw_running_arms() -> void:
	var height=size.y*.84;var half=height;var x=(size.x-half*2)*.5;var phase: float=game.skills.sprint_phase
	var gate=smoothstep(0,.25,minf(5-game.skills.sprint_left,game.skills.sprint_left));var y=size.y*(.23+.4*(1-gate))
	var lift=sin(phase)*size.y*.022*gate;var side=cos(phase)*2.5*gate
	draw_texture_rect(run_left,Rect2(Vector2(x+side,y+lift),Vector2(half,height)),false,Color(.8,.82,.78,1.0-blink_k))
	draw_texture_rect(run_right,Rect2(Vector2(x+half-side,y-lift),Vector2(half,height)),false,Color(.8,.82,.78,1.0-blink_k))

func draw_echo() -> void:
	var target=game.skills.reveal_target()
	if target==null:return
	var camera: Camera3D=game.player.camera;var point: Vector3=target.pos+Vector3.UP*(1.4+game.vault_system.enemy_elevation(target.pos,target.floor))
	if target.floor==game.floor_index and not camera.is_position_behind(point):
		var sprite: Sprite3D=target.sprite;var cell=sprite.texture.get_size()/Vector2(sprite.hframes,sprite.vframes)
		var center: Vector3=sprite.global_position;var right=camera.global_basis.x*cell.x*sprite.pixel_size*sprite.scale.x*.5;var up=camera.global_basis.y*cell.y*sprite.pixel_size*sprite.scale.y*.5
		var top=camera.unproject_position(center-right+up);var bottom=camera.unproject_position(center+right-up)
		var art=atlas_region(sprite.texture,Rect2(Vector2(sprite.frame%sprite.hframes,sprite.frame/sprite.hframes)*cell,cell))
		var opacity=.22*smoothstep(0,.2,2-game.skills.reveal_left)*smoothstep(0,.3,game.skills.reveal_left)
		draw_texture_rect(art,Rect2(top,bottom-top),false,Color(.7,.85,.86,opacity))

func draw_cabinet_view() -> void:
	var previous=0.0
	for y in [size.y*0.24,size.y*0.46,size.y*0.68]:
		draw_rect(Rect2(0,previous,size.x,y-previous),Color(0.005,0.012,0.009,0.98))
		draw_line(Vector2(0,y),Vector2(size.x,y),Color("48544b"),4);previous=y+32
	draw_rect(Rect2(0,previous,size.x,size.y-previous),Color(0.005,0.012,0.009,0.98))

func draw_intro() -> void:
	var t=game.intro_time
	if t<1.7:
		draw_rect(Rect2(Vector2.ZERO,size),Color("030807"))
		write("Made with",Vector2(size.x/2-87,size.y/2-25),24,Color("9bafa3"))
		write("GODOT",Vector2(size.x/2-105,size.y/2+34),46,Color("c4d8ce"))
	if t>1.7 and t<3.3:
		write(game.text("RECOVER THE BOOKS. RETURN HERE.","找回所有书本，再回到这里。"),Vector2(size.x/2-226,size.y-82),20)
	if t>5.7:draw_rect(Rect2(Vector2.ZERO,size),Color(0,0,0,clampf((6.2-t)*0.9,0,0.45)))

func draw_death() -> void:
	if game.death_cause in ["fire","bomb"]:
		draw_rect(Rect2(Vector2.ZERO,size),Color(.12,.014,.004,.97));write(game.text("BURNED" if game.death_cause=="fire" else "BLAST CAUGHT YOU","被火焰吞没" if game.death_cause=="fire" else "被爆炸击中"),Vector2(45,75),39,Color("dcb48c"));return
	if game.death_cause=="gas":
		draw_rect(Rect2(Vector2.ZERO,size),Color(.015,.027,.002,.97));write(game.text("TOXIC EXPOSURE","毒气致命"),Vector2(45,75),42,Color("c6ce99"));write(game.text("%d LIVES REMAIN","剩余 %d 条命")%game.lives,Vector2(48,113),18,Color("b0b773"));return
	draw_rect(Rect2(Vector2.ZERO,size),Color(0.18,0.006,0.004,0.93))
	var side=size.y*(0.9+game.death_time*0.17)
	var shake=Vector2(sin(game.death_time*93)*9,cos(game.death_time*81)*7)
	draw_texture_rect(game.caught_texture if game.caught_texture else monster_texture,Rect2((size-Vector2.ONE*side)/2+shake,Vector2.ONE*side),false)
	write(game.text("CAUGHT","被抓住了"),Vector2(45,75),42,Color("ead1b7"))
	write(game.text("%d LIVES REMAIN","剩余 %d 条命")%game.lives,Vector2(48,113),18,Color("d58268"))
