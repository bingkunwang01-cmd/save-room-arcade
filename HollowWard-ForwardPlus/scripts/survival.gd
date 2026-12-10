extends RefCounted
var game
var equipped=true
var loaded=true
var reserve=1
var action="idle"
var action_time=0.0
var action_length=0.0
var kick_target=-1
var kick_applied=false
var ammo_taken: Array=[]
var broken: Array=[]
var hidden_kind=""
var hidden_id=""
var hide_return := Vector3.ZERO
var search_suppression=0.0
var hit_flash=0.0
var lost_origin := Vector3i.ZERO

func _init(owner_game) -> void:
	game=owner_game

func reset() -> void:
	equipped=true;loaded=true;reserve=1;action="idle";action_time=0;ammo_taken=[];broken=[];hidden_kind="";hidden_id="";search_suppression=0;hit_flash=0
	game.map.apply_barriers(broken);game.player.collision_mask=7;game.player.set_crouched(false);game.player.camera.position.y=game.player.standing_eye;lost_origin=game.map.entry
	if game.selected_character=="hai":equipped=false;loaded=false;reserve=0

func enforce_loadout() -> void:
	if game.selected_character!="hai":return
	equipped=false;loaded=false;reserve=0
	for item in game.map.ammo:
		if item.cell.y==game.floor_index:game.world.remove_feature("ammo_%d"%item.id)

func update(dt: float) -> void:
	search_suppression=maxf(0,search_suppression-dt);hit_flash=maxf(0,hit_flash-dt)
	if action not in ["idle","vault","push","run","guard","down","sword_throw","sword_guard","party_trip","slip"]:
		action_time+=dt
		if action=="clock" and action_time>=.75 and not game.clock_skill.released:game.clock_skill.launch()
		if action=="kick" and action_time>=0.28 and not kick_applied:
			kick_applied=true;break_barrier(kick_target)
		if action_time>=action_length:
			if action=="reload" and reserve>0:reserve-=1;game.arcade.bonus_ammo=maxi(0,game.arcade.bonus_ammo-1);loaded=true
			if action=="stow":equipped=false
			if action=="draw":equipped=true
			action="idle";action_time=0;game.save_run()
	for item in game.map.ammo:
		if game.selected_character=="hai":break
		if item.cell.y==game.floor_index and not ammo_taken.has(item.id) and game.player.position.distance_to(game.map.world(item.cell))<(3.1 if game.selected_character=="sorcerer" else 1.6) and (game.selected_character!="sorcerer" or game.pickup_visible(game.map.world(item.cell))):
			ammo_taken.append(item.id);reserve+=1;game.world.remove_feature("ammo_%d"%item.id);game.sound("ammo",-6);game.notify(game.text("CARTRIDGE +1","子弹 +1"));game.save_run()
	if hidden_kind!="cabinet":
		var cell: Vector3i=game.map.cell_at(game.player.position,game.floor_index)
		var in_vent: bool=game.map.vent_cells[game.floor_index].has(Vector2i(cell.x,cell.z))
		if in_vent and game.player.crouched and hidden_kind!="vent":
			hidden_kind="vent";hidden_id=game.map.vent_cells[game.floor_index][Vector2i(cell.x,cell.z)];equipped=false
			if action!="guard":action="idle"
			lose_target()
		elif not in_vent and hidden_kind=="vent":exit_hiding()

func lose_target() -> void:
	lost_origin=game.map.nearest(hide_return if hidden_kind=="cabinet" else game.player.position,game.floor_index)
	search_suppression=8.0;game.knowledge=0;game.threat=0
	for monster in game.monsters:monster.repath=0;monster.route=PackedInt64Array()
	if game.arcade.cursed:game.notify(game.text("NO REFUGE · THE DEMON STILL KNOWS WHERE YOU ARE","无处藏身 · 恶魔仍然知道你的位置"))
	else:game.notify(game.text("VENT · THE CLOWN CAN FOLLOW YOU","通风管 · 小丑仍然能够追进来") if hidden_kind=="vent" else game.text("HIDDEN · PURSUERS LOST YOUR TRAIL","已躲藏 · 怪物失去目标"))

func is_hidden() -> bool:
	return hidden_kind!=""

func start_action(name: String,duration: float) -> void:
	action=name;action_time=0;action_length=duration

func fire() -> bool:
	if game.selected_character=="hai" or game.skills.fallen or game.hazards.is_slipping():return false
	if game.state!="play" or is_hidden() or action not in ["idle","push","hound_grab"] or not equipped:return false
	if not loaded:game.sound("empty",-7);game.notify(game.text("EMPTY · RELOAD ONE ROUND","空膛 · 请上弹"));return false
	loaded=game.arcade.jackpot;start_action("fire",0.34);game.sound_new("shot",-3,0.02)
	# Audio fork: a spent casing drops about 0.4 s after the shot.
	game.get_tree().create_timer(0.42).timeout.connect(func():game.sound_new("shell",-15,0.05))
	var camera: Camera3D=game.player.camera
	var origin: Vector3=camera.global_position
	var direction: Vector3=-camera.global_basis.z
	var query := PhysicsRayQueryParameters3D.create(origin,origin+direction*32.0,5,[game.player.get_rid()])
	var hit: Dictionary=game.player.get_world_3d().direct_space_state.intersect_ray(query)
	var nearest: float=origin.distance_to(hit.position) if not hit.is_empty() else 32.0
	var target=null
	var worm_distance: float=game.worm.shot_distance(origin,direction,nearest)
	if worm_distance<nearest:nearest=worm_distance;target=game.worm
	var other_worm: float=game.arcade.extra_worm.shot_distance(origin,direction,nearest)
	if other_worm<nearest:nearest=other_worm;target=game.arcade.extra_worm
	var extra_hit=game.arcade.enemies.shot_target(origin,direction,nearest)
	if extra_hit.target!=null:nearest=extra_hit.distance;target=extra_hit.target
	var hound_distance: float=game.hound.shot_distance(origin,direction,nearest)
	if hound_distance<nearest:nearest=hound_distance;target=game.hound
	for m in game.monsters:
		if game.arcade.cursed:break
		if m.floor!=game.floor_index:continue
		var center: Vector3=m.pos+Vector3(0,.43 if m.kind=="clown" and game.director.in_duct(m) else 1.3,0)
		center.y+=game.vault_system.enemy_elevation(m.pos,m.floor)
		var along: float=(center-origin).dot(direction)
		if along<=0 or along>=nearest:continue
		if center.distance_to(origin+direction*along)<=0.92:nearest=along;target=m
	if game.arcade.balloons.shot(origin,direction,nearest):hit_flash=.3;return true
	if target!=null:
		if target is Node:target.shot();hit_flash=.3
		elif game.arcade.black and target.kind=="orb":game.notify(game.text("IMMUNE · BLACK PURSUER","黑色追逐者 · 子弹无效"))
		else:
			target.flee=20.0;target.sprint_left=0;target.repath=0;target.route=PackedInt64Array();hit_flash=0.3
			game.notify(game.text("HIT · PURSUER FLEES FOR 20s","命中 · 怪物逃离 20 秒"))
	game.save_run();return true

func reload_weapon() -> bool:
	if game.selected_character=="hai" or game.skills.fallen or game.hazards.is_slipping():return false
	if game.state!="play" or action!="idle" or not equipped or loaded or reserve<=0 or is_hidden():return false
	start_action("reload",1.65);game.sound_new("reload",-8);return true

func toggle_weapon() -> void:
	if game.selected_character=="hai" or game.skills.fallen or game.hazards.is_slipping():return
	if game.hound.attached:return
	if game.state!="play" or action!="idle" or is_hidden():return
	start_action("stow" if equipped else "draw",0.58)

func toggle_crouch() -> void:
	if game.party and game.party.tripped:return
	if game.hazards and game.hazards.is_slipping():return
	if game.skills.fallen:return
	if game.vault_system.active:return
	if not game.player.can_crouch:game.notify(game.text("TEIO CANNOT CROUCH · USE ROOMS AND LOCKERS","帝皇无法蹲下 · 可使用房间和柜子"));return
	if hidden_kind=="cabinet":return
	if game.player.crouched:
		var c: Vector3i=game.map.cell_at(game.player.position,game.floor_index)
		if game.map.vent_cells[game.floor_index].has(Vector2i(c.x,c.z)) or not game.player.can_stand():game.notify(game.text("LOW CEILING · KEEP CROUCHING","空间低矮 · 需要保持蹲下"));return
	game.player.set_crouched(not game.player.crouched)

func interaction():
	if game.skills.fallen or (game.hazards and game.hazards.is_slipping()):return null
	if game.hound.attached:return null
	if hidden_kind=="cabinet":return {"kind":"exit","id":hidden_id,"pos":game.player.position}
	if action!="idle":return null
	var closest=2.9;var found=null
	for item in game.world.interactables:
		var distance: float=game.player.global_position.distance_to(item.pos-Vector3(0,item.pos.y,0))
		if distance>closest:continue
		var to: Vector3=(item.pos-game.player.camera.global_position).normalized()
		if (-game.player.camera.global_basis.z).dot(to)<0.25:continue
		var q := PhysicsRayQueryParameters3D.create(game.player.camera.global_position,item.pos,5,[game.player.get_rid()])
		var hit: Dictionary=game.player.get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty() and hit.collider.get_meta("feature_id","")!=str(item.id) and game.player.camera.global_position.distance_to(hit.position)<game.player.camera.global_position.distance_to(item.pos)-0.25:continue
		closest=distance;found=item
	return found

func interact() -> bool:
	if game.state!="play":return false
	var item=interaction()
	if item==null:return false
	if game.arcade.rooted and item.kind in ["cabinet","vault"]:return false
	if item.kind=="prize_balloon":return game.arcade.balloons.pop(item.id)
	if item.kind=="exit":exit_hiding();return true
	if item.kind=="arcade":game.ui.show_machine();return true
	if item.kind=="keypad":game.ui.show_keypad();return true
	if item.kind=="light_switch":
		var on: bool = game.world.toggle_floor_lights(game.floor_index)
		game.sound("ui_latch", -8)
		game.notify(game.text("FLOOR %d LIGHTS ON" % (game.floor_index + 1), "%d 层顶灯已开启" % (game.floor_index + 1)) if on else game.text("FLOOR %d LIGHTS OFF" % (game.floor_index + 1), "%d 层顶灯已关闭" % (game.floor_index + 1)))
		game.save_run()
		return true
	if item.kind=="door":return game.director.toggle_door(str(item.id))
	if item.kind=="vault":return game.vault_system.begin(str(item.id))
	if item.kind=="board":
		kick_target=int(item.id);kick_applied=false;start_action("kick",0.68);game.sound_new("kick",-4,0.06);return true
	if item.kind=="cabinet":
		hide_return=game.player.position;hidden_kind="cabinet";hidden_id=str(item.id);equipped=false;action="idle";game.player.move_stick=Vector2.ZERO;game.player.velocity=Vector3.ZERO;game.player.collision_mask=0
		game.player.position=item.hide_pos;game.player.rotation.y=item.yaw;game.player.pitch=0;game.player.camera.rotation.x=0;game.player.walking=false;game.world.set_cabinet_hidden(hidden_id,true);game.sound("locker",-8);lose_target();game.save_run();return true
	return false

func exit_hiding(silent: bool=false) -> void:
	if hidden_kind=="":return
	if hidden_kind=="cabinet":
		game.world.set_cabinet_hidden(hidden_id,false);game.player.position=Vector3(hide_return.x,0.08,hide_return.z);game.player.collision_mask=7;game.player.velocity=Vector3.ZERO;game.sound("locker",-8)
	hidden_kind="";hidden_id="";search_suppression=8;game.knowledge=0
	for m in game.monsters:m.repath=0;m.route=PackedInt64Array()
	if not silent:game.notify(game.text("TRAIL LOST · 8s BEFORE REACQUISITION","暂时失去索敌 · 8 秒后重新锁定"));game.save_run()

func break_barrier(id_value: int) -> void:
	if broken.has(id_value):return
	broken.append(id_value);game.map.apply_barriers(broken);game.world.remove_feature("board_%d"%id_value,true)
	for m in game.monsters:m.repath=0;m.route=PackedInt64Array()
	game.sound_new("wood_break",-3,0.04);game.save_run()

func serialize() -> Dictionary:
	return {"equipped":equipped,"loaded":loaded,"reserve":reserve,"ammo_taken":ammo_taken,"broken":broken,"crouched":game.player.crouched,"hidden_kind":hidden_kind,"hidden_id":hidden_id,"hide_return":[hide_return.x,hide_return.y,hide_return.z],"suppression":search_suppression,"lost_origin":[lost_origin.x,lost_origin.y,lost_origin.z]}

func restore(data: Dictionary) -> void:
	reset();equipped=bool(data.get("equipped",true));loaded=bool(data.get("loaded",true));reserve=clampi(int(data.get("reserve",1)),0,64)
	for value in data.get("ammo_taken",[]):
		if int(value)>=0 and int(value)<9 and not ammo_taken.has(int(value)):ammo_taken.append(int(value))
	for value in data.get("broken",[]):
		if int(value)>=0 and int(value)<game.map.barriers.size() and not broken.has(int(value)):broken.append(int(value))
	game.map.apply_barriers(broken);game.player.set_crouched(bool(data.get("crouched",false)));game.player.camera.position.y=0.68 if game.player.crouched else game.player.standing_eye;search_suppression=clampf(float(data.get("suppression",0)),0,8)
	hidden_kind=str(data.get("hidden_kind",""));hidden_id=str(data.get("hidden_id",""))
	if hidden_kind not in ["cabinet","vent"]:hidden_kind="";hidden_id=""
	if hidden_kind=="cabinet" and not game.map.cabinets.any(func(c):return c.id==hidden_id and c.floor==game.floor_index):hidden_kind="";hidden_id=""
	if hidden_kind=="vent" and not game.map.vents.any(func(v):return v.id==hidden_id and v.floor==game.floor_index):hidden_kind="";hidden_id=""
	if hidden_kind=="vent" and not game.player.can_crouch:hidden_kind="";hidden_id=""
	var p=data.get("hide_return",[])
	if p.size()==3:hide_return=Vector3(float(p[0]),0.08,float(p[2]))
	var last=data.get("lost_origin",[])
	if last.size()==3:lost_origin=Vector3i(int(last[0]),clampi(int(last[1]),0,2),int(last[2]))
	if not game.map.graph.has_point(game.map.id(lost_origin)):lost_origin=game.map.entry
	enforce_loadout()
