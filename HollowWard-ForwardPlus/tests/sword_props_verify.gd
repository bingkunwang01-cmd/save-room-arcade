extends SceneTree
var game
var failures: Array=[]
func _initialize() -> void:call_deferred("run")
func check(ok: bool,label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:failures.append(label)
func frames(n: int=3) -> void:
	for i in range(n):await physics_frame
func fresh(character: String="sayaka",mode: String="classic") -> void:
	game.selected_character=character;game.selected_mode=mode;game.start_new();game.state="play";game.world.visible=true;game.ui.show_hud();game.immunity=999;game.player.rotation.y=0;game.player.pitch=0;game.player.camera.rotation=Vector3.ZERO
	for m in game.monsters:m.floor=2
	game.enemy_motion.sync_all();await frames()
func place_enemy(distance: float=1.2):
	var m=game.monsters[0];m.floor=game.floor_index;m.pos=game.player.position+Vector3.FORWARD*distance;m.pos.y=0;m.repath=0;m.wait=0;game.update_monsters(0);return m
func touch(button: Button) -> void:
	for pressed in [true,false]:
		var e=InputEventScreenTouch.new();e.index=8;e.position=button.get_global_rect().get_center();e.pressed=pressed;root.push_input(e,true)
func save_continue() -> void:
	game.test_mode=false;game.save_run();game.test_mode=true;game.continue_run();await frames()
func run() -> void:
	game=load("res://scripts/game.gd").new();game.audio_enabled=false;root.add_child(game);await process_frame;game.test_mode=true;game.set_process(false);game.set_physics_process(false);game.game_audio.set_process(false);game.ui.show_touch_controls=true;game.save_path="user://sword-props-verification.json"
	await fresh();check(game.lives==3 and game.survival.loaded and game.player.can_crouch,"Sayaka retains her three lives, firearm and crouching")
	check(game.ui.sword_throw_button.visible and game.ui.sword_guard_button.visible,"Both sword actions appear on Sayaka's real touch HUD")
	touch(game.ui.sword_guard_button);check(game.sword.phase=="guard" and game.sword.cooldown==30,"One real touch starts sword drawing and the shared thirty-second cooldown")
	check(not game.sword.cast("throw") and not game.sword.guarding(),"Throw is locked out during the shared cooldown and the blade must be drawn before parrying")
	game.sword.update(.36);check(game.sword.guarding(),"Draw animation leads into a live three-second guard")
	var m=place_enemy();var before: Vector3=m.pos;game.caught(m)
	check(game.lives==3 and game.state=="play" and game.sword.is_stunned(m.role),"A real capture attempt is parried without consuming a life")
	check(m.pos.distance_to(before)>1 and m.pos.distance_to(before)<=3.25,"Parry physically knocks the attacking monster back using collision sweeps")
	var held: Vector3=m.pos;game.update_monsters(.5);check(m.pos==held and not game.director.can_attack(m),"Stun prevents actual movement and contact attacks")
	game.sword.update(2.99);check(game.sword.guarding()==false and game.sword.is_stunned(m.role),"The guard closes after three active seconds while the six-second stun continues")
	game.sword.update(3);check(game.sword.is_stunned(m.role),"Stun remains for just under six active seconds")
	game.sword.update(.02);check(not game.sword.is_stunned(m.role),"The monster recovers after six active seconds")
	game.sword.update(24);check(game.sword.cast("throw"),"Either action becomes available again once the shared cooldown ends")
	await fresh();m=place_enemy(7);game.player.camera.look_at(m.sprite.global_position,Vector3.UP);touch(game.ui.sword_throw_button);game.sword.update(.64)
	check(not is_instance_valid(game.sword.projectile),"The sword stays in the hand during the draw and wind-up")
	game.sword.update(.02);check(is_instance_valid(game.sword.projectile) and game.sword.released,"Release creates an actual moving world sword at the throw animation's release frame")
	for i in range(35):game.sword.update(.02)
	check(game.sword.is_stunned(m.role) and not is_instance_valid(game.sword.projectile),"An aimed sword flight hits the monster and applies knockback plus six-second stun")
	check(game.survival.loaded and game.survival.reserve==1,"Throwing a sword never consumes the firearm's ammunition")
	await fresh();m=place_enemy(7);game.player.camera.look_at(m.sprite.global_position,Vector3.UP)
	var wall=StaticBody3D.new();game.add_child(wall);var collision=CollisionShape3D.new();var shape=BoxShape3D.new();shape.size=Vector3(3,3,.2);collision.shape=shape;wall.add_child(collision);wall.position=game.player.position+Vector3.FORWARD*3+Vector3.UP;await frames()
	game.sword.cast("throw");for i in range(70):game.sword.update(.02)
	check(not game.sword.is_stunned(m.role) and not is_instance_valid(game.sword.projectile),"A real intervening wall stops the thrown sword before it can hit a monster")
	wall.queue_free();await frames()
	await fresh();game.sword.cast("throw");game.sword.update(.69);var position: Vector3=game.sword.projectile_pos;await save_continue()
	check(game.sword.phase=="throw" and game.sword.released and game.sword.projectile_pos==position and is_instance_valid(game.sword.projectile),"Saving mid-flight restores the committed release, sword position and animation")
	var cd=game.sword.cooldown;game.state="pause";game.sword.update(15);check(game.sword.cooldown==cd and game.sword.projectile_pos==position,"Pause freezes both sword flight and shared cooldown")
	await fresh();m=place_enemy();game.sword.cast("guard");game.sword.update(.5);game.caught(m);game.sword.update(2);await save_continue()
	check(game.sword.guarding() and is_equal_approx(game.sword.stuns.get(m.role,0),4),"Guard timing and remaining six-second stun survive a save and continue")
	await fresh("boundary");check(not game.sword.cast("throw") and not game.sword.cast("guard") and not game.ui.sword_throw_button.visible,"Other characters cannot use Sayaka's sword buttons or abilities")
	await fresh("sayaka","arcade");game.sword.cast("guard");game.arcade.apply_effect("diamond");check(game.sword.cooldown==15,"Diamond halves an already running sword cooldown")
	game.sword.update(16);game.sword.cast("throw");check(game.sword.cooldown==15,"Diamond also halves subsequent shared sword cooldowns")
	game.arcade.apply_effect("777");check(game.sword.cooldown==10,"777 caps the current shared sword cooldown at ten seconds")
	game.sword.update(11);game.sword.cast("guard");check(game.sword.cooldown==10,"777 sets future sword actions to its ten-second cooldown")
	game.arcade.apply_effect("666");check(game.sword.phase=="" and game.sword.stuns.is_empty(),"The curse removes an active guard and old stuns without transferring them to its new demon")
	await fresh();game.change_floor(1,game.map.world(Vector3i(17,1,17)));game.sword.cast("guard");game.sword.update(.5);game.hound.cooldown=0;game.hound.position=game.player.position+Vector3.FORWARD;game.hound.sync();var dog_start: Vector3=game.hound.position;game.hound.bite()
	check(not game.hound.attached and game.sword.is_stunned(30) and game.hound.position.distance_to(dog_start)>.5,"The sword parries and physically repels the second-floor hound before it can grab")
	var dog_held: Vector3=game.hound.position;game.hound.update(1);check(game.hound.position==dog_held,"A stunned hound cannot continue its patrol")
	await fresh("sayaka","arcade");game.arcade.apply_effect("knife");var bear=game.arcade.enemies.actors[0];bear.data.floor=0;bear.data.pos=game.player.position+Vector3.FORWARD;bear.sync();game.sword.cast("guard");game.sword.update(.5);bear.update(0)
	check(not game.arcade.bleeding and game.sword.is_stunned(bear.data.role),"The new sword prevents a knife bear's status attack and stuns it")
	await fresh();game.change_floor(2,game.map.world(Vector3i(17,2,17)));game.sword.cast("guard");game.sword.update(.5);game.worm.data.pos=game.player.position+Vector3.FORWARD;game.worm.data.pos.y=0;game.worm.hops=[];game.worm.cooldown=15;game.worm.trail=[];game.worm.draw_parts();var worm_start: Vector3=game.worm.data.pos;game.caught(game.worm.data)
	check(game.sword.is_stunned(20) and game.worm.data.pos.distance_to(worm_start)>.5,"Sayaka's blade also knocks back and stuns the segmented third-floor worm")
	var worm_held: Vector3=game.worm.data.pos;game.worm.update(1);check(game.worm.data.pos==worm_held,"A sword-stunned worm stops crawling and wall-crossing")
	await fresh("sayaka","arcade");game.arcade.apply_effect("666");game.sword.cast("guard");game.sword.update(.5);var demon=game.arcade.enemies.actors[0];demon.data.pos=game.player.position+Vector3.FORWARD;demon.data.floor=0;demon.sync();demon.update(0)
	check(game.lives==3 and game.state=="play" and game.sword.is_stunned(demon.data.role),"A newly activated sword guard can briefly repel the cursed demon while escape remains impossible")
	await fresh();check(game.world.book_nodes.size()==50,"The visual book replacement keeps the existing fifty pickups per floor")
	var book=game.world.book_nodes.values()[0];check(book.get_meta("book_kind")!="" and book.get_child_count()>8,"Books have separate covers, page blocks, binding bands and a cloth bookmark")
	var pickup=game.map.books.filter(func(b):return b.cell.y==0)[0];game.player.position=game.map.world(pickup.cell)+Vector3.UP*.08;game.update_books();check(game.collected.has(pickup.id) and not game.world.book_nodes.has(pickup.id),"The rebuilt three-dimensional book is still automatically collected and removed")
	game.secret_room.enter_code("666999");check(game.secret_room.book.get_meta("book_kind")=="gold","The hidden vitality book uses the same detailed model with its own gold cover")
	for f in range(3):
		game.change_floor(f,game.map.world(Vector3i(17,f,17)));await frames()
		check(game.world.stairs_model.landings.size()==(2 if f==1 else 1)*2,"Floor %d retains both existing stair connections and destinations"%(f+1))
		for landing in game.world.stairs_model.landings:
			var stair: Node3D=landing.root;game.player.position=stair.to_global(Vector3(0,.1,2.5));game.player.rotation.y=stair.rotation.y;game.player.velocity=Vector3.ZERO;game.player.move_stick=Vector2(0,-1);await frames()
			for i in range(40):game.player.step(1.0/60);await physics_frame
			var local: Vector3=stair.to_local(game.player.position)
			check(local.z<.5 and game.player.position.y>.2 and game.player.position.y<1,"Player physically climbs the smooth collision ramp at F%d stair %s"%[f+1,str(landing.cell)])
			game.player.position=stair.to_global(Vector3(2.4,.08,2.4));await frames()
			var pursuer=game.monsters[0];pursuer.floor=f;pursuer.pos=stair.to_global(Vector3(0,0,1.45));pursuer.pos.y=0;pursuer.repath=99;var dest: Vector3=stair.to_global(Vector3(0,0,-.3));var cell: Vector3i=game.map.nearest(dest,f)
			for i in range(45):game.enemy_motion.advance(pursuer,dest,1.0/60,cell)
			check(pursuer.pos.distance_to(dest)<.3,"A pursuing monster can also climb F%d's new stair collision without sticking"%(f+1))
			game.player.move_stick=Vector2.ZERO
		game.player.position=game.world.stairs_model.landings[0].root.to_global(Vector3(0,.45,0));await save_continue();check(game.player.position.y>.3,"Continuing on a staircase restores the player above its ramp instead of inside it")
	game.state="menu";game.erase_run();game.queue_free();await frames(12);print("SWORD AND PROPS COMPLETE: ",failures.size()," failures");quit(0 if failures.is_empty() else 1)
