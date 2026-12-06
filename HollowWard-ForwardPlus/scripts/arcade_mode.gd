extends RefCounted
const RESULTS=[
	["strawberry",800,0,"STRAWBERRY","草莓"],["blueberry",800,1,"BLUEBERRY","蓝莓"],["cherry",800,2,"CHERRY","樱桃"],
	["orange",700,3,"ORANGE","橘子"],["banana",600,4,"BANANA","香蕉"],["grape",500,5,"GRAPE","葡萄"],
	["pear",400,6,"PEAR","梨"],["diamond",200,7,"DIAMOND","钻石"],["777",100,8,"JACKPOT 777","超级大奖 777"],
	["worm",800,9,"WORM","虫子"],["moth",800,10,"MOTHS","飞蛾"],["eye",700,11,"EYE","眼睛"],
	["black",600,12,"BLACK PURSUERS","黑色追逐者"],["tentacle",600,13,"TENTACLES","触手"],["knife",500,14,"KNIFE BEARS","刀子玩具熊"],
	["fire",500,15,"FIRE","火焰"],["bomb",350,16,"BOMB","炸弹"],["666",100,17,"CURSE 666","诅咒 666"],["empty",150,18,"NO PRIZE","空奖"]]
var game
var balloons
var enabled=false
var credits=0
var wins=0
var spins=0
var books_paid=0
var pending=""
var spin_left=0.0
var last_result=""
var rng=RandomNumberGenerator.new()
var bonus_lives=0
var bonus_ammo=0
var cherry_left=0.0
var orange_left=0.0
var banana_left=0.0
var grape_left=0.0
var shields=0
var diamond=false
var jackpot=false
var jackpot_fall_used=false
var cursed=false
var eyes=false
var black=false
var fire=false
var moths=false
var tentacles=false
var moth_clock=60.0
var tentacle_clock=30.0
var moth_slow=0.0
var bleeding=false
var bandage_progress=0.0
var bandage_held=false
var rooted=false
var break_progress=0.0
var break_held=false
var root_source=-1
var burning=false
var fire_idle=0.0
var fire_progress=0.0
var last_tap=-99.0
var clock=0.0
var shield_flash=0.0
var machine
var terrain
var enemies
var projectiles
var extra_worm
var restore_enemies: Array=[]
var restore_projectiles: Array=[]
func _init(g) -> void:
	balloons=preload("res://scripts/prize_balloons.gd").new(g)
	game=g;rng.randomize();terrain=preload("res://scripts/arcade_terrain.gd").new(g)
func setup() -> void:
	enemies=preload("res://scripts/arcade_enemies.gd").new(game);game.add_child(enemies)
	projectiles=preload("res://scripts/arcade_projectiles.gd").new(game);game.add_child(projectiles)
	extra_worm=preload("res://scripts/worm.gd").new(game,1);game.add_child(extra_worm)
	machine=preload("res://scripts/arcade_machine.gd").new(game)
func reset(mode: String="classic") -> void:
	balloons.reset()
	terrain.reset();enabled=mode=="arcade";credits=3 if enabled else 0;wins=0;spins=0;books_paid=0;pending="";spin_left=0;last_result="";bonus_lives=0;bonus_ammo=0;cherry_left=0;orange_left=0;banana_left=0;grape_left=0;shields=0;diamond=false;jackpot=false;jackpot_fall_used=false;cursed=false;eyes=false;black=false;fire=false;moths=false;tentacles=false;moth_clock=60;tentacle_clock=30;moth_slow=0;bleeding=false;bandage_progress=0;rooted=false;break_progress=0;root_source=-1;burning=false;fire_idle=0;fire_progress=0;clock=0;last_tap=-99;shield_flash=0
	clear_inputs();enemies.clear();projectiles.clear();extra_worm.reset();extra_worm.active=false;game.player.arcade_multiplier=1;rng.randomize()
func clear_inputs() -> void:bandage_held=false;break_held=false
func broken() -> bool:return wins>=3
func result(id_value: String) -> Array:
	for entry in RESULTS:
		if entry[0]==id_value:return entry
	return RESULTS.back()
func outcome_for(ticket: int) -> String:
	var total=0
	for entry in RESULTS:
		total+=entry[1]
		if ticket<total:return entry[0]
	return "empty"
func can_spin() -> bool:return enabled and not cursed and not broken() and credits>0 and pending.is_empty()
func spin() -> bool:
	if game.state!="arcade_machine" or not can_spin():return false
	credits-=1;spins+=1;pending=outcome_for(rng.randi_range(0,9999));spin_left=2.6;game.sound("slot_spin_v014",-15);game.save_run();return true
func finish_spin() -> void:
	if pending.is_empty():return
	var outcome=pending;pending="";spin_left=0;last_result=outcome
	if outcome!="empty":wins+=1;apply_effect(outcome)
	game.sound("slot_empty" if outcome=="empty" else ("slot_curse" if outcome=="666" else "slot_payout_v014"),-14)
	machine.refresh()
	game.save_run()
	if game.state=="arcade_machine":
		if cursed:game.ui.close_arcade()
		else:game.ui.show_machine()
func on_book() -> void:
	if not enabled or cursed:return
	var paid=int(game.collected.size()/15)
	if paid>books_paid:
		credits+=paid-books_paid;books_paid=paid;game.notify(game.text("ARCADE CREDIT +1","摇奖机会 +1"))
func add_lives(amount: int) -> void:bonus_lives+=amount;game.lives+=amount
func apply_effect(outcome: String) -> void:
	match outcome:
		"strawberry":add_lives(1)
		"blueberry":
			if game.selected_character!="hai":game.survival.reserve+=5;bonus_ammo+=5
		"cherry":cherry_left=600
		"orange":orange_left=60
		"banana":banana_left=300
		"grape":grape_left=600
		"pear":shields+=10
		"diamond":
			if not diamond and not jackpot:halve_cooldowns()
			diamond=true;add_lives(3)
		"777":
			jackpot=true;cap_cooldowns();game.survival.loaded=game.selected_character!="hai"
		"worm":extra_worm.active=true;extra_worm.reset()
		"moth":moths=true
		"eye":eyes=true
		"black":black=true;apply_black_forms()
		"tentacle":tentacles=true
		"knife":
			for i in range(5):enemies.spawn("bear",i%3)
		"fire":fire=true
		"bomb":
			terrain.open_interior();game.rebuild_floor();enemies.spawn("bomber",game.floor_index);game.sound("arcade_explosion",-6)
		"666":curse()
	game.player.arcade_multiplier=move_multiplier()
func halve_cooldowns() -> void:
	game.sword.cooldown*=.5
	game.skills.sprint_cd*=.5;game.skills.rewind_cd*=.5;game.skills.block_cd*=.5;game.clock_skill.cooldown*=.5;game.sorcerer.cooldown*=.5
func cap_cooldowns() -> void:
	game.sword.cooldown=minf(10,game.sword.cooldown)
	game.skills.sprint_cd=minf(10,game.skills.sprint_cd);game.skills.rewind_cd=minf(10,game.skills.rewind_cd);game.skills.block_cd=minf(10,game.skills.block_cd);game.clock_skill.cooldown=minf(10,game.clock_skill.cooldown);game.sorcerer.cooldown=minf(10,game.sorcerer.cooldown)
func skill_cd(base: float) -> float:return 10.0 if enabled and jackpot else (base*.5 if enabled and diamond else base)
func positive_speed() -> float:return (2.0 if diamond or jackpot else 1.0)*(1.25 if cherry_left>0 else 1.0)
func chase_speed() -> float:return game.player.walk_speed*game.player.ability_multiplier*positive_speed()
func move_multiplier() -> float:
	if not enabled:return 1
	if rooted:return 0
	return (2.0 if balloons.haste>0 else 1.0)*positive_speed()*(.5 if moth_slow>0 else 1.0)*(.6 if bleeding else 1.0)
func reveal_all() -> bool:return enabled and (jackpot or grape_left>0) and not cursed
func absorbs(attacker=null) -> bool:
	if not enabled or cursed:return false
	if orange_left>0:return true
	if shields>0:
		shields-=1;shield_flash=.3;game.sound("freeze",-21)
		if attacker!=null:attacker.wait=maxf(float(attacker.get("wait",0)),.8)
		game.save_run();return true
	return false
func status_hit(kind: String,attacker=null) -> void:
	if absorbs(attacker) or game.skills.block_left>0:return
	if kind=="bleed":
		if not bleeding:bleeding=true;bandage_progress=0
	elif kind=="root":
		if not rooted:rooted=true;break_progress=0;root_source=int(attacker.get("role",-1)) if attacker!=null else -1
	elif kind=="fire":
		if not burning:burning=true;fire_idle=0;fire_progress=0;last_tap=-99
	elif kind=="moth":moth_slow=5
	game.save_run()
func tap_fire() -> void:
	if not enabled or not burning or game.state!="play":return
	var gap=clock-last_tap
	if gap>0 and gap<=.5:fire_progress+=minf(gap,.3)
	else:fire_progress=0
	last_tap=clock;fire_idle=0
	if fire_progress>=5:burning=false;fire_progress=0;game.sound("water_step",-12);game.save_run()
func update(dt: float) -> void:
	if not enabled:return
	machine.update(dt)
	if not pending.is_empty() and game.state in ["arcade_machine","play"]:
		spin_left=maxf(0,spin_left-dt)
		if spin_left<=0:finish_spin()
	if game.state!="play":enemies.sync_all();extra_worm.draw_parts();return
	if not cursed:balloons.tick(dt)
	clock+=dt;cherry_left=maxf(0,cherry_left-dt);orange_left=maxf(0,orange_left-dt);banana_left=maxf(0,banana_left-dt);grape_left=maxf(0,grape_left-dt);moth_slow=maxf(0,moth_slow-dt);shield_flash=maxf(0,shield_flash-dt)
	if bleeding and bandage_held:
		bandage_progress=minf(10,bandage_progress+dt)
		if bandage_progress>=10:bleeding=false;bandage_held=false;bandage_progress=0;game.save_run()
	if rooted and break_held:
		break_progress=minf(3,break_progress+dt)
		if break_progress>=3:
			rooted=false;break_held=false;break_progress=0;enemies.suppress(root_source,8);game.save_run()
	if burning:
		fire_idle+=dt
		if clock-last_tap>.5:fire_progress=0
		if fire_idle>=12:
			burning=false;game.environment_death("fire")
	game.player.arcade_multiplier=move_multiplier()
	if moths and not cursed:
		if enemies.count_kind("moth")>=4:moth_clock=60
		else:
			moth_clock-=dt
			if moth_clock<=0:
				for i in range(mini(2,4-enemies.count_kind("moth"))):enemies.spawn("moth",game.floor_index if i==0 else rng.randi_range(0,2))
				moth_clock=60
	if tentacles and not cursed:
		tentacle_clock-=dt
		if tentacle_clock<=0:
			tentacle_clock=30
			if enemies.count_kind("tentacle")<9:enemies.spawn("tentacle",enemies.count_kind("tentacle")%3)
	enemies.update(dt);projectiles.update(dt);extra_worm.update(dt);update_fire(dt)
func update_charge(m: Dictionary,dt: float) -> void:
	if not eyes or cursed:return
	m.eye_charge=maxf(0,float(m.get("eye_charge",0))-dt)
	var seen=false
	if m.floor==game.floor_index:
		var a: Vector3=m.pos+Vector3.UP;var b: Vector3=game.player.position+Vector3.UP
		if a.distance_to(b)<36:
			var ray=PhysicsRayQueryParameters3D.create(a,b,1,[game.player.get_rid()]);seen=game.player.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
	if seen and not bool(m.get("eye_seen",false)):m.eye_charge=2
	m.eye_seen=seen
func enemy_multiplier(m: Dictionary) -> float:
	if not enabled or cursed:return 1
	return (.7 if banana_left>0 else 1.0)*(1.45 if float(m.get("eye_charge",0))>0 else 1.0)
func update_fire(dt: float) -> void:
	if not fire or cursed:return
	for m in game.monsters:
		if m.kind!="orb":continue
		m.fire_cd=maxf(0,float(m.get("fire_cd",5))-dt)
		if m.fire_cd>0 or m.floor!=game.floor_index or game.frozen>0 or m.flee>0 or game.sword.is_stunned(m.role):continue
		var a: Vector3=m.pos+Vector3.UP*1.3;var b: Vector3=game.player.position+Vector3.UP
		var q=PhysicsRayQueryParameters3D.create(a,b,1,[game.player.get_rid()])
		if game.player.get_world_3d().direct_space_state.intersect_ray(q).is_empty():projectiles.fireball(a,(b-a).normalized(),m.floor);m.fire_cd=5
func apply_black_forms() -> void:
	if not black or cursed:return
	for m in game.monsters:
		if m.kind!="orb":continue
		m.sprite.texture=load("res://assets/arcade_creatures.png");m.sprite.hframes=3;m.sprite.vframes=2;m.sprite.frame=0;m.sprite.pixel_size=2.35/(m.sprite.texture.get_height()/2.0);m.sprite.flip_h=false
func curse() -> void:
	game.sword.stuns.clear();game.sword.cancel_action()
	balloons.reset()
	cursed=true;cherry_left=0;orange_left=0;banana_left=0;grape_left=0;shields=0;diamond=false;jackpot=false;bonus_lives=0;game.survival.reserve=maxi(0,game.survival.reserve-bonus_ammo);bonus_ammo=0;eyes=false;black=false;fire=false;moths=false;tentacles=false;moth_slow=0;bleeding=false;rooted=false;burning=false
	game.frozen=0;game.revealed=0;game.immunity=0;game.skills.cancel_sprint();game.skills.block_left=0;game.clock_skill.reset();game.hound.release("curse");clear_inputs();enemies.clear();projectiles.clear();extra_worm.active=false
	game.director.alarm_left=0;game.director.warning_music.stop();game.world.set_alarm(0)
	game.party.active_left=0;game.party.clear_boxes();game.party.cancel_trip();game.party.apply_clown()
	game.secret_room.taken=true;game.lives=mini(game.lives,game.base_lives());game.rebuild_floor();enemies.spawn("demon",game.floor_index);hide_originals()
func hide_originals() -> void:
	if not cursed:return
	for m in game.monsters:m.sprite.visible=false;m.audio.volume_db=-80;m.body.collision_layer=0;m.body.collision_mask=0
	game.hound.visible=false;game.hound.body.collision_mask=0;game.hound.audio.volume_db=-80;game.worm.visible=false;game.worm.data.body.collision_layer=0;game.worm.data.body.collision_mask=0
func after_death() -> void:
	bleeding=false;bandage_progress=0;rooted=false;break_progress=0;burning=false;fire_progress=0;moth_slow=0;clear_inputs()
func build_floor() -> void:
	balloons.rebuild()
	machine.build();apply_black_forms();enemies.sync_all();extra_worm.draw_parts();hide_originals()
func all_targets() -> Array:
	var targets: Array=[]
	if not cursed:
		targets.append_array(game.monsters);targets.append(game.worm.data)
		if extra_worm.active:targets.append(extra_worm.data)
	for actor in enemies.actors:
		if is_instance_valid(actor) and not actor.dead:targets.append(actor.data)
	return targets
func serialize() -> Dictionary:
	var state={"balloons":balloons.records.duplicate(true),"balloon_timer":balloons.remaining,"balloon_haste":balloons.haste,"enabled":enabled,"credits":credits,"wins":wins,"spins":spins,"books_paid":books_paid,"pending":pending,"spin_left":spin_left,"last_result":last_result,"rng":str(rng.state),"enemies":enemies.serialize(),"projectiles":projectiles.serialize(),"worm_active":extra_worm.active,"extra_worm":extra_worm.serialize(),"open_terrain":terrain.opened,"monster_states":[]}
	for field in saved_fields():state[field]=get(field)
	for m in game.monsters:state.monster_states.append({"role":m.role,"fire_cd":m.get("fire_cd",5),"eye_charge":m.get("eye_charge",0),"eye_seen":m.get("eye_seen",false)})
	return state
func saved_fields() -> Array:
	return ["bonus_lives","bonus_ammo","cherry_left","orange_left","banana_left","grape_left","shields","diamond","jackpot","jackpot_fall_used","cursed","eyes","black","fire","moths","tentacles","moth_clock","tentacle_clock","moth_slow","bleeding","bandage_progress","rooted","break_progress","root_source","burning","fire_idle","fire_progress","last_tap","clock"]
func restore_begin(state: Dictionary) -> void:
	reset("arcade" if bool(state.get("enabled",false)) else "classic")
	if not enabled:return
	balloons.records=state.get("balloons",[]).duplicate(true)
	balloons.remaining=clampf(state.get("balloon_timer",120),0,120)
	balloons.haste=clampf(state.get("balloon_haste",0),0,60)
	credits=maxi(0,int(state.get("credits",3)));wins=clampi(int(state.get("wins",0)),0,3);spins=maxi(0,int(state.get("spins",0)));books_paid=clampi(int(state.get("books_paid",0)),0,10);pending=str(state.get("pending",""));spin_left=clampf(float(state.get("spin_left",0)),0,2.6);last_result=str(state.get("last_result",""));rng.state=int(str(state.get("rng",rng.state)))
	for field in saved_fields():
		if state.has(field):set(field,state[field])
	bonus_lives=clampi(bonus_lives,0,20);bonus_ammo=clampi(bonus_ammo,0,15);shields=clampi(shields,0,30)
	if bool(state.get("open_terrain",false)):terrain.open_interior()
	restore_enemies=state.get("enemies",[]);restore_projectiles=state.get("projectiles",[]);extra_worm.active=bool(state.get("worm_active",false)) and not cursed;extra_worm.restore(state.get("extra_worm",{}))
func restore_end(state: Dictionary) -> void:
	if not enabled:return
	enemies.restore(restore_enemies);projectiles.restore(restore_projectiles)
	for record in state.get("monster_states",[]):
		for m in game.monsters:
			if m.role==int(record.get("role",-1)):m.fire_cd=clampf(float(record.get("fire_cd",5)),0,5);m.eye_charge=clampf(float(record.get("eye_charge",0)),0,2);m.eye_seen=bool(record.get("eye_seen",false))
	game.player.arcade_multiplier=move_multiplier();build_floor()
