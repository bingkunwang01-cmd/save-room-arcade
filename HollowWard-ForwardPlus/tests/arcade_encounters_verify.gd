extends SceneTree
var game
var failures: Array=[]
func _initialize() -> void:call_deferred("run")
func check(ok: bool,label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:failures.append(label)
func frames(n: int=3) -> void:
	for i in range(n):await physics_frame
func fresh(character: String="boundary",mode: String="arcade") -> void:
	game.audio_enabled=false;game.selected_mode=mode;game.selected_character=character;game.start_new();game.state="play";game.world.visible=true;game.ui.show_hud();game.immunity=999;game.player.rotation.y=0;game.player.pitch=0;game.player.camera.rotation=Vector3.ZERO
	for m in game.monsters:m.floor=2
	game.enemy_motion.sync_all();await frames()
func save_continue() -> void:
	game.test_mode=false;game.save_run();game.test_mode=true;game.continue_run();await frames()
func run() -> void:
	game=load("res://scripts/game.gd").new();root.add_child(game);await process_frame;game.test_mode=true;game.set_process(false);game.set_physics_process(false);game.game_audio.set_process(false);game.save_path="user://arcade-encounters-verification.json"
	await fresh();game.arcade.apply_effect("worm");game.change_floor(1,game.map.world(Vector3i(3,1,10)));await frames();game.arcade.extra_worm.draw_parts()
	check(game.arcade.extra_worm.active and game.arcade.extra_worm.visible and game.arcade.extra_worm.data.floor==1 and game.worm.data.floor==2,"Worm award adds a distinct segmented worm to floor two and preserves the original floor-three worm")
	check(Array(game.arcade.extra_worm.nav.get_point_ids()).all(func(n):return game.map.key(n).y==1),"The extra worm cannot navigate out of floor two")
	await save_continue();check(game.arcade.extra_worm.active and game.arcade.extra_worm.data.floor==1,"The extra floor-two worm survives continuation")
	await fresh();game.frozen=999;game.arcade.apply_effect("moth");game.arcade.update(59);check(game.arcade.enemies.count_kind("moth")==0,"Moths wait for their first complete minute")
	game.arcade.update(1.01);check(game.arcade.enemies.count_kind("moth")==2,"The first minute spawns two moth swarms")
	game.arcade.update(60);check(game.arcade.enemies.count_kind("moth")==4,"The next minute reaches four moth swarms")
	game.arcade.update(120);check(game.arcade.enemies.count_kind("moth")==4 and game.arcade.moth_clock==60,"The four-swarm cap suspends spawning and resets the waiting interval")
	var moth=game.arcade.enemies.actors.filter(func(a):return a.data.kind=="moth")[0];moth.data.floor=0;moth.data.pos=game.player.position+Vector3.FORWARD*.8;moth.sync();game.frozen=0;game.arcade.enemies.update(0)
	check(game.arcade.enemies.count_kind("moth")==3 and game.arcade.moth_slow==5,"Actual moth contact removes that swarm and applies a five-second slowdown")
	game.frozen=999;game.arcade.update(59.9);check(game.arcade.enemies.count_kind("moth")==3,"A removed swarm starts a new full minute before replacements")
	game.arcade.update(.11);check(game.arcade.enemies.count_kind("moth")==4 and game.arcade.moth_slow==0,"Replacement respects the cap and the earlier slowdown expires")
	var speed=game.director.enemy_speed(game.arcade.enemies.actors[0].data);check(is_equal_approx(speed,game.arcade.chase_speed()+.1),"Moths are one tenth of a metre per second faster than the player's current positive speed")
	await fresh();game.arcade.apply_effect("tentacle")
	for i in range(11):game.arcade.update(30)
	check(game.arcade.enemies.count_kind("tentacle")==9,"Tentacles stop at nine after repeated thirty-second intervals")
	for f in range(3):check(game.arcade.enemies.actors.filter(func(a):return a.data.kind=="tentacle" and a.data.floor==f).size()==3,"Tentacles also populate floor %d"%(f+1))
	var tentacle=game.arcade.enemies.actors[0];tentacle.data.floor=0;tentacle.data.pos=game.player.position+Vector3.FORWARD*.8;tentacle.sync();var still: Vector3=tentacle.data.pos;game.arcade.enemies.update(0)
	check(game.arcade.rooted and tentacle.data.pos==still,"A stationary tentacle's real contact restrains the player")
	game.arcade.break_held=true;game.arcade.update(3.01);check(not game.arcade.rooted and tentacle.data.wait>0,"Breaking free grants time to leave the same tentacle without an immediate second grab")
	await fresh("sorcerer");game.arcade.status_hit("root");check(not game.sorcerer.blink(),"Blink cannot skip an unresolved three-second tentacle restraint")
	await fresh();game.audio_enabled=true;game.arcade.apply_effect("knife");check(game.arcade.enemies.count_kind("bear")==5,"Knife award creates exactly five toy bears")
	var bear=game.arcade.enemies.actors[0];check(bear.voice.stream!=null and bear.voice.stream.resource_path.ends_with("bear_musicbox.wav"),"Knife bears play their original spatial music-box loop")
	check(game.director.enemy_speed(bear.data)<game.player.walk_speed,"Knife bears are slightly slower than normal walking")
	bear.data.floor=0;bear.data.pos=game.player.position+Vector3.FORWARD*1.7;bear.sync();game.arcade.enemies.update(0);check(not game.arcade.bleeding,"A distant knife bear cannot injure without contact")
	bear.data.pos=game.player.position+Vector3.FORWARD*1.1;bear.sync();game.arcade.enemies.update(0);check(game.arcade.bleeding and game.lives==3,"Knife contact starts bleeding without directly consuming a life")
	game.player.camera.look_at(bear.data.pos+Vector3.UP*.8,Vector3.UP);game.survival.action="idle";game.survival.loaded=true;game.survival.equipped=true;game.survival.fire()
	check(bear.dead and game.arcade.enemies.count_kind("bear")==4,"A real aimed firearm shot destroys a knife bear")
	await save_continue();check(game.arcade.enemies.count_kind("bear")==4 and game.arcade.bleeding,"Killed bears do not respawn when an active bleeding run is continued")
	await fresh();game.arcade.apply_effect("black");var orb=game.monsters[1];orb.floor=0;orb.pos=game.player.position+Vector3.FORWARD*5;orb.repath=10;orb.wait=999;game.enemy_motion.sync_all();game.update_monsters(0);await frames()
	check(orb.sprite.texture.resource_path.ends_with("arcade_creatures.png") and orb.sprite.frame==0 and is_equal_approx(game.director.enemy_speed(orb),game.arcade.chase_speed()),"Black prize actually swaps every orb's appearance and matches the player speed")
	game.player.camera.look_at(orb.pos+Vector3.UP*1.3,Vector3.UP);game.survival.fire();check(orb.flee==0 and not game.survival.loaded,"Shooting a black pursuer consumes the round without causing damage or retreat")
	game.clock_skill.create_body(game.map.world(Vector3i(3,0,3)),Vector3.ZERO);game.clock_skill.phase="ringing";game.clock_skill.ringing_left=20;game.clock_skill.floor_index=0
	check(game.choose_target(orb,game.map.nearest(orb.pos,0))==game.map.nearest(game.player.position,0),"Black pursuers ignore the real ringing clock's lure")
	await fresh();game.arcade.apply_effect("eye");orb=game.monsters[0];orb.floor=0;orb.pos=game.player.position+Vector3.FORWARD*4;game.enemy_motion.sync_all();game.arcade.update_charge(orb,.1)
	check(orb.eye_charge==2 and game.director.enemy_speed(orb)>4.13,"First clear sight gives an ordinary pursuer a two-second speed burst")
	game.arcade.update_charge(orb,2.1);check(orb.eye_charge==0,"Continuous sight does not restart the two-second burst every frame")
	orb.eye_seen=false;game.arcade.update_charge(orb,0);check(orb.eye_charge==2,"A fresh sight acquisition can trigger the burst again")
	game.change_floor(1,game.map.world(Vector3i(3,1,10)));game.hound.position=game.map.world(Vector3i(33,1,3));game.hound.cooldown=0;game.hound.choose_wander_goal();check(game.map.world(game.map.key(game.hound.goal)).distance_to(game.player.position)<game.hound.position.distance_to(game.player.position),"Eye attraction changes the hound's floor-bounded patrol into pursuit")
	game.arcade.apply_effect("pear");var shield=game.arcade.shields;check(not game.hound.bite() and game.arcade.shields==shield-1,"Pear's attack immunity also blocks an attempted hound grab")
	await fresh();game.arcade.apply_effect("fire");orb=game.monsters[0];orb.floor=0;orb.pos=game.player.position+Vector3.FORWARD*5;orb.fire_cd=0;game.enemy_motion.sync_all();game.arcade.update_fire(.01)
	check(game.arcade.projectiles.items.size()==1 and is_equal_approx(orb.fire_cd,5),"Fire prize makes a visible orb launch a fireball and start its five-second cooldown")
	var shot=game.arcade.projectiles.items[0];var start: Vector3=shot.pos;var velocity: Vector3=shot.velocity;game.arcade.projectiles.update(.1);check(shot.pos.distance_to(start+velocity*.1)<.001,"Fireballs move in a straight line at their original launch direction")
	for i in range(14):game.arcade.projectiles.update(.05)
	check(game.arcade.burning,"A direct fireball impact actually ignites the player")
	game.arcade.projectiles.clear();game.arcade.update_fire(4.8);check(game.arcade.projectiles.items.is_empty(),"An orb cannot launch a second fireball before its cooldown")
	game.arcade.update_fire(.21);check(game.arcade.projectiles.items.size()==1,"The orb fires again after five active seconds")
	await fresh();var old_grids=game.map.grids.duplicate(true);var old_props=game.world.interior_placements.duplicate(true);var cabinets=game.map.cabinets.duplicate(true);var doors=game.map.stairs.duplicate(true)
	game.arcade.apply_effect("bomb");await frames()
	check(game.arcade.terrain.opened and game.map.grids[0].size()>old_grids[0].size()+300,"Bomb removes most internal maze walls and makes their former floor space navigable")
	var retained_shell=true
	for f in range(3):
		for cell in game.map.grids[f]:
			if not old_grids[f].has(cell) and not game.map.inside(cell,f):retained_shell=false
	check(retained_shell,"Bomb keeps all three floors' irregular exterior cutouts instead of opening space outside the hospital shell")
	check(game.world.interior_placements==old_props and game.map.cabinets==cabinets and game.map.stairs==doors,"Bomb preserves existing furniture, cabinets, stairs and their exact placements")
	check(game.world.doors.size()==2 and game.world.vault_nodes.size()==0 and game.world.feature_nodes.has("cab_0_0"),"The current floor's entrance doors and cabinet facilities remain present")
	check(game.arcade.enemies.count_kind("bomber")==1,"Bomb award adds its giant bomb-throwing enemy")
	var bomber=game.arcade.enemies.actors[0];bomber.throw_cd=.01;game.arcade.enemies.update(.02)
	check(game.arcade.projectiles.items.size()==1 and bomber.throw_cd==10,"The giant actually throws bombs on a ten-second cadence")
	game.arcade.projectiles.clear();game.arcade.projectiles.throw_bomb(game.player.position+Vector3(0,2,3),game.player.position,0);var bomb=game.arcade.projectiles.items[0]
	game.arcade.projectiles.update(1);var green: Color=bomb.material.albedo_color;game.arcade.projectiles.update(2.5);var yellow: Color=bomb.material.albedo_color;game.arcade.projectiles.update(2.4);var red: Color=bomb.material.albedo_color
	check(green.g>green.r and yellow.r>.7 and yellow.g>.5 and red.r>red.g*2 and game.state=="play","Bomb area changes from green through yellow to red while its five-second ground fuse runs")
	game.arcade.projectiles.update(.11);check(game.state=="death" and game.death_cause=="bomb","Standing inside the circular blast after the ground fuse causes an immediate death")
	game.state="play";game.lives=2;await save_continue();check(game.arcade.terrain.opened and game.arcade.enemies.count_kind("bomber")==1 and game.world.interior_placements==old_props,"Opened walls, preserved props and the bomber survive continuation")
	await fresh("boundary","classic");check(game.map.grids==old_grids and game.world.interior_placements==old_props.filter(func(prop):return prop.kind!="party_table") and not game.arcade.terrain.opened,"A new classic run restores the original walls and the original furniture")
	await fresh();game.arcade.apply_effect("666");var demon=game.arcade.enemies.actors[0];var cabinet=game.map.cabinets[0];game.player.position=Vector3(cabinet.front.x-1,.08,cabinet.front.z);game.player.look_at(cabinet.pos+Vector3(0,.08,0),Vector3.UP);game.player.pitch=0;game.player.camera.rotation=Vector3.ZERO;await frames();game.survival.interact()
	check(game.survival.hidden_kind=="cabinet","A real cabinet can still be entered during the curse")
	demon.data.floor=0;demon.data.pos=game.survival.hide_return+Vector3.RIGHT*.2;demon.data.wait=0;demon.data.repath=10;demon.sync();demon.update(0)
	check(game.state=="death" and game.survival.hidden_kind=="","The demon reaches through the cabinet and captures a hidden player")
	game.state="menu";game.arcade.enemies.clear();game.arcade.projectiles.clear();game.erase_run();game.queue_free();await frames(12);print("ARCADE ENCOUNTERS COMPLETE: ",failures.size()," failures");quit(0 if failures.is_empty() else 1)
