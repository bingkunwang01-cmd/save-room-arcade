extends SceneTree
var game
var failures: Array=[]
func _initialize() -> void:call_deferred("run")
func check(ok: bool,message: String) -> void:
	print(("PASS " if ok else "FAIL ")+message)
	if not ok:failures.append(message)
func frames(n: int) -> void:
	for i in range(n):await physics_frame
func fresh(character: String="hai") -> void:
	game.selected_character=character;game.start_new();game.state="play";game.world.visible=true;game.ui.show_hud();game.player.rotation.y=0;game.player.pitch=0;game.player.camera.rotation=Vector3.ZERO;game.immunity=999
	for m in game.monsters:m.floor=2
	game.enemy_motion.sync_all();await frames(3)
func touch(index: int,p: Vector2,pressed: bool) -> void:
	var e := InputEventScreenTouch.new();e.index=index;e.position=p;e.pressed=pressed;root.push_input(e,true)
func save_continue() -> void:
	game.test_mode=false;game.save_run();game.test_mode=true;game.continue_run();await frames(3)
func step(seconds: float) -> void:
	game.set_physics_process(true)
	for i in range(roundi(seconds*60)):
		await physics_frame;game.skills.update(1.0/60);game.survival.update(1.0/60);game.game_audio._process(1.0/60)
	game.set_physics_process(false)
func run() -> void:
	game=load("res://scripts/game.gd").new();root.add_child(game);await process_frame;game.test_mode=true;game.set_process(false);game.set_physics_process(false);game.game_audio.set_process(false);game.save_path="user://skills-audio-verification.json"
	await fresh("teio");var start: Vector3=game.player.position;game.player.move_stick=Vector2(0,-1);await step(1);game.player.move_stick=Vector2.ZERO
	var base_distance=game.player.position.distance_to(start);check(base_distance>4.5 and base_distance<4.9,"Teio retains the normal 4.75 metre-per-second base speed")
	check(game.game_audio.total_steps>=2 and game.game_audio.sample_history[0]!=game.game_audio.sample_history[1],"Actual walking produces alternating recorded footsteps without immediate repeats")
	var steps=game.game_audio.total_steps;game.player.walking=false;game.game_audio._process(5)
	check(game.game_audio.total_steps==steps,"Standing still does not generate footsteps from a fixed timer")
	game.player.position=start;game.player.velocity=Vector3.ZERO;game.ui.update_hud_controls();touch(5,game.ui.sprint_button.get_global_rect().get_center(),true);touch(5,game.ui.sprint_button.get_global_rect().get_center(),false)
	check(game.skills.sprint_left==5 and game.skills.sprint_cd==60 and game.survival.action=="run","The real touch skill button starts a five-second sprint and sixty-second cooldown")
	game.player.move_stick=Vector2(0,-1);await step(1);game.player.move_stick=Vector2.ZERO
	var fast=game.player.position.distance_to(start);check(fast>9.0 and fast<9.8 and fast/base_distance>1.9,"Sprint physically moves Teio at twice the base speed")
	check(game.player.camera.fov>90 and game.ui.run_sheet!=null,"Sprint changes the actual camera field of view and loads running-arm poses")
	check(not game.skills.run_skill(),"Sprint cannot be retriggered while its cooldown is active")
	var cd=game.skills.sprint_cd;var active=game.skills.sprint_left;var phase=game.skills.sprint_phase;game.state="pause";game.skills.update(10)
	check(game.skills.sprint_cd==cd and game.skills.sprint_left==active and game.skills.sprint_phase==phase,"Pause preserves sprint duration, cooldown and continuous arm position")
	game.state="play";await save_continue()
	check(is_equal_approx(game.skills.sprint_left,active) and is_equal_approx(game.skills.sprint_cd,cd) and is_equal_approx(game.skills.sprint_phase,phase) and game.survival.action=="run","Continue restores the active sprint, cooldown and continuous arm position")
	game.skills.update(4.1);check(game.skills.sprint_left==0 and game.player.ability_multiplier==1 and game.survival.action=="idle" and game.player.camera.fov==78,"Sprint expires cleanly and restores base speed, view and action")
	await fresh();check(game.lives==1 and game.max_lives()==1 and not game.survival.equipped and not game.survival.loaded and game.survival.reserve==0,"Hai starts with one life and no firearm or ammunition")
	check(not game.survival.fire() and not game.survival.reload_weapon(),"Hai cannot fire or reload through gameplay methods")
	game.survival.toggle_weapon();game.ui.update_hud_controls();check(not game.survival.equipped and not game.ui.fire_button.visible and not game.ui.reload_button.visible and not game.ui.equip_button.visible,"Hai has no firearm controls and cannot draw a hidden gun")
	game.player.position=game.map.world(game.map.ammo[0].cell);game.survival.update(.1)
	check(game.survival.reserve==0 and game.survival.ammo_taken.is_empty(),"Nearby ammunition does not secretly grant Hai a gun loadout")
	game.player.position=game.map.world(game.map.entry)+Vector3.UP*.08
	check(game.skills.guard() and game.skills.block_cd==50 and game.skills.block_left==5,"Hai starts an independent five-second guard with fifty-second cooldown")
	var orb=game.monsters[0];orb.floor=0;orb.pos=game.player.position+Vector3.FORWARD*1.2;game.enemy_motion.sync_all();await frames(2);game.caught(orb)
	check(game.lives==1 and not game.skills.fallen and game.state=="play","Guard blocks a real capture without death or knockdown")
	game.change_floor(1,game.map.world(Vector3i(33,1,3)));game.hound.position=game.player.position
	check(not game.hound.bite(),"Guard also prevents a fresh hound restraint")
	game.state="pause";game.skills.update(8);check(game.skills.block_left==5,"Guard protection does not expire while paused")
	game.state="play";await save_continue();check(game.skills.block_left==5 and game.skills.block_cd==50 and game.survival.action=="guard","Guard protection, cooldown and braced hand pose survive saving")
	game.skills.update(5.01);check(game.skills.block_left==0 and game.skills.block_cd>44,"Guard ends after five seconds while its cooldown continues")
	await fresh();game.immunity=0;orb=game.monsters[0];orb.floor=0;orb.pos=game.player.position+Vector3.FORWARD*1.25;game.enemy_motion.sync_all();await frames(2);var before: Vector3=orb.pos;game.caught(orb);game.skills.physics_down(.1)
	check(game.skills.fallen and game.lives==1 and game.state=="play","Hai's first monster hit knocks him down without consuming his only life")
	check(orb.pos.distance_to(before)>2.5 and game.skills.stagger.has(orb.role),"The attacker is physically knocked back and staggered long enough to attempt recovery")
	check(game.player.camera.position.y<.5 and game.player.crouched,"Knockdown lowers the real camera and collision capsule")
	check(not game.skills.guard() and not game.skills.rewind_position(),"Skills cannot bypass the required recovery while downed")
	var still: Vector3=game.player.position;game.player.move_stick=Vector2(1,-1);game.skills.physics_down(.2)
	check(Vector2(game.player.position.x-still.x,game.player.position.z-still.z).length()<.01,"Downed movement input cannot move the player around")
	game.ui.update_hud_controls();var button_point=game.ui.stand_button.get_global_rect().get_center();touch(7,button_point,true);game.skills.update(3);touch(7,button_point,false);game.skills.update(1)
	check(game.skills.fallen and game.skills.recovery==3 and not game.skills.recovering,"Holding GET UP earns progress and releasing pauses it without premature recovery")
	await save_continue();check(game.skills.fallen and game.skills.recovery==3 and not game.skills.recovering,"Save restores the fallen pose and earned recovery progress without a stuck held button")
	game.ui.update_hud_controls();button_point=game.ui.stand_button.get_global_rect().get_center();touch(8,button_point,true);game.skills.update(2.99)
	check(game.skills.fallen,"Less than six seconds of recovery cannot stand Hai up")
	game.skills.update(.02);touch(8,button_point,false)
	check(not game.skills.fallen and game.lives==1 and game.survival.action=="idle" and game.player.camera.position.y>1.5,"Six seconds of GET UP restores standing movement and view")
	await fresh();game.immunity=0;orb=game.monsters[0];orb.floor=0;orb.pos=game.player.position+Vector3.FORWARD*1.2;game.enemy_motion.sync_all();await frames(2);game.caught(orb)
	var other=game.monsters[1];other.floor=0;other.pos=game.player.position+Vector3.FORWARD*1.2;other.repath=5;other.wait=0;other.sprint_used=true;game.enemy_motion.sync_all();await frames(2);game.update_monsters(0)
	check(game.state=="death" and game.lives==0,"A different monster's actual contact during knockdown immediately kills Hai")
	await fresh();check(not game.skills.rewind_position() and game.skills.rewind_cd==0,"Rewind is unavailable until ten seconds of history exist")
	for i in range(102):game.skills.update(.1)
	var origin: Vector3=game.player.position;game.player.move_stick=Vector2(0,-1);await step(1);game.player.move_stick=Vector2.ZERO;game.immunity=.25;game.collected=[1,2];var cooldown_before=game.skills.block_cd
	check(game.player.position.distance_to(origin)>4 and game.skills.rewind_position(),"After real movement, rewind activates against ten-second historical samples")
	check(game.player.position.distance_to(origin)<.2 and game.skills.rewind_cd==50 and game.immunity==.25 and game.collected==[1,2] and game.skills.block_cd==cooldown_before,"Rewind restores only the old position, consumes its own cooldown and preserves books and protection")
	await save_continue();check(game.skills.rewind_cd==50 and not game.skills.history.is_empty(),"Rewind cooldown and positional history survive continuation")
	await fresh();var entry: Vector3=game.player.position
	for i in range(102):game.skills.update(.1)
	game.change_floor(1,game.map.world(Vector3i(33,1,3)))
	for i in range(10):game.skills.update(.1)
	check(game.skills.rewind_position() and game.floor_index==0 and game.player.position.distance_to(entry)<.2,"Ten-second positional rewind correctly returns across floor transitions")
	await fresh();var vent=game.map.vents[0];var vc: Vector2i=vent.cells[1];var duct_point: Vector3=game.map.world(Vector3i(vc.x,0,vc.y))+Vector3.UP*.08
	game.player.set_crouched(true);game.player.position=duct_point;game.survival.hidden_kind="vent";game.survival.hidden_id=vent.id;game.skills.history=[];game.skills.record_position()
	for i in range(102):game.skills.update(.1)
	game.survival.exit_hiding(true);game.player.position=game.map.world(game.map.entry)+Vector3.UP*.08;game.player.set_crouched(false);game.skills.update(1)
	var duct_recalled=game.skills.rewind_position();game.survival.update(0)
	check(duct_recalled and game.player.position.distance_to(duct_point)<.2 and game.player.crouched and game.survival.hidden_kind=="vent","Rewind restores an actual crouched duct position using the correct low capsule")
	game.survival.exit_hiding(true);game.survival.action="idle";game.skills.guard();game.survival.update(0)
	check(game.skills.block_left==5 and game.survival.action=="guard" and game.survival.hidden_kind=="vent","Entering a low duct preserves the full active guard pose and protection")
	await fresh();game.change_floor(2,game.map.world(Vector3i(33,2,33)));game.incidents.activate_quake();var edge=game.incidents.closed_edges[0].duplicate(true);game.incidents.end_quake()
	var old_point: Vector3=(game.map.world(game.map.key(edge.a))+game.map.world(game.map.key(edge.b)))*.5+Vector3.UP*.08;game.player.position=old_point;game.skills.reset();game.skills.record_position()
	for i in range(102):game.skills.update(.1)
	game.player.position=game.map.world(Vector3i(33,2,33))+Vector3.UP*.08;game.incidents.restore({"quake_left":30,"edges":[edge]});await frames(3);game.skills.update(.5)
	check(game.skills.rewind_position() and game.skills.recall_clear(game.player.position) and game.player.position.distance_to(old_point)>.5 and game.player.position.distance_to(old_point)<5,"A newly collapsed historical location rewinds to a nearby clear landing rather than inside quake geometry")
	await fresh();game.skills.update(15)
	check(game.skills.walking_time==0,"Standing time does not charge the twelve-second echo clap")
	game.player.crouched=true;game.player.walking=true;game.skills.update(5);game.player.crouched=false
	check(game.skills.walking_time==0,"Crouching does not count as normal movement for the echo clap")
	game.skills.update(11.9);check(game.survival.action=="idle" and game.skills.reveal_left==0,"Normal movement under twelve seconds does not reveal a monster early")
	game.skills.update(.11);check(game.survival.action=="clap" and game.skills.reveal_left==0,"Twelve seconds starts the deliberate clap animation before revealing")
	game.survival.update(.3);game.skills.update(0)
	check(game.skills.reveal_left==2 and game.skills.reveal_target()!=null and game.skills.reveal_role>=0,"Clap contact reveals exactly one selected monster for two seconds")
	game.state="pause";game.skills.update(20);check(game.skills.reveal_left==2,"Pause does not consume the short x-ray reveal")
	game.state="play";game.skills.update(2.01);check(game.skills.reveal_left==0,"The x-ray marker expires after two active seconds")
	var audio=game.game_audio
	check(audio.samples.size()==3 and audio.samples.all(func(bank):return bank.size()==5),"Fifteen licensed recorded footstep variants load for the three floor surfaces")
	var sources: Array=[]
	for f in range(3):
		game.change_floor(f,game.map.world(game.map.nearest(game.player.position,f)));audio._process(1.5);sources.append(audio.players[audio.active].stream.resource_path if audio.players[audio.active].stream else "")
	check(sources[0]=="" and sources[1]!=sources[2] and sources.slice(1).all(func(p):return load(p).get_length()>50),"First floor has no BGM while floors two and three retain distinct instrumental cues")
	game.audio_enabled=true;audio.set_floor(1)
	for p in audio.players:p.play()
	game.state="pause";audio._process(1)
	check(audio.players.all(func(p):return p.stream_paused),"Pause freezes both sides of the BGM crossfade")
	game.state="play";game.music_volume=0;audio._process(1);check(audio.players.all(func(p):return p.volume_db< -60),"Independent BGM volume can mute music without muting game sound effects")
	audio.set_floor(0);check(audio.players.all(func(p):return not p.playing and p.stream==null),"Returning to floor one clears both music players, including an in-progress crossfade")
	for p in audio.players:p.stop();p.stream=null
	await frames(12)
	game.erase_run();game.queue_free();await create_timer(.35).timeout
	print("SKILLS / AUDIO VERIFICATION COMPLETE: ",failures.size()," failures");quit(0 if failures.is_empty() else 1)
