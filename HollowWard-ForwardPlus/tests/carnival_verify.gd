extends SceneTree
var game
var failures: Array=[]
func _initialize() -> void:call_deferred("run")
func check(ok: bool,label: String) -> void:
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:failures.append(label)
func frames(n: int=3) -> void:
	for i in range(n):await physics_frame
func fresh(mode: String="arcade") -> void:
	game.selected_mode=mode;game.selected_character="sayaka";game.start_new();game.state="play";game.world.visible=true;game.ui.show_hud();game.immunity=999
	for m in game.monsters:m.floor=2
	game.enemy_motion.sync_all();await frames()
func run() -> void:
	game=load("res://scripts/game.gd").new();game.audio_enabled=true;root.add_child(game);await process_frame;game.test_mode=true;game.set_process(false);game.set_physics_process(false);game.game_audio.set_process(false);game.save_path="user://carnival-verification.json"
	await fresh();var machine=game.arcade.machine
	check(is_instance_valid(machine.root) and machine.reels.size()==3 and is_instance_valid(machine.lever),"The rebuilt machine contains its three physical reels and a movable lever")
	check(machine.lights.strings>=12 and machine.lights.bulb_count>=72,"Arcade floor one hangs festoons across the hospital rather than only around the entrance machine")
	check(machine.lights.root.get_child_count()==6,"Hospital bulbs and cables are batched into six mesh draws")
	check(game.game_audio.players[game.game_audio.active].stream.resource_path.ends_with("bgm_arcade_carnival.ogg"),"Arcade floor one selects the licensed spooky carnival soundtrack")
	game.ui.show_machine();game.game_audio._process(.5);check(not game.game_audio.players[game.game_audio.active].stream_paused,"Carnival music continues while the machine interface is open")
	check(game.arcade.spin(),"A normal draw starts in the decorated machine interface")
	var sounds=game.audio_pool.filter(func(p):return p.stream!=null and p.stream.resource_path.ends_with("slot_spin_v014.wav"))
	check(not sounds.is_empty() and sounds[0].stream.get_length()>2.5 and sounds[0].stream.get_length()<2.7,"The real draw uses the downloaded two-note chime edit lasting exactly the reel animation")
	game.arcade.update(.2);game.arcade.update(.2);check(machine.lever.rotation.z!=0 and machine.jack.frame==1,"Spinning pulls the world lever and opens the jack-in-the-box")
	var color: Color=machine.cabinet_glows[0].albedo_color;game.arcade.update(.2);check(machine.cabinet_glows[0].albedo_color!=color,"The actual cabinet bulbs change brightness during a spin")
	game.arcade.update(3);check(game.arcade.pending.is_empty() and machine.lever.rotation.z==0,"Completing a draw stops the lever without altering its committed result")
	game.state="pause";game.game_audio._process(.1);check(game.game_audio.players[game.game_audio.active].stream_paused,"Pause suspends carnival music")
	game.state="play"
	for f in [1,2]:
		game.change_floor(f,game.map.world(Vector3i(17,f,17)));game.game_audio._process(.1)
		check(game.game_audio.players[game.game_audio.active].stream.resource_path.ends_with("bgm_arcade_carnival.ogg") and game.game_audio.players[game.game_audio.active].pitch_scale<1,"Arcade floor %d keeps the carnival score with a lower eerie pitch"%(f+1))
		check(not is_instance_valid(game.arcade.machine.root),"Floor %d does not duplicate the entrance machine or first-floor festoons"%(f+1))
	await fresh("classic");check(not is_instance_valid(machine.root) and game.world.get_node_or_null("CarnivalFestoonLights")==null,"Classic mode keeps its ordinary hospital lighting")
	check(game.game_audio.players.all(func(p):return p.stream==null),"Classic floor one still has no regular background music")
	check(game.sword.draw_sheet.resource_path.ends_with("sword_throw_sayaka_forward_v014.png"),"The playable throw uses the corrected forward-facing perspective sheet")
	game.state="menu";game.erase_run();game.queue_free();await frames(12);print("CARNIVAL COMPLETE: ",failures.size()," failures");quit(0 if failures.is_empty() else 1)
