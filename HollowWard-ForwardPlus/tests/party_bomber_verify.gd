extends SceneTree
var game
var failures: Array=[]
func _initialize() -> void:call_deferred("run")
func check(ok: bool,label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:failures.append(label)
func frames(n: int=3) -> void:
	for i in range(n):await physics_frame
func fresh(mode: String="arcade",character: String="boundary") -> void:
	game.selected_mode=mode;game.selected_character=character;game.start_new();game.state="play";game.world.visible=true;game.ui.show_hud();game.immunity=999;game.player.rotation.y=0;game.player.pitch=0;game.player.camera.rotation=Vector3.ZERO
	for m in game.monsters:m.floor=1 if m.kind=="clown" else 2
	game.enemy_motion.sync_all();await frames()
func touch(button: Button,pressed: bool) -> void:
	var e=InputEventScreenTouch.new();e.index=7;e.position=button.get_global_rect().get_center();e.pressed=pressed;root.push_input(e,true)
func save_continue() -> void:
	game.test_mode=false;game.save_run();game.test_mode=true;game.continue_run();await frames()
func boss():
	game.arcade.apply_effect("bomb");await frames()
	var b=game.arcade.enemies.actors.filter(func(a):return a.data.kind=="bomber")[0]
	b.data.floor=0;b.data.repath=99;b.data.wait=0
	for cell in game.map.grids[0]:
		if cell.x<7 or cell.x>29 or cell.y<10 or cell.y>29:continue
		var p: Vector3=game.map.world(Vector3i(cell.x,0,cell.y));var clear=true
		for i in range(29):
			if not game.enemy_motion.clear_point(b.data,p+Vector3.FORWARD*i*.5):clear=false;break
		if clear:b.data.pos=p;break
	b.sync();game.player.position=b.data.pos+Vector3.FORWARD*12+Vector3.UP*.08;await frames();return b
func run() -> void:
	game=load("res://scripts/game.gd").new();game.audio_enabled=false;root.add_child(game);await process_frame;game.test_mode=true;game.set_process(false);game.set_physics_process(false);game.game_audio.set_process(false);game.ui.show_touch_controls=true;game.save_path="user://party-bomber-verification.json"
	await fresh("classic");game.party.update(600);game.party.trip()
	check(game.party.event_count==0 and not game.party.tripped and game.party.boxes.is_empty(),"Classic mode never starts a party or a party-box fall")
	check(not game.world.party_theme and game.world.party_decor.paintings.is_empty() and game.world.party_decor.carpet_tiles==0,"Party paintings and carpets are restricted to arcade mode")
	await fresh();var party=game.party;var clown=game.monsters[4];var original_speed=game.director.enemy_speed(clown)
	for f in range(3):
		game.change_floor(f,game.map.world(Vector3i(17,f,17)));await frames()
		check(game.world.party_decor.paintings.size()==5 and game.world.party_decor.carpet_tiles>0,"Arcade floor %d has five different party paintings and party carpets"%(f+1))
	game.change_floor(0,game.map.world(game.map.entry));await frames()
	party.update(179.9);check(not party.active() and party.event_count==0,"No party starts before three complete gameplay minutes")
	party.update(.1);check(party.active() and is_equal_approx(party.active_left,30) and party.event_count==1,"Three minutes starts a full thirty-second party")
	check(clown.sprite.texture.resource_path.ends_with("revel_clown_v015.png") and clown.sprite.hframes==3,"The existing clown actually transforms to its six-pose carnival form")
	check(is_equal_approx(game.director.enemy_speed(clown),original_speed*1.4),"The revel clown's actual pursuit speed is multiplied by 1.4")
	party.update(4.9);check(party.boxes.is_empty(),"The first thrown box waits five seconds")
	party.update(.1);check(party.boxes.size()==1 and party.clown_throw>0,"Five seconds spawns a physical flying box and starts the throw animation")
	party.update(25);check(not party.active() and party.boxes.size()==6,"The thirty-second event throws six boxes, including the last five-second interval")
	check(clown.sprite.texture.resource_path.ends_with("clown.png") and is_equal_approx(game.director.enemy_speed(clown),original_speed),"The ordinary appearance and movement speed return after the event")
	check(party.boxes.all(func(b):return not b.flying and b.floor_index==clown.floor),"Thrown boxes land on the clown's floor and remain after the party")
	var box=party.boxes[0];var rng_state=party.rng.state;box.choose_goal();var target: Vector3=box.goal;party.rng.state=rng_state;game.player.position+=Vector3(30,0,20);box.choose_goal()
	check(box.goal==target,"The same random state chooses the same box destination when the player moves elsewhere")
	party.update(149.9);check(party.event_count==1,"The next party is measured from the previous three-minute start")
	party.update(.1);check(party.event_count==2 and party.active(),"The next event starts at the next three-minute boundary")
	var time=party.until_event;var active_time=party.active_left;game.state="pause";party.update(30);check(party.until_event==time and party.active_left==active_time,"Pause freezes event scheduling and active duration")
	game.state="play";await save_continue();party=game.party;check(party.event_count==2 and party.active() and party.boxes.size()>=6,"An active event, transformation and all wandering boxes survive continuation")
	await fresh();party=game.party
	box=party.create_box(0,game.player.position+Vector3(0,.3,-8),game.player.position+Vector3(0,.3,-8));box.flying=false;box.pos.y=.3;box.goal=box.pos+Vector3.FORWARD*3;box.wander_left=5;box.sync();await frames();var start: Vector3=box.pos;box.update(1)
	check(absf(box.pos.distance_to(start)-.6)<.03,"A landed box physically moves slowly at about 0.6 metres per second")
	party.clear_boxes();box=party.create_box(0,game.player.position+Vector3(.3,.3,0),game.player.position+Vector3(.3,.3,0));box.flying=false;box.sync();var hp=game.lives;party.update(0)
	check(party.boxes.is_empty() and party.tripped and game.lives==hp,"Touching a landed box consumes it and causes a non-damaging fall")
	game.ui.update_hud_controls();check(game.ui.stand_button.visible and game.ui.stand_button.text.contains("3"),"The real HUD displays the three-second hold-to-get-up button")
	check(not game.skills.available() and not game.survival.fire(),"A party fall prevents movement skills and gun actions")
	party.update(.3);party.physics_down(.01);check(game.player.camera.position.y<.8 and game.player.crouched,"The fall physically lowers the viewpoint and the collision capsule")
	touch(game.ui.stand_button,true);party.update(1.5);touch(game.ui.stand_button,false);party.update(.5);check(is_equal_approx(party.recovery,1.5),"Releasing the actual get-up touch pauses rather than resets recovery")
	touch(game.ui.stand_button,true);party.update(1.49);check(party.tripped,"A box fall cannot be cleared with less than three held seconds")
	party.update(.02);touch(game.ui.stand_button,false);check(not party.tripped and game.lives==hp and game.player.party_multiplier==.5,"Three held seconds restore standing with a brief half-speed stumble")
	party.update(2.1);check(game.player.party_multiplier==1 and game.player.camera.rotation.z==0,"Normal movement and camera pose return after the short stumble")
	for character in ["boundary","sayaka","teio","hai","sorcerer"]:
		await fresh("arcade",character);party=game.party;party.trip();party.set_recovering(true);party.update(3.01)
		check(not party.tripped and not game.skills.fallen and not game.player.crouched,"%s can recover from a box fall without consuming their own knockdown rules"%character)
	await fresh("arcade","teio");party=game.party;party.trip();party.set_recovering(true);party.update(1.2);await save_continue();party=game.party
	check(party.tripped and is_equal_approx(party.recovery,1.2) and not party.recovering and game.player.crouched,"Continuation preserves a Teio box fall and partial recovery while releasing held input")
	check(not game.hound.bite(),"A hound cannot replace the get-up action with a grip while the player is fallen")
	party.set_recovering(true);party.update(1.81);check(not party.tripped and not game.player.crouched and not game.player.can_crouch,"Teio returns to her normal non-crouching capsule after recovery")
	await fresh();party=game.party;party.start_event();game.frozen=10;party.update(5);check(party.boxes.is_empty(),"Blue-book freeze prevents the clown from throwing a box")
	game.frozen=0;party.update(5);check(party.boxes.size()==1,"Throwing resumes after the monster freeze ends")
	party.trip();game.arcade.apply_effect("666");check(not party.tripped and party.boxes.is_empty() and not party.active(),"The curse immediately removes party boxes, transformation and a current box fall")
	await fresh();var b=await boss();var motion=b.bomber_motion;game.notice="silent sentinel"
	check(b.data.sprite.texture.resource_path.ends_with("bomber_walk_v015.png"),"The giant uses its four-pose walking animation")
	motion.walk_time=0;motion.sync();var frame=b.data.sprite.frame;motion.walk_time=.2;motion.sync();check(b.data.sprite.frame!=frame,"Walking advances the monster's visible leg-and-arm pose")
	motion.cooldown=.01;b.update(.01);var origin: Vector3=b.data.pos;var heading: Vector3=motion.direction
	check(motion.phase=="windup" and motion.remaining==3 and b.data.pos==origin,"The twenty-second trigger plants the bomber for three seconds of wind-up")
	game.player.position+=Vector3.RIGHT*8;b.update(2.99);check(motion.phase=="windup" and b.data.pos==origin,"The monster remains planted until all three charge-up seconds finish")
	b.update(.01);check(motion.phase=="dash" and motion.remaining==4 and motion.direction==heading,"Dash begins for four seconds along the locked initial direction")
	b.update(.5);var displacement: Vector3=b.data.pos-origin
	check(absf(displacement.length()-game.player.walk_speed*3*.5)<.2 and absf(displacement.dot(heading)-displacement.length())<.05,"Actual dash movement is straight at three times the player's base speed")
	check(game.notice=="silent sentinel","Wind-up and dash never emit a hint or warning message")
	b.update(3.5);check(motion.phase=="walk" and is_equal_approx(motion.cooldown,13),"Four dash seconds finish with thirteen seconds left before the next twenty-second cycle")
	b.update(12.99);check(motion.phase=="walk","The dash does not retrigger early")
	b.update(.01);check(motion.phase=="windup","The next wind-up triggers on the twenty-second cadence")
	game.frozen=10;var phase_time=motion.remaining;b.update(1);check(motion.remaining==phase_time,"Freezing the bomber also freezes its charge animation and movement")
	game.frozen=0;game.sword.stuns[b.data.role]=6;b.update(1);check(motion.remaining==phase_time,"Sword stun interrupts the bomber's motion")
	game.sword.stuns.clear();game.state="pause";var cd=motion.cooldown;b.update(8);check(motion.cooldown==cd and motion.remaining==phase_time,"Pause freezes both charge duration and dash cooldown")
	game.state="play";motion.phase="dash";motion.remaining=2.4;motion.direction=Vector3.FORWARD;motion.blocked=false;await save_continue();b=game.arcade.enemies.actors.filter(func(a):return a.data.kind=="bomber")[0];motion=b.bomber_motion
	check(motion.phase=="dash" and is_equal_approx(motion.remaining,2.4) and motion.direction==Vector3.FORWARD,"The locked direction and remaining dash time persist through save and continue")
	b.data.pos=game.map.world(Vector3i(17,0,20));b.sync();var wall=StaticBody3D.new();game.add_child(wall);var collision=CollisionShape3D.new();var shape=BoxShape3D.new();shape.size=Vector3(4,3,.2);collision.shape=shape;wall.add_child(collision);wall.position=b.data.pos+Vector3.FORWARD*2+Vector3.UP*1.5;await frames();origin=b.data.pos;motion.phase="dash";motion.remaining=4;motion.direction=Vector3.FORWARD;motion.blocked=false;motion.update(1)
	check(motion.blocked and b.data.pos.distance_to(origin)<1.5,"A swept straight charge hits a wall without phasing through or sliding around it")
	wall.queue_free();await frames()
	game.state="menu";game.erase_run();game.queue_free();await frames(12);print("PARTY / BOMBER COMPLETE: ",failures.size()," failures");quit(0 if failures.is_empty() else 1)
