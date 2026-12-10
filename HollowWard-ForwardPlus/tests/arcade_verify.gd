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
	game.selected_mode=mode;game.selected_character=character;game.start_new();game.state="play";game.world.visible=true;game.ui.show_hud();game.immunity=999;game.player.rotation.y=0;game.player.camera.rotation=Vector3.ZERO;game.player.pitch=0
	for m in game.monsters:m.floor=2
	game.enemy_motion.sync_all();await frames()
func save_continue() -> void:
	game.test_mode=false;game.save_run();game.test_mode=true;game.continue_run();await frames()
func touch(b: Button,pressed: bool) -> void:
	var e=InputEventScreenTouch.new();e.index=7;e.position=b.get_global_rect().get_center();e.pressed=pressed;root.push_input(e,true)
func run() -> void:
	game=load("res://scripts/game.gd").new();root.add_child(game);await process_frame;game.test_mode=true;game.set_process(false);game.set_physics_process(false);game.game_audio.set_process(false);game.save_path="user://arcade-verification.json"
	await fresh("boundary","classic");check(not game.arcade.enabled and game.arcade.credits==0 and not game.world.interactables.any(func(i):return i.kind=="arcade"),"Classic mode does not contain a machine or arcade prizes")
	await fresh();check(game.arcade.credits==3 and game.arcade.wins==0 and game.world.interactables.any(func(i):return i.kind=="arcade"),"Arcade mode starts with three credits and a physical entrance machine")
	var totals={}
	for ticket in range(10000):
		var id_value=game.arcade.outcome_for(ticket);totals[id_value]=int(totals.get(id_value,0))+1
	for entry in game.arcade.RESULTS:check(totals.get(entry[0],0)==entry[1],"Exact unnormalized probability for "+entry[0]+": "+str(entry[1]/100.0)+" percent")
	check(totals.size()==19 and totals.empty==150,"All eighteen awards plus a 1.5 percent empty result cover the complete draw space")
	for b in game.map.books.slice(0,14):game.collect_book(b)
	check(game.arcade.credits==3,"Fourteen books do not award a premature credit")
	game.collect_book(game.map.books[14]);check(game.arcade.credits==4 and game.arcade.books_paid==1,"The fifteenth book awards exactly one credit")
	game.collect_book(game.map.books[14]);check(game.arcade.credits==4,"Repeated pickup of the same book cannot duplicate credits")
	for b in game.map.books.slice(15,30):game.collect_book(b)
	check(game.arcade.credits==5 and game.arcade.books_paid==2,"Further books award one credit per complete group of fifteen")
	await fresh();game.arcade.pending="empty";game.arcade.finish_spin();check(game.arcade.wins==0 and not game.arcade.broken(),"An empty result does not count toward the machine's three-award limit")
	for i in range(3):game.arcade.pending="strawberry";game.arcade.finish_spin()
	check(game.arcade.wins==3 and game.arcade.broken() and not game.arcade.can_spin(),"Three non-empty outcomes permanently disable further draws")
	var credits=game.arcade.credits;game.state="arcade_machine";check(not game.arcade.spin() and game.arcade.credits==credits,"A broken machine does not spend remaining credits")
	await fresh();var seed_value=1
	for i in range(1,1000):
		var random=RandomNumberGenerator.new();random.seed=i
		if game.arcade.outcome_for(random.randi_range(0,9999))=="strawberry":seed_value=i;break
	game.arcade.rng.seed=seed_value;game.ui.show_machine();check(game.arcade.spin() and game.arcade.credits==2 and game.arcade.pending=="strawberry","Starting a real spin spends one credit and commits its random outcome")
	check(not game.arcade.spin(),"A second click cannot start a simultaneous spin")
	await save_continue();check(game.arcade.pending=="strawberry" and game.arcade.credits==2 and game.arcade.wins==0,"An interrupted spin reloads the same outcome without refund or reroll")
	game.arcade.update(3);var rewarded_lives=game.lives;game.arcade.update(3)
	check(game.arcade.pending.is_empty() and game.arcade.wins==1 and rewarded_lives==4 and game.lives==4,"Resumed spin applies the committed award exactly once")
	await fresh();game.arcade.apply_effect("blueberry");check(game.survival.reserve==6,"Blueberry gives an armed character five additional cartridges")
	game.arcade.apply_effect("cherry");var before: Vector3=game.player.position;game.player.move_stick=Vector2(0,-1);game.set_physics_process(true);await frames(60);game.set_physics_process(false);game.player.move_stick=Vector2.ZERO
	check(game.player.position.distance_to(before)>5.2 and game.player.position.distance_to(before)<5.8,"Cherry physically increases normal movement by 25 percent")
	game.arcade.update(600);check(game.arcade.cherry_left==0 and game.player.arcade_multiplier==1,"Cherry expires after ten active minutes")
	await fresh();game.arcade.apply_effect("orange");game.caught(game.monsters[0]);check(game.lives==3 and game.state=="play","Orange blocks a monster capture during its one-minute protection")
	game.arcade.update(60);check(game.arcade.orange_left==0,"Orange protection expires after sixty active seconds")
	game.arcade.apply_effect("banana");check(is_equal_approx(game.director.enemy_speed(game.monsters[0]),4.13*.7),"Banana reduces ordinary enemy speed to seventy percent")
	game.arcade.update(300);check(is_equal_approx(game.director.enemy_speed(game.monsters[0]),4.13),"Enemy speed returns after five minutes")
	game.arcade.apply_effect("grape");check(game.arcade.reveal_all(),"Grape enables enemy reconnaissance")
	game.arcade.update(600);check(not game.arcade.reveal_all(),"Grape reconnaissance expires after ten minutes")
	await fresh();game.arcade.apply_effect("pear")
	for i in range(10):game.caught(game.monsters[0])
	check(game.arcade.shields==0 and game.lives==3 and game.state=="play","Pear blocks exactly ten attacks without reducing lives")
	game.caught(game.monsters[0]);check(game.lives==2 and game.state=="death","The eleventh unprotected capture consumes a life")
	for character in ["boundary","teio","hai","sorcerer"]:
		await fresh(character);game.arcade.apply_effect("diamond");var expected=game.base_lives()+3
		check(game.lives==expected and game.max_lives()==expected and game.player.arcade_multiplier==2,"Diamond adds three life slots and doubles "+character+" movement")
		var cd=0.0
		if character=="boundary":game.clock_skill.throw_clock();cd=game.clock_skill.cooldown
		elif character=="teio":game.skills.run_skill();cd=game.skills.sprint_cd
		elif character=="hai":game.skills.guard();cd=game.skills.block_cd
		else:game.sorcerer.blink();cd=game.sorcerer.cooldown
		check(cd==(25.0 if character=="hai" else (5.0 if character=="sorcerer" else 30.0)),"Diamond halves the real skill activation cooldown for "+character)
	await fresh();game.arcade.apply_effect("777");var ammunition=game.survival.reserve
	for i in range(5):game.survival.fire();game.survival.update(.4)
	check(game.survival.loaded and game.survival.reserve==ammunition and game.arcade.reveal_all() and game.player.arcade_multiplier==2,"777 grants repeated loaded shots without reloading or consuming reserve, reconnaissance and double speed")
	check(game.clock_skill.throw_clock() and game.clock_skill.cooldown==10,"777 sets an actual character skill cooldown to ten seconds")
	game.survival.action="idle";game.caught(game.monsters[0]);check(game.skills.fallen and game.arcade.jackpot_fall_used and game.lives==3,"777's first monster capture causes knockdown instead of death")
	game.skills.set_recovering(true);game.skills.update(.99);check(game.skills.fallen,"777 still requires a full held second to recover")
	game.skills.update(.02);check(not game.skills.fallen and game.state=="play","A full held second stands a jackpot character up")
	game.caught(game.monsters[1]);check(game.state=="death" and game.lives==3,"Later jackpot captures cause death while preserving unlimited revival")
	game.respawn();game.caught(game.monsters[2]);check(game.state=="death" and game.arcade.jackpot_fall_used and not game.skills.fallen,"Jackpot knockdown is not rearmed by resurrection")
	await fresh("sorcerer");game.arcade.apply_effect("777");game.caught(game.monsters[0]);game.caught(game.monsters[1]);check(game.state=="death" and game.lives==2,"A second monster can kill a downed jackpot character, who retains revival")
	await fresh();game.arcade.status_hit("bleed");game.ui.update_hud_controls();touch(game.ui.bandage_button,true);game.arcade.update(4);touch(game.ui.bandage_button,false);game.arcade.update(3)
	check(game.arcade.bleeding and game.arcade.bandage_progress==4 and is_equal_approx(game.player.arcade_multiplier,.6),"Bleeding slows movement and real touch release pauses the ten-second self-help")
	touch(game.ui.bandage_button,true);game.arcade.update(6);touch(game.ui.bandage_button,false);check(not game.arcade.bleeding and game.player.arcade_multiplier==1,"Ten held seconds finish bandaging and restore movement")
	game.arcade.status_hit("root");game.ui.update_hud_controls();touch(game.ui.break_button,true);game.arcade.update(2.9);check(game.arcade.rooted and game.player.arcade_multiplier==0,"Tentacle restraint stops movement until three held seconds")
	game.arcade.update(.11);touch(game.ui.break_button,false);check(not game.arcade.rooted,"Three held seconds release tentacle restraint")
	game.arcade.status_hit("fire")
	for i in range(27):game.arcade.update(.2);game.arcade.tap_fire()
	check(not game.arcade.burning,"Repeated taps spread over five seconds extinguish fire")
	game.arcade.status_hit("fire");game.arcade.update(12.01);check(game.state=="death" and game.death_cause=="fire","Twelve active seconds without a tap cause a fire death")
	await fresh();game.arcade.apply_effect("diamond");game.arcade.apply_effect("777");game.arcade.apply_effect("666")
	check(game.arcade.cursed and not game.arcade.diamond and not game.arcade.jackpot and game.arcade.bonus_lives==0 and game.lives==3,"666 clears permanent positive prizes and their added life capacity")
	check(game.world.book_nodes.is_empty() and game.arcade.enemies.count_kind("demon")==1 and game.arcade.enemies.actors.size()==1,"666 removes all quest books and leaves only its new demon among arcade actors")
	check(game.monsters.all(func(m):return not m.sprite.visible and m.body.collision_layer==0) and not game.hound.visible and not game.worm.visible,"All original pursuers, hound and worm disappear under the curse")
	check(not game.arcade.can_spin() and not game.arcade.reveal_all(),"The curse cannot be undone by another spin or reconnaissance prize")
	game.collected=range(150);game.player.position=game.map.world(game.map.entry);game.stair_cooldown=0;game.check_stairs_and_exit();check(game.state=="play","Even a complete old book count cannot win a cursed run")
	game.skills.run_skill();var demon=game.arcade.enemies.actors[0];check(game.director.enemy_speed(demon.data)>game.arcade.chase_speed(),"The demon always moves faster than the player's current positive movement speed")
	await save_continue();check(game.arcade.cursed and game.arcade.enemies.count_kind("demon")==1 and game.world.book_nodes.is_empty(),"The irreversible curse, missing books and demon survive continuation")
	await fresh("boundary","classic");check(not game.arcade.enabled and game.arcade.enemies.actors.is_empty() and game.player.arcade_multiplier==1 and game.world.book_nodes.size()==50,"Starting classic mode clears all prior arcade state and restores its ordinary books")
	game.state="menu";game.arcade.enemies.clear();game.arcade.projectiles.clear();game.erase_run();game.queue_free();await frames(12);print("ARCADE VERIFICATION COMPLETE: ",failures.size()," failures");quit(0 if failures.is_empty() else 1)
