extends RefCounted
var game
var sprint_left=0.0
var sprint_cd=0.0
var sprint_phase=0.0
var rewind_cd=0.0
var block_cd=0.0
var block_left=0.0
var clock=0.0
var sample_time=0.0
var history: Array=[]
var walking_time=0.0
var clap_sent=false
var reveal_left=0.0
var reveal_role=-1
var rewind_flash=0.0
var fallen=false
var fall_time=0.0
var recovering=false
var recovery=0.0
var previous_crouch=false
var stagger: Dictionary={}
func _init(target) -> void:game=target
func reset() -> void:
	sprint_left=0;sprint_cd=0;rewind_cd=0;block_cd=0;block_left=0;clock=0;sample_time=0;history=[];walking_time=0;clap_sent=false;reveal_left=0;reveal_role=-1;rewind_flash=0;fallen=false;fall_time=0;recovering=false;recovery=0;stagger.clear()
	game.player.ability_multiplier=1;game.player.camera.fov=78;game.player.camera.rotation.z=0
	sprint_phase=0
func is_hai() -> bool:return game.selected_character=="hai"
func available() -> bool:
	return game.state=="play" and not fallen and not (game.party and game.party.tripped) and not (game.hazards and game.hazards.is_slipping()) and not game.survival.is_hidden() and not game.hound.attached and not game.vault_system.active and game.survival.action=="idle"
func run_skill() -> bool:
	if game.selected_character!="teio" or sprint_cd>0 or game.arcade.rooted or not available():return false
	sprint_cd=game.arcade.skill_cd(60);sprint_left=5;sprint_phase=0;game.survival.start_action("run",5);game.player.ability_multiplier=2;game.sound("run_whoosh",-13);game.notify(game.text("SPRINT · 2x SPEED FOR 5s","疾跑开启 · 双倍速度 5 秒"));game.save_run();return true
func cancel_sprint() -> void:
	sprint_left=0;game.player.ability_multiplier=1
	if game.survival.action=="run":game.survival.action="idle"
func guard() -> bool:
	if not is_hai() or block_cd>0 or not available():return false
	block_cd=game.arcade.skill_cd(50);block_left=5;game.survival.start_action("guard",5);game.sound("hai_guard",-12);game.notify(game.text("GUARD · BLOCKS NEXT HIT FOR 5s","格挡开启 · 抵挡攻击 5 秒"));game.save_run();return true
func rewind_ready() -> bool:return not history.is_empty() and float(history[0].time)<=clock-10
func recall_clear(p: Vector3) -> bool:
	var shape := CapsuleShape3D.new();shape.radius=.3;shape.height=.84 if game.player.crouched else 1.7
	var q := PhysicsShapeQueryParameters3D.new();q.shape=shape;q.transform=Transform3D(Basis.IDENTITY,p+Vector3.UP*shape.height*.5);q.collision_mask=7;q.exclude=[game.player.get_rid()];q.margin=.004
	return game.player.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()
func safe_position(p: Vector3) -> Vector3:
	var target=game.vault_system.safe_resume(game.world.safe_interior_position(p,game.floor_index))
	target.y=maxf(target.y,.08+game.world.stair_elevation(target,game.floor_index))
	if recall_clear(target):return target
	var best=INF;var result=Vector3(INF,0,0)
	for cell in game.map.grids[game.floor_index]:
		var c=Vector3i(cell.x,game.floor_index,cell.y)
		if game.map.graph.is_point_disabled(game.map.id(c)):continue
		var pos: Vector3=game.map.world(c)+Vector3.UP*.08;var distance=pos.distance_squared_to(p)
		if distance<best and distance<400 and recall_clear(pos):best=distance;result=pos
	return result
func rewind_position() -> bool:
	if not is_hai() or rewind_cd>0 or game.arcade.rooted or not rewind_ready() or not available():return false
	var record=history[0]
	for entry in history:
		if float(entry.time)<=clock-10:record=entry
		else:break
	var old_floor: int=game.floor_index;var old: Vector3=game.player.position;var invulnerable: float=game.immunity;var old_crouch: bool=game.player.crouched
	var point=Vector3(float(record.pos[0]),.08,float(record.pos[2]));var target_floor: int=int(record.floor)
	if target_floor!=game.floor_index:game.change_floor(target_floor,point)
	game.player.set_crouched(bool(record.crouched));var target=safe_position(point)
	if is_inf(target.x):
		if old_floor!=game.floor_index:game.change_floor(old_floor,old)
		game.player.set_crouched(old_crouch);game.immunity=invulnerable;return false
	game.player.position=target;game.player.velocity=Vector3.ZERO;game.player.rotation.y=float(record.yaw);game.player.pitch=float(record.pitch);game.player.camera.rotation.x=game.player.pitch;game.player.camera.position.y=.68 if game.player.crouched else game.player.standing_eye
	game.immunity=invulnerable;game.hound.release("rewind");rewind_cd=game.arcade.skill_cd(50);rewind_flash=.7;game.survival.start_action("rewind",.7);game.sound("hai_rewind",-10);game.notify(game.text("REWOUND · POSITION FROM 10s AGO","已回溯 · 返回10秒前的位置"));game.save_run();return true
func record_position() -> void:
	if fallen or game.survival.hidden_kind=="cabinet" or game.vault_system.active:return
	history.append({"time":clock,"floor":game.floor_index,"pos":[game.player.position.x,0,game.player.position.z],"yaw":game.player.rotation.y,"pitch":game.player.pitch,"crouched":game.player.crouched})
	while not history.is_empty() and float(history[0].time)<clock-13:history.pop_front()
func update(dt: float) -> void:
	if game.state!="play":recovering=false;return
	clock+=dt;sprint_cd=maxf(0,sprint_cd-dt);rewind_cd=maxf(0,rewind_cd-dt);block_cd=maxf(0,block_cd-dt);reveal_left=maxf(0,reveal_left-dt);rewind_flash=maxf(0,rewind_flash-dt)
	for role in stagger.keys():
		stagger[role]=maxf(0,float(stagger[role])-dt)
		if stagger[role]<=0:stagger.erase(role)
	sprint_left=maxf(0,sprint_left-dt);block_left=maxf(0,block_left-dt)
	if sprint_left>0 and game.player.walking:sprint_phase=fmod(sprint_phase+dt*TAU*.8,TAU)
	game.player.ability_multiplier=2 if sprint_left>0 else 1
	game.player.camera.fov=move_toward(game.player.camera.fov,94 if sprint_left>0 else 78,dt*50)
	if game.survival.action=="run":
		game.survival.action_time=5-sprint_left
		if sprint_left<=0:game.survival.action="idle"
	if game.survival.action=="guard":
		game.survival.action_time=5-block_left
		if block_left<=0:game.survival.action="idle"
	if not is_hai() and not fallen:return
	sample_time+=dt
	if sample_time>=.1:sample_time=fmod(sample_time,.1);record_position()
	if fallen:
		fall_time+=dt
		if recovering or Input.is_physical_key_pressed(KEY_P):
			recovery=minf(recovery_duration(),recovery+dt)
			if recovery>=recovery_duration():stand_up()
		return
	if not is_hai():return
	if game.survival.action=="clap" and not clap_sent and game.survival.action_time>=.28:reveal_one();clap_sent=true
	var normal=game.player.walking and not game.player.crouched and not game.survival.is_hidden() and not game.hound.attached and game.survival.action=="idle" and not game.vault_system.active
	if normal:walking_time+=dt
	if walking_time>=12 and game.survival.action=="idle":walking_time=0;clap_sent=false;game.survival.start_action("clap",.75)
func reveal_one() -> void:
	var best=INF;reveal_role=-1
	for m in game.arcade.all_targets():
		var distance=m.pos.distance_to(game.player.position)+(0 if m.floor==game.floor_index else 500)
		if distance<best:best=distance;reveal_role=m.role
	reveal_left=2;game.sound("hai_clap",-11)
func reveal_target():
	for actor in game.arcade.all_targets():
		if actor.role==reveal_role:return actor
	for m in game.monsters:
		if m.role==reveal_role:return m
	return null
func push_monster(m: Dictionary,distance: float) -> void:
	if m.kind=="worm":
		var worm=game.worm if m.role==20 else game.arcade.extra_worm
		if not worm.hops.is_empty():return
	var direction: Vector3=m.pos-game.player.position;direction.y=0
	if direction.length()<.05:direction=game.player.global_basis.z
	direction=direction.normalized()
	if m.floor==game.floor_index:
		game.enemy_motion.sync(m)
		for i in range(8):m.body.sweep(direction*distance/8)
		m.pos=Vector3(m.body.position.x,0,m.body.position.z)
	m.route=PackedInt64Array();m.repath=0
func intercept_hit(attacker) -> bool:
	if not is_hai() and not game.arcade.jackpot:return false
	if game.arcade.jackpot:
		if fallen:return false
		if block_left<=0:
			if game.arcade.jackpot_fall_used:return false
			game.arcade.jackpot_fall_used=true
	if attacker!=null and stagger.has(attacker.role):return true
	if block_left>0 and not fallen:
		if attacker!=null:push_monster(attacker,.8);stagger[attacker.role]=.45;attacker.wait=maxf(attacker.wait,.45)
		game.sound("hai_guard",-13);return true
	if fallen:return false
	game.vault_system.cancel();game.hound.release("down");cancel_sprint();block_left=0;fallen=true;fall_time=0;recovering=false;recovery=0;previous_crouch=game.player.crouched;game.player.set_crouched(true,true);game.player.velocity=Vector3.ZERO;game.player.move_stick=Vector2.ZERO;game.survival.action="down"
	if attacker!=null:push_monster(attacker,3.8);stagger[attacker.role]=6.5;attacker.wait=maxf(attacker.wait,6.5)
	game.sound("hai_fall",-8);game.notify(game.text("DOWNED · HOLD GET UP FOR %ds · ANOTHER HIT IS FATAL","已倒地 · 按住站起%d秒 · 再次受击将死亡")%int(recovery_duration()));game.save_run();return true
func recovery_duration() -> float:return 1.0 if game.arcade.jackpot else 6.0
func set_recovering(value: bool) -> void:recovering=value and fallen and game.state=="play"
func physics_down(dt: float) -> void:
	game.player.velocity=Vector3(0,-.5 if game.player.is_on_floor() else maxf(-10,game.player.velocity.y-18*dt),0);game.player.move_and_slide();game.player.walking=false
	var lift=smoothstep(recovery_duration()*.7333,recovery_duration(),recovery);game.player.camera.position.y=lerpf(.38,.68 if previous_crouch else game.player.standing_eye,lift);game.player.camera.rotation.x=lerpf(game.player.pitch,.25,1-lift);game.player.camera.rotation.z=-.28*(1-lift)*smoothstep(0,.3,fall_time)
func stand_up() -> void:
	fallen=false;recovering=false;recovery=0;game.survival.action="idle";game.player.set_crouched(previous_crouch or not game.player.can_stand());game.player.camera.position.y=.68 if game.player.crouched else game.player.standing_eye;game.player.camera.rotation=Vector3(game.player.pitch,0,0);game.player.velocity=Vector3.ZERO;game.sound_new("cloth_rustle",-13,0.04);game.save_run()
func serialize() -> Dictionary:
	return {"sprint_phase":sprint_phase,"sprint_left":sprint_left,"sprint_cd":sprint_cd,"rewind_cd":rewind_cd,"block_cd":block_cd,"block_left":block_left,"clock":clock,"history":history,"walking_time":walking_time,"reveal_left":reveal_left,"reveal_role":reveal_role,"fallen":fallen,"fall_time":fall_time,"recovery":recovery,"previous_crouch":previous_crouch,"stagger":stagger,"action":game.survival.action,"action_time":game.survival.action_time,"clap_sent":clap_sent}
func restore(data: Dictionary) -> void:
	reset();sprint_cd=clampf(float(data.get("sprint_cd",0)),0,60);sprint_left=clampf(float(data.get("sprint_left",0)),0,5) if game.selected_character=="teio" else 0;rewind_cd=clampf(float(data.get("rewind_cd",0)),0,50);block_cd=clampf(float(data.get("block_cd",0)),0,50);block_left=clampf(float(data.get("block_left",0)),0,5) if is_hai() else 0
	clock=maxf(0,float(data.get("clock",0)));walking_time=clampf(float(data.get("walking_time",0)),0,12);reveal_left=clampf(float(data.get("reveal_left",0)),0,2);reveal_role=int(data.get("reveal_role",-1));clap_sent=bool(data.get("clap_sent",false))
	for entry in data.get("history",[]):
		if entry is Dictionary and entry.get("pos",[]).size()==3 and float(entry.get("time",-99))>=clock-13 and float(entry.get("time",-99))<=clock and int(entry.get("floor",-1)) in [0,1,2]:history.append(entry)
	for key in data.get("stagger",{}):stagger[int(key)]=clampf(float(data.stagger[key]),0,6.5)
	for m in game.monsters:
		if stagger.has(m.role):m.wait=maxf(m.wait,stagger[m.role])
	fallen=(is_hai() or game.arcade.jackpot) and bool(data.get("fallen",false));fall_time=maxf(0,float(data.get("fall_time",0)));recovery=clampf(float(data.get("recovery",0)),0,recovery_duration()-.001);previous_crouch=bool(data.get("previous_crouch",false));game.player.ability_multiplier=2 if sprint_left>0 else 1
	sprint_phase=fposmod(float(data.get("sprint_phase",0)),TAU)
	game.player.camera.fov=94 if sprint_left>0 else 78
	if fallen:game.survival.action="down";game.player.set_crouched(true,true);physics_down(0)
	elif sprint_left>0:game.survival.start_action("run",5);game.survival.action_time=5-sprint_left
	elif block_left>0:game.survival.start_action("guard",5);game.survival.action_time=5-block_left
	elif is_hai() and data.get("action","")=="clap":game.survival.start_action("clap",.75);game.survival.action_time=clampf(float(data.get("action_time",0)),0,.74)
