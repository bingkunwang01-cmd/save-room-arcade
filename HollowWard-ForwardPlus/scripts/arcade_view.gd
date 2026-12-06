extends RefCounted
var ui
var game
var symbols: Texture2D
var minimap_frame: Texture2D
var joystick_ring: Texture2D
var character_frame: Texture2D
var carnival
func make_status_fx() -> ColorRect:
	var overlay=ColorRect.new();overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE;overlay.show_behind_parent=true;overlay.visible=false
	var shader=Shader.new();shader.code="""shader_type canvas_item;
uniform sampler2D view_texture : hint_screen_texture, filter_linear;
uniform float bleed = 0.0;
uniform float burn = 0.0;
void fragment(){vec2 d=vec2(.003,.002)*bleed;vec3 c=texture(view_texture,SCREEN_UV).rgb*.28;
c+=(texture(view_texture,SCREEN_UV+d).rgb+texture(view_texture,SCREEN_UV-d).rgb+texture(view_texture,SCREEN_UV+vec2(d.x,-d.y)).rgb+texture(view_texture,SCREEN_UV+vec2(-d.x,d.y)).rgb)*.18;
float edge=smoothstep(.25,.9,length(UV-.5)*1.8);c=mix(c,vec3(.25,.002,.009),bleed*(.13+edge*.25));c=mix(c,vec3(.45,.045,.002),burn*edge*(.14+.03*sin(TIME*7.)));COLOR=vec4(c,1.);}"""
	var material=ShaderMaterial.new();material.shader=shader;overlay.material=material;return overlay
func update_fx(overlay: ColorRect) -> void:
	overlay.visible=game.arcade.enabled and (game.arcade.bleeding or game.arcade.burning) and game.state in ["play","pause"]
	if overlay.visible:overlay.material.set_shader_parameter("bleed",1.0 if game.arcade.bleeding else 0.0);overlay.material.set_shader_parameter("burn",1.0 if game.arcade.burning else 0.0)
func _init(target) -> void:
	ui=target;game=ui.game;symbols=load("res://assets/arcade_symbols.png");minimap_frame=load("res://assets/ui_minimap_frame.png");joystick_ring=load("res://assets/ui_joystick_ring.png");character_frame=load("res://assets/ui_character_frame.png")
func modes() -> void:
	game.state="mode";ui.clear_panels()
	ui.caption(game.text("CHOOSE A MODE","选择游戏模式"),Vector2(90,75),36)
	ui.caption(game.text("CLASSIC HOSPITAL","经典医院"),Vector2(145,208),27)
	ui.caption(game.text("The original three-floor hunt and 150 books.","原有三层医院追逐，收集150本书。"),Vector2(115,270),17)
	ui.button(game.text("PLAY CLASSIC","经典模式"),Vector2(115,358),Vector2(450,65),func():game.selected_mode="classic";game.state="select";ui.show_select())
	ui.caption(game.text("ARCADE MACHINE","游戏机模式"),Vector2(735,208),27,Color("d0ab68"))
	ui.caption(game.text("3 starting spins. Every 15 books earns one spin.","初始3次摇奖，每收集15本书增加1次。"),Vector2(705,270),16)
	ui.caption(game.text("3 non-empty results break the machine.","累计3次非空奖后，机器永久报废。"),Vector2(705,306),14,Color("c19b87"))
	ui.button(game.text("PLAY ARCADE","游戏机模式"),Vector2(705,358),Vector2(450,65),func():game.selected_mode="arcade";game.state="select";ui.show_select())
	ui.caption(game.text("1.5% EMPTY","空奖1.5%"),Vector2(825,442),12,Color("c27f6b"))
	ui.caption(game.text("PRIZES CAN HARM YOU","奖品包含负面效果"),Vector2(825,466),12,Color("c27f6b"))
	ui.button(game.text("BACK","返回"),Vector2(90,595),Vector2(310,58),func():game.menu(),true)
func machine() -> void:
	game.state="arcade_machine";game.player.move_stick=Vector2.ZERO;Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;ui.clear_panels()
	var title=ui.display_caption(game.text("THE LUCK ENGINE","命运摇摇乐"),Vector2(0,55),33,Color("d7c084"))
	var counter=ui.display_caption(game.text("CREDITS %d    PRIZES %d / 3","机会 %d    已中奖 %d / 3")%[game.arcade.credits,game.arcade.wins],Vector2(0,108),20)
	for line in [title,counter]:line.position.x=(ui.size.x-line.get_minimum_size().x)*.5
	var positive=game.text("POSITIVE OUTCOMES","正面奖品");var negative=game.text("NEGATIVE OUTCOMES","负面奖品")
	ui.display_caption(positive,Vector2(24+(330-ui.font.get_string_size(positive,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x)*.5,178),19,Color("a0cba9"))
	ui.display_caption(negative,Vector2(926+(330-ui.font.get_string_size(negative,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x)*.5,178),19,Color("ce8c80"))
	for i in range(9):
		var a=game.arcade.RESULTS[i];var b=game.arcade.RESULTS[i+9]
		ui.display_caption("%s  %.1f%%"%[game.text(a[3],a[4]),a[1]/100.0],Vector2(85,215+i*33),14,Color("bbd1b8"))
		ui.display_caption("%s  %.1f%%"%[game.text(b[3],b[4]),b[1]/100.0],Vector2(986,215+i*33),14,Color("d4b3a2"))
	var label=game.text("SPIN","摇奖")
	if game.arcade.broken():label=game.text("OUT OF ORDER","机器已报废")
	elif game.arcade.cursed:label=game.text("THE MACHINE IS SILENT","机器已沉寂")
	elif not game.arcade.pending.is_empty():label=game.text("SPINNING...","摇奖中…")
	var spin=ui.button(label,Vector2(455,463),Vector2(370,65),func():game.arcade.spin();machine())
	spin.disabled=not game.arcade.can_spin()
	ui.button(game.text("RETURN TO HOSPITAL","返回医院"),Vector2(455,548),Vector2(370,56),func():ui.close_arcade(),true)
	ui.caption(game.text("EMPTY 1.5% · NO GUARANTEE","空奖1.5% · 无保底"),Vector2(468,644),13,Color("ab9b80"))
	ui.caption(game.text("EVERY SPIN USES ONE CREDIT","每次摇奖消耗1次机会"),Vector2(468,666),12,Color("ab9b80"))
func symbol(id_value: int,rect: Rect2) -> void:
	var cell=symbols.get_size()/Vector2(5,4);var atlas=AtlasTexture.new();atlas.atlas=symbols;atlas.region=Rect2(Vector2(id_value%5,id_value/5)*cell,cell);ui.draw_texture_rect(atlas,rect,false)
func draw_machine() -> void:
	if not carnival:carnival=preload("res://scripts/arcade_carnival_ui.gd").new(self)
	carnival.draw_machine()
	var a=game.arcade
	for i in range(3):
		var rect=Rect2(455+i*125,190,115,138);ui.draw_rect(rect,Color("111c18"));ui.draw_texture_rect(minimap_frame,rect,false)
		var index=int(a.result(a.last_result)[2]) if not a.last_result.is_empty() else [0,8,7][i]
		if not a.pending.is_empty():index=int(a.result(a.pending)[2]) if a.spin_left<=[.8,.4,.08][i] else (int((2.6-a.spin_left)*18)+i*7)%19
		symbol(index,Rect2(rect.position+Vector2(15,26),Vector2(85,85)))
	if not a.pending.is_empty():ui.write(game.text("LET THE REELS DECIDE...","让命运转动……"),Vector2(463,376),20,Color("c9bb91"))
	elif not a.last_result.is_empty():
		var r=a.result(a.last_result);ui.write(game.text(r[3],r[4]),Vector2(463,376),23,Color("e1bd77") if int(r[2])<9 else Color("db9382"));ui.write(description(a.last_result),Vector2(455,418),13,Color("b8bba5"))
func draw_modes() -> void:
	if not carnival:carnival=preload("res://scripts/arcade_carnival_ui.gd").new(self)
	carnival.draw_modes()
func description(id_value: String) -> String:
	var en={"strawberry":"+1 life","blueberry":"+5 cartridges (armed characters)","cherry":"1.25x speed · 10 minutes","orange":"Invulnerable · 1 minute","banana":"Enemies at 0.7x speed · 5 minutes","grape":"Reveal all enemies · 10 minutes","pear":"Block the next 10 attacks","diamond":"2x speed · half cooldowns · +3 lives","777":"Unlimited gun / revival · 2x speed · 10s skills","worm":"A second worm inhabits floor two","moth":"2 swarms per minute · maximum 4","eye":"All enemies track you and gain sight bursts","black":"Black pursuers resist bullets and alarm lure","tentacle":"Rooted obstacles grow every 30 seconds","knife":"5 knife bears · hold bandage 10s if cut","fire":"Pursuers launch straight fireballs every 5s","bomb":"Interior walls vanish · a bomber arrives","666":"YOU ARE CURSED · NO ESCAPE","empty":"Nothing happens. This does not count as a prize."}
	var zh={"strawberry":"额外获得1条命","blueberry":"持枪角色增加5发子弹","cherry":"移动速度1.25倍，持续10分钟","orange":"无敌1分钟","banana":"全体怪物速度0.7倍，持续5分钟","grape":"可查看全图敌人，持续10分钟","pear":"抵挡接下来10次攻击","diamond":"双倍速度、技能冷却减半、生命加3","777":"无限弹药与复活、双倍速度、技能冷却10秒","worm":"二楼出现另一条分节蠕虫","moth":"每分钟刷新2群，最多同时4群","eye":"全体怪物追踪你，看到你时短暂加速","black":"黑色追逐者免疫子弹和闹钟引诱","tentacle":"每30秒长出一只触手，最多9只","knife":"出现5只刀子熊，受伤后按住包扎10秒","fire":"追逐者每5秒发射直线火球","bomb":"内部墙体消失，巨型炸弹人出现","666":"你被诅咒了，已无法通关","empty":"什么也没有发生，不计入中奖次数。"}
	return str(zh.get(id_value,"")) if game.language=="zh" else str(en.get(id_value,""))
func map_screen() -> void:
	if not game.arcade.reveal_all():return
	game.state="arcade_map";game.player.move_stick=Vector2.ZERO;Input.mouse_mode=Input.MOUSE_MODE_VISIBLE;ui.clear_panels();ui.caption(game.text("ENEMY RECONNAISSANCE","全楼敌情地图"),Vector2(60,60),31)
	for f in range(3):ui.caption(game.text("FLOOR %d","第 %d 层")%(f+1),Vector2(105+f*402,135),21)
	ui.button(game.text("RETURN","返回游戏"),Vector2(470,605),Vector2(340,58),func():ui.close_arcade(),true)
func draw_maps() -> void:
	for f in range(3):
		var rect=Rect2(55+f*402,180,366,366);ui.draw_rect(rect,Color("0b1713"));ui.draw_texture_rect(minimap_frame,rect.grow(9),false)
		var scale_value=9.0;var origin=rect.position+Vector2(16,34)
		for cell in game.map.grids[f]:
			if cell.x<0:continue
			ui.draw_rect(Rect2(origin+Vector2(cell.x,cell.y)*scale_value,Vector2.ONE*scale_value),Color("415447"))
		for target in game.arcade.all_targets():
			if target.floor!=f:continue
			ui.draw_circle(origin+Vector2(target.pos.x,target.pos.z)/game.map.TILE*scale_value,3.5,Color("e28269"))
		if f==1 and not game.arcade.cursed:ui.draw_circle(origin+Vector2(game.hound.position.x,game.hound.position.z)/game.map.TILE*scale_value,3.5,Color("d8b07c"))
		if f==game.floor_index:ui.draw_circle(origin+Vector2(game.player.position.x,game.player.position.z)/game.map.TILE*scale_value,4,Color("d8f4bd"))
func draw_status() -> void:
	var a=game.arcade
	if not a.enabled:return
	if a.cursed:
		var width=ui.font.get_string_size("YOU ARE CURSED",HORIZONTAL_ALIGNMENT_LEFT,-1,32).x
		ui.write("YOU ARE CURSED",Vector2((ui.size.x-width)*.5,122),32,Color("a92227"))
		for i in range(12):
			var x=ui.size.x*.5-146+i*25;ui.draw_line(Vector2(x,126),Vector2(x+1,130+(i*7)%14),Color(.5,.025,.025,.9),2)
		return
	ui.write(game.text("ARCADE %d  ·  PRIZES %d/3","摇奖机会 %d  ·  已中奖 %d/3")%[a.credits,a.wins],Vector2(32,320),14,Color("ceb27c"))
	var rows: Array=[]
	for entry in [[a.cherry_left,game.text("CHERRY","樱桃")],[a.orange_left,game.text("INVINCIBLE","无敌")],[a.banana_left,game.text("SLOW ENEMIES","怪物减速")],[a.grape_left,game.text("RECON","侦测")]]:
		if entry[0]>0:rows.append("%s  %ds"%[entry[1],ceili(entry[0])])
	if a.shields>0:rows.append(game.text("SHIELD ×%d","护盾 ×%d")%a.shields)
	if a.diamond:rows.append(game.text("DIAMOND","钻石"))
	if a.jackpot:rows.append(game.text("777 · INFINITE REVIVAL","777 · 无限复活"))
	if a.bleeding:rows.append(game.text("BLEEDING","正在失血"))
	if a.burning:
		rows.append(game.text("BURNING · %ds","着火 · %d秒")%ceili(12-a.fire_idle))
		for x in [8,ui.size.x-85]:symbol(15,Rect2(x,ui.size.y-140,76,115))
	if a.moth_slow>0:rows.append(game.text("MOTHS · %.1fs","飞蛾减速 %.1f秒")%a.moth_slow)
	for i in range(rows.size()):ui.write(rows[i],Vector2(32,345+i*22),12,Color("d0b798"))
